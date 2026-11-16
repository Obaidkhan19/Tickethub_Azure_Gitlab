namespace TicketHub.Shared;

public static class SeedData
{
    public static readonly Event[] Events =
    {
        new() { Id = 1, Name = "Cloud Native Summit 2027", Description = "Two days of talks on Kubernetes, GitOps and platform engineering.",
                Venue = "Berlin Congress Center", StartsAtUtc = new DateTime(2027, 3, 18, 9, 0, 0, DateTimeKind.Utc),
                Price = 149.00m, TotalSeats = 300, AvailableSeats = 300 },
        new() { Id = 2, Name = "Jazz Under the Stars", Description = "An open-air evening with three jazz quartets.",
                Venue = "Open Air Stage, Munich", StartsAtUtc = new DateTime(2027, 6, 12, 19, 30, 0, DateTimeKind.Utc),
                Price = 59.50m, TotalSeats = 500, AvailableSeats = 500 },
        new() { Id = 3, Name = "DevOps Days Live", Description = "Hands-on workshops on CI/CD, IaC and observability.",
                Venue = "Hamburg Messe", StartsAtUtc = new DateTime(2027, 5, 7, 8, 30, 0, DateTimeKind.Utc),
                Price = 89.00m, TotalSeats = 250, AvailableSeats = 250 },
        new() { Id = 4, Name = "Indie Film Night", Description = "Short films from independent European directors.",
                Venue = "Cinema Babylon, Berlin", StartsAtUtc = new DateTime(2027, 4, 2, 20, 0, 0, DateTimeKind.Utc),
                Price = 14.00m, TotalSeats = 120, AvailableSeats = 120 },
    };
}
