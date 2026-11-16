using Azure.Communication.Email;
using Microsoft.Azure.Functions.Worker;
using Microsoft.Azure.Functions.Worker.Builder;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using TicketHub.Shared;
using Microsoft.Extensions.Hosting;

var builder = FunctionsApplication.CreateBuilder(args);

builder.Services
    .AddApplicationInsightsTelemetryWorkerService()
    .ConfigureFunctionsApplicationInsights();

// SQL connection string arrives as an app setting that is a Key Vault reference (resolved by the platform).
builder.Services.AddDbContext<TicketHubDbContext>(o => o.UseSqlServer(
    Environment.GetEnvironmentVariable("SqlConnection"),
    sql => sql.EnableRetryOnFailure(maxRetryCount: 8, maxRetryDelay: TimeSpan.FromSeconds(20), errorNumbersToAdd: null)));

var acs = Environment.GetEnvironmentVariable("AcsConnectionString");
if (!string.IsNullOrWhiteSpace(acs))
    builder.Services.AddSingleton(new EmailClient(acs));

builder.Build().Run();
