using Microsoft.EntityFrameworkCore;
using TicketHub.Shared;

namespace TicketHub.Api.Services;

public interface IBookingPublisher
{
    Task PublishAsync(BookingMessage message, CancellationToken ct);
}

public enum BookingError { None, EventNotFound, InvalidQuantity, NotEnoughSeats, PublishFailed }

public record BookingResult(BookingError Error, BookingDto? Booking)
{
    public bool Ok => Error == BookingError.None;
}

/// <summary>
/// Booking flow: reserve seats atomically, save the booking as "Pending", then send a Service Bus message.
/// The Azure Function later marks it "Confirmed" and sends the e-mail.
/// </summary>
public class BookingService(TicketHubDbContext db, IBookingPublisher publisher, ILogger<BookingService> log)
{
    public const int MaxTicketsPerBooking = 10;

    public async Task<BookingResult> CreateAsync(string userId, string userEmail, CreateBookingRequest request, CancellationToken ct = default)
    {
        if (request.Quantity < 1 || request.Quantity > MaxTicketsPerBooking)
            return new(BookingError.InvalidQuantity, null);

        var ev = await db.Events.AsNoTracking().FirstOrDefaultAsync(e => e.Id == request.EventId, ct);
        if (ev is null) return new(BookingError.EventNotFound, null);

        var booking = new Booking
        {
            Id = Guid.NewGuid(),
            EventId = ev.Id,
            UserId = userId,
            UserEmail = userEmail,
            Quantity = request.Quantity,
            Status = BookingStatus.Pending,
            CreatedAtUtc = DateTime.UtcNow,
        };

        // Retry-safe execution strategy wrapper (needed for SQL retry on transient errors / serverless resume).
        var strategy = db.Database.CreateExecutionStrategy();
        var reserved = await strategy.ExecuteAsync(async () =>
        {
            db.ChangeTracker.Clear();
            await using var tx = await db.Database.BeginTransactionAsync(ct);
            var q = request.Quantity;
            // Atomic seat reservation: only succeeds while enough seats remain (no overselling).
            var updated = await db.Events
                .Where(e => e.Id == request.EventId && e.AvailableSeats >= q)
                .ExecuteUpdateAsync(s => s.SetProperty(e => e.AvailableSeats, e => e.AvailableSeats - q), ct);
            if (updated == 0) return false;

            db.Bookings.Add(booking);
            await db.SaveChangesAsync(ct);
            await tx.CommitAsync(ct);
            return true;
        });

        if (!reserved) return new(BookingError.NotEnoughSeats, null);

        try
        {
            await publisher.PublishAsync(new BookingMessage(booking.Id, booking.EventId, booking.UserEmail, booking.Quantity), ct);
        }
        catch (Exception ex)
        {
            log.LogError(ex, "Could not publish booking {BookingId}; releasing seats", booking.Id);
            await ReleaseAsync(booking, ct);
            return new(BookingError.PublishFailed, null);
        }

        return new(BookingError.None, ToDto(booking, ev.Name, ev.Price));
    }

    public async Task<IReadOnlyList<BookingDto>> ListForUserAsync(string userId, CancellationToken ct = default) =>
        await db.Bookings.AsNoTracking()
            .Where(b => b.UserId == userId)
            .OrderByDescending(b => b.CreatedAtUtc)
            .Select(b => new BookingDto(b.Id, b.EventId, b.Event!.Name, b.Quantity, b.Quantity * b.Event.Price, b.Status, b.CreatedAtUtc))
            .ToListAsync(ct);

    private async Task ReleaseAsync(Booking booking, CancellationToken ct)
    {
        var q = booking.Quantity;
        await db.Events.Where(e => e.Id == booking.EventId)
            .ExecuteUpdateAsync(s => s.SetProperty(e => e.AvailableSeats, e => e.AvailableSeats + q), ct);
        await db.Bookings.Where(b => b.Id == booking.Id)
            .ExecuteUpdateAsync(s => s.SetProperty(b => b.Status, BookingStatus.Failed), ct);
    }

    private static BookingDto ToDto(Booking b, string eventName, decimal price) =>
        new(b.Id, b.EventId, eventName, b.Quantity, b.Quantity * price, b.Status, b.CreatedAtUtc);
}
