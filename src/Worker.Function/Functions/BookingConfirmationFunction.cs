using System.Text.Json;
using Azure;
using Azure.Communication.Email;
using Azure.Messaging.ServiceBus;
using Microsoft.Azure.Functions.Worker;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using TicketHub.Shared;

namespace TicketHub.Worker.Functions;

/// <summary>
/// Triggered by a message on the Service Bus queue "bookings".
/// Marks the booking "Confirmed" in Azure SQL and sends a confirmation e-mail (Azure Communication Services).
/// Failures throw, so Service Bus retries (MaxDeliveryCount) and finally dead-letters the message.
/// </summary>
public class BookingConfirmationFunction(TicketHubDbContext db, ILogger<BookingConfirmationFunction> log, EmailClient? email = null)
{
    private static readonly JsonSerializerOptions Json = new(JsonSerializerDefaults.Web);

    [Function("BookingConfirmation")]
    public async Task Run(
        [ServiceBusTrigger("bookings", Connection = "ServiceBusConnection")] ServiceBusReceivedMessage message,
        CancellationToken ct)
    {
        var payload = JsonSerializer.Deserialize<BookingMessage>(message.Body.ToString(), Json)
            ?? throw new InvalidOperationException("Empty booking message");

        var booking = await db.Bookings.Include(b => b.Event).FirstOrDefaultAsync(b => b.Id == payload.BookingId, ct)
            ?? throw new InvalidOperationException($"Booking {payload.BookingId} not found");

        if (booking.Status == BookingStatus.Confirmed)
        {
            log.LogInformation("Booking {BookingId} already confirmed - skipping (idempotent)", booking.Id);
            return;
        }

        booking.Status = BookingStatus.Confirmed;
        booking.ConfirmedAtUtc = DateTime.UtcNow;
        await db.SaveChangesAsync(ct);
        log.LogInformation("Booking {BookingId} confirmed", booking.Id);

        await SendEmailAsync(booking, ct);
    }

    private async Task SendEmailAsync(Booking booking, CancellationToken ct)
    {
        var sender = Environment.GetEnvironmentVariable("EmailSender");
        if (email is null || string.IsNullOrWhiteSpace(sender))
        {
            log.LogWarning("Azure Communication Services is not configured - skipping e-mail for {BookingId}", booking.Id);
            return;
        }

        try
        {
            var name = booking.Event?.Name ?? "your event";
            var text = $"Your booking is confirmed.\n\nEvent: {name}\nTickets: {booking.Quantity}\nBooking id: {booking.Id}";
            var html = $"<h2>Booking confirmed</h2><p><b>{System.Net.WebUtility.HtmlEncode(name)}</b><br/>Tickets: {booking.Quantity}<br/>Booking id: {booking.Id}</p>";
            await email.SendAsync(WaitUntil.Started, sender, booking.UserEmail, $"TicketHub: booking confirmed for {name}", html, text, ct);
        }
        catch (Exception ex)
        {
            // The booking is already confirmed; a mail problem must not undo it or retry the whole message.
            log.LogError(ex, "Confirmation e-mail for {BookingId} failed", booking.Id);
        }
    }
}
