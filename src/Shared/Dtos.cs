namespace TicketHub.Shared;

public record EventDto(int Id, string Name, string Description, string Venue, DateTime StartsAtUtc,
    decimal Price, int TotalSeats, int AvailableSeats, bool HasImage);

public record CreateBookingRequest(int EventId, int Quantity);

public record BookingDto(Guid Id, int EventId, string EventName, int Quantity, decimal TotalPrice,
    string Status, DateTime CreatedAtUtc);
