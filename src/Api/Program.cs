using Azure.Identity;
using Azure.Messaging.ServiceBus;
using Azure.Monitor.OpenTelemetry.AspNetCore;
using Microsoft.AspNetCore.Authentication;
using Microsoft.EntityFrameworkCore;
using Microsoft.Identity.Web;
using Prometheus;
using TicketHub.Api.Services;
using TicketHub.Shared;

var builder = WebApplication.CreateBuilder(args);
var cfg = builder.Configuration;
var devBypass = cfg.GetValue<bool>("Auth:DevBypass");

// Secrets (SQL connection string) come from Key Vault using the pod's workload identity (no password in the cluster).
var kvUri = cfg["KeyVault:Uri"];
if (!string.IsNullOrWhiteSpace(kvUri))
    cfg.AddAzureKeyVault(new Uri(kvUri), new DefaultAzureCredential());

// Logs, traces and requests go to Application Insights.
if (!string.IsNullOrWhiteSpace(cfg["ApplicationInsights:ConnectionString"]))
    builder.Services.AddOpenTelemetry().UseAzureMonitor(o => o.ConnectionString = cfg["ApplicationInsights:ConnectionString"]);

// Authentication: Entra ID JWT bearer tokens (or a fake user for local docker-compose).
if (devBypass)
    builder.Services.AddAuthentication("Dev").AddScheme<AuthenticationSchemeOptions, DevAuthHandler>("Dev", null);
else
    builder.Services.AddMicrosoftIdentityWebApiAuthentication(cfg, "AzureAd");
builder.Services.AddAuthorization();

// Database. Retries cover the 1-2 minute resume of the auto-paused serverless free database.
builder.Services.AddDbContext<TicketHubDbContext>(o => o.UseSqlServer(
    cfg.GetConnectionString("Default"),
    sql => sql.EnableRetryOnFailure(maxRetryCount: 8, maxRetryDelay: TimeSpan.FromSeconds(20), errorNumbersToAdd: null)));

// Service Bus (workload identity) or a log-only publisher locally.
var sbNamespace = cfg["ServiceBus:Namespace"];
if (!string.IsNullOrWhiteSpace(sbNamespace))
{
    builder.Services.AddSingleton(_ => new ServiceBusClient(sbNamespace, new DefaultAzureCredential()));
    builder.Services.AddSingleton<IBookingPublisher, ServiceBusBookingPublisher>();
}
else
{
    builder.Services.AddSingleton<IBookingPublisher, LogOnlyBookingPublisher>();
}

if (!string.IsNullOrWhiteSpace(cfg["Storage:BlobEndpoint"]) || !string.IsNullOrWhiteSpace(cfg["Storage:ConnectionString"]))
    builder.Services.AddSingleton<IImageStore, BlobImageStore>();
else
    builder.Services.AddSingleton<IImageStore, NoImageStore>();

builder.Services.AddScoped<BookingService>();
builder.Services.AddHealthChecks();

var app = builder.Build();

if (cfg.GetValue<bool>("Database:MigrateOnStartup"))
{
    using var scope = app.Services.CreateScope();
    await scope.ServiceProvider.GetRequiredService<TicketHubDbContext>().Database.MigrateAsync();
}

app.UseHttpMetrics();                       // http_requests_received_total etc. for Prometheus/Grafana
app.UseAuthentication();
app.UseAuthorization();

// Metrics are only served on the internal port 9090 (not exposed through the ingress).
app.MapMetrics("/metrics").RequireHost("*:9090");

// Liveness/readiness: does not touch the database, so an auto-paused SQL DB never kills the pods.
app.MapHealthChecks("/health").AllowAnonymous();

app.MapGet("/events", async (TicketHubDbContext db, CancellationToken ct) =>
    await db.Events.AsNoTracking().OrderBy(e => e.StartsAtUtc)
        .Select(e => new EventDto(e.Id, e.Name, e.Description, e.Venue, e.StartsAtUtc, e.Price, e.TotalSeats, e.AvailableSeats, e.ImageFile != null))
        .ToListAsync(ct));

app.MapGet("/events/{id:int}", async (int id, TicketHubDbContext db, CancellationToken ct) =>
    await db.Events.AsNoTracking().Where(e => e.Id == id)
        .Select(e => new EventDto(e.Id, e.Name, e.Description, e.Venue, e.StartsAtUtc, e.Price, e.TotalSeats, e.AvailableSeats, e.ImageFile != null))
        .FirstOrDefaultAsync(ct) is { } dto ? Results.Ok(dto) : Results.NotFound());

app.MapGet("/events/{id:int}/image", async (int id, TicketHubDbContext db, IImageStore store, CancellationToken ct) =>
{
    var file = await db.Events.AsNoTracking().Where(e => e.Id == id).Select(e => e.ImageFile).FirstOrDefaultAsync(ct);
    if (file is null) return Results.NotFound();
    var image = await store.OpenAsync(file, ct);
    return image is null ? Results.NotFound() : Results.Stream(image.Value.Content, image.Value.ContentType);
});

app.MapPost("/events/{id:int}/image", async (int id, IFormFile file, HttpContext http, TicketHubDbContext db, IImageStore store, CancellationToken ct) =>
{
    // Only listed admins (Auth:AdminObjectIds, comma separated) may upload; DevBypass allows it locally.
    var admins = (cfg["Auth:AdminObjectIds"] ?? "").Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
    if (!devBypass && !admins.Contains(UserInfo.UserId(http.User) ?? "-")) return Results.Forbid();
    if (file.Length is 0 or > ImageRules.MaxBytes) return Results.BadRequest("Image must be 1 byte - 2 MB.");
    if (!ImageRules.TryGetExtension(file.ContentType, out var ext)) return Results.BadRequest("Only JPEG, PNG or WebP.");

    var ev = await db.Events.FirstOrDefaultAsync(e => e.Id == id, ct);
    if (ev is null) return Results.NotFound();

    var blobName = $"event-{id}{ext}";
    await using var stream = file.OpenReadStream();
    await store.SaveAsync(blobName, stream, file.ContentType, ct);
    ev.ImageFile = blobName;
    await db.SaveChangesAsync(ct);
    return Results.NoContent();
}).RequireAuthorization().DisableAntiforgery();

app.MapPost("/bookings", async (CreateBookingRequest request, HttpContext http, BookingService bookings, CancellationToken ct) =>
{
    var userId = UserInfo.UserId(http.User);
    if (userId is null) return Results.Unauthorized();
    var result = await bookings.CreateAsync(userId, UserInfo.Email(http.User) ?? "unknown@example.com", request, ct);
    return result.Error switch
    {
        BookingError.None => Results.Created($"/bookings/{result.Booking!.Id}", result.Booking),
        BookingError.EventNotFound => Results.NotFound(),
        BookingError.InvalidQuantity => Results.BadRequest($"Quantity must be 1-{BookingService.MaxTicketsPerBooking}."),
        BookingError.NotEnoughSeats => Results.Conflict("Not enough seats left."),
        _ => Results.Problem("Booking could not be queued. Please try again."),
    };
}).RequireAuthorization();

app.MapGet("/bookings", async (HttpContext http, BookingService bookings, CancellationToken ct) =>
    UserInfo.UserId(http.User) is { } userId
        ? Results.Ok(await bookings.ListForUserAsync(userId, ct))
        : Results.Unauthorized()).RequireAuthorization();

app.Run();

public partial class Program;
