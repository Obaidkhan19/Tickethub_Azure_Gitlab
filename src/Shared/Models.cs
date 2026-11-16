namespace TicketHub.Shared;

public class Event
{
    public int Id { get; set; }
    public string Name { get; set; } = "";
    public string Description { get; set; } = "";
    public string Venue { get; set; } = "";
    public DateTime StartsAtUtc { get; set; }
    public decimal Price { get; set; }
    public int TotalSeats { get; set; }
    public int AvailableSeats { get; set; }
    /// <summary>Blob name inside the event-images container (null = no image uploaded).</summary>
    public string? ImageFile { get; set; }
}

public static class BookingStatus
{
    public const string Pending = "Pending";
    public const string Confirmed = "Confirmed";
    public const string Failed = "Failed";
}

public class Booking
{
    public Guid Id { get; set; }
    public int EventId { get; set; }
    public Event? Event { get; set; }
    /// <summary>Entra ID object id of the user.</summary>
    public string UserId { get; set; } = "";
    public string UserEmail { get; set; } = "";
    public int Quantity { get; set; }
    public string Status { get; set; } = BookingStatus.Pending;
    public DateTime CreatedAtUtc { get; set; }
    public DateTime? ConfirmedAtUtc { get; set; }
}

/// <summary>Message sent API -> Service Bus queue "bookings" -> Azure Function.</summary>
public record BookingMessage(Guid BookingId, int EventId, string UserEmail, int Quantity);
