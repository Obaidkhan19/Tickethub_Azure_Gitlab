using Azure.Identity;
using Azure.Monitor.OpenTelemetry.AspNetCore;
using Microsoft.AspNetCore.Authentication;
using Microsoft.AspNetCore.HttpOverrides;
using Microsoft.Identity.Web;
using Microsoft.Identity.Web.UI;
using TicketHub.Frontend.Services;

var builder = WebApplication.CreateBuilder(args);
var cfg = builder.Configuration;
var devBypass = cfg.GetValue<bool>("Auth:DevBypass");

// Entra client secret is read from Key Vault via workload identity (secret name: AzureAd--ClientSecret).
if (!string.IsNullOrWhiteSpace(cfg["KeyVault:Uri"]))
    cfg.AddAzureKeyVault(new Uri(cfg["KeyVault:Uri"]!), new DefaultAzureCredential());

if (!string.IsNullOrWhiteSpace(cfg["ApplicationInsights:ConnectionString"]))
    builder.Services.AddOpenTelemetry().UseAzureMonitor(o => o.ConnectionString = cfg["ApplicationInsights:ConnectionString"]);

// The ingress terminates TLS - trust X-Forwarded-* so the OIDC redirect URI is https://<host>/signin-oidc.
builder.Services.Configure<ForwardedHeadersOptions>(o =>
{
    o.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto | ForwardedHeaders.XForwardedHost;
    o.KnownNetworks.Clear();
    o.KnownProxies.Clear();
});

var razor = builder.Services.AddRazorPages();
if (devBypass)
{
    builder.Services.AddAuthentication("Dev").AddScheme<AuthenticationSchemeOptions, DevAuthHandler>("Dev", null);
}
else
{
    builder.Services.AddAuthentication(Microsoft.AspNetCore.Authentication.OpenIdConnect.OpenIdConnectDefaults.AuthenticationScheme)
        .AddMicrosoftIdentityWebApp(cfg.GetSection("AzureAd"))
        .EnableTokenAcquisitionToCallDownstreamApi(new[] { cfg["Api:Scope"]! })
        .AddInMemoryTokenCaches(); // single replica; use a distributed cache (Redis) to scale out
    razor.AddMicrosoftIdentityUI();
}
builder.Services.AddAuthorization();
builder.Services.AddHttpClient<TicketApiClient>(c => c.BaseAddress = new Uri(cfg["Api:BaseUrl"]!.TrimEnd('/') + "/"));
builder.Services.AddHealthChecks();

var app = builder.Build();
app.UseForwardedHeaders();
app.UseStaticFiles();
app.UseRouting();
app.UseAuthentication();
app.UseAuthorization();
app.MapHealthChecks("/health").AllowAnonymous();
app.MapRazorPages();
if (!devBypass) app.MapControllers(); // /MicrosoftIdentity/Account/SignIn|SignOut
app.Run();
