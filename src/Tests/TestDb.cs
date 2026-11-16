using Microsoft.Data.Sqlite;
using Microsoft.EntityFrameworkCore;
using TicketHub.Api.Services;
using TicketHub.Shared;

namespace TicketHub.Tests;

/// <summary>In-memory SQLite database seeded with the 4 sample events (same model as production).</summary>
public sealed class TestDb : IDisposable
{
    private readonly SqliteConnection _connection = new("DataSource=:memory:");

    public TestDb()
    {
        _connection.Open();
        using var db = Create();
        db.Database.EnsureCreated();
    }

    public TicketHubDbContext Create() =>
        new(new DbContextOptionsBuilder<TicketHubDbContext>().UseSqlite(_connection).Options);

    public void Dispose() => _connection.Dispose();
}

public sealed class FakePublisher : IBookingPublisher
{
    public List<BookingMessage> Sent { get; } = new();
    public bool Fail { get; set; }

    public Task PublishAsync(BookingMessage message, CancellationToken ct)
    {
        if (Fail) throw new InvalidOperationException("bus down");
        Sent.Add(message);
        return Task.CompletedTask;
    }
}
