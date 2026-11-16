using System.Text.Json;
using Azure.Messaging.ServiceBus;
using TicketHub.Shared;

namespace TicketHub.Api.Services;

/// <summary>Sends booking messages to the Service Bus queue (passwordless via workload identity).</summary>
public sealed class ServiceBusBookingPublisher(ServiceBusClient client, IConfiguration cfg) : IBookingPublisher, IAsyncDisposable
{
    private readonly ServiceBusSender _sender = client.CreateSender(cfg["ServiceBus:Queue"] ?? "bookings");

    public Task PublishAsync(BookingMessage message, CancellationToken ct) =>
        _sender.SendMessageAsync(new ServiceBusMessage(JsonSerializer.Serialize(message))
        {
            ContentType = "application/json",
            MessageId = message.BookingId.ToString(),
        }, ct);

    public ValueTask DisposeAsync() => _sender.DisposeAsync();
}

/// <summary>Used for local docker-compose runs where no Service Bus exists.</summary>
public sealed class LogOnlyBookingPublisher(ILogger<LogOnlyBookingPublisher> log) : IBookingPublisher
{
    public Task PublishAsync(BookingMessage message, CancellationToken ct)
    {
        log.LogWarning("ServiceBus not configured - booking {BookingId} stays Pending", message.BookingId);
        return Task.CompletedTask;
    }
}
