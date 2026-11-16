using Xunit;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging.Abstractions;
using TicketHub.Api.Services;
using TicketHub.Shared;

namespace TicketHub.Tests;

public class BookingServiceTests
{
    private static BookingService Create(TestDb testDb, FakePublisher publisher) =>
        new(testDb.Create(), publisher, NullLogger<BookingService>.Instance);

    [Fact]
    public async Task Creates_pending_booking_reserves_seats_and_sends_message()
    {
        using var testDb = new TestDb();
        var publisher = new FakePublisher();

        var result = await Create(testDb, publisher).CreateAsync("user-1", "a@b.c", new CreateBookingRequest(1, 3));

        Assert.True(result.Ok);
        Assert.Equal(BookingStatus.Pending, result.Booking!.Status);
        Assert.Equal(3 * 149.00m, result.Booking.TotalPrice);

        using var db = testDb.Create();
        Assert.Equal(297, (await db.Events.FindAsync(1))!.AvailableSeats);
        var message = Assert.Single(publisher.Sent);
        Assert.Equal(result.Booking.Id, message.BookingId);
        Assert.Equal("a@b.c", message.UserEmail);
    }

    [Fact]
    public async Task Rejects_when_not_enough_seats_and_changes_nothing()
    {
        using var testDb = new TestDb();
        var publisher = new FakePublisher();
        var service = Create(testDb, publisher);

        // Event 4 has 120 seats: book 10 x 12 = 120, then one more must fail.
        for (var i = 0; i < 12; i++)
            Assert.True((await service.CreateAsync("u", "u@x.y", new CreateBookingRequest(4, 10))).Ok);

        var result = await service.CreateAsync("u", "u@x.y", new CreateBookingRequest(4, 1));

        Assert.Equal(BookingError.NotEnoughSeats, result.Error);
        using var db = testDb.Create();
        Assert.Equal(0, (await db.Events.FindAsync(4))!.AvailableSeats);
        Assert.Equal(12, publisher.Sent.Count);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-2)]
    [InlineData(11)]
    public async Task Rejects_invalid_quantity(int quantity)
    {
        using var testDb = new TestDb();
        var publisher = new FakePublisher();

        var result = await Create(testDb, publisher).CreateAsync("u", "u@x.y", new CreateBookingRequest(1, quantity));

        Assert.Equal(BookingError.InvalidQuantity, result.Error);
        Assert.Empty(publisher.Sent);
    }

    [Fact]
    public async Task Rejects_unknown_event()
    {
        using var testDb = new TestDb();
        var result = await Create(testDb, new FakePublisher()).CreateAsync("u", "u@x.y", new CreateBookingRequest(999, 1));
        Assert.Equal(BookingError.EventNotFound, result.Error);
    }

    [Fact]
    public async Task Releases_seats_and_marks_booking_failed_when_the_bus_is_down()
    {
        using var testDb = new TestDb();

        var result = await Create(testDb, new FakePublisher { Fail = true })
            .CreateAsync("u", "u@x.y", new CreateBookingRequest(2, 2));

        Assert.Equal(BookingError.PublishFailed, result.Error);
        using var db = testDb.Create();
        Assert.Equal(500, (await db.Events.FindAsync(2))!.AvailableSeats);
        Assert.Equal(BookingStatus.Failed, (await db.Bookings.SingleAsync()).Status);
    }

    [Fact]
    public async Task Lists_only_the_bookings_of_the_current_user_newest_first()
    {
        using var testDb = new TestDb();
        var service = Create(testDb, new FakePublisher());
        await service.CreateAsync("alice", "alice@x.y", new CreateBookingRequest(1, 1));
        await service.CreateAsync("bob", "bob@x.y", new CreateBookingRequest(2, 1));
        await Task.Delay(20);
        await service.CreateAsync("alice", "alice@x.y", new CreateBookingRequest(3, 2));

        var mine = await Create(testDb, new FakePublisher()).ListForUserAsync("alice");

        Assert.Equal(2, mine.Count);
        Assert.Equal("DevOps Days Live", mine[0].EventName);
        Assert.All(mine, b => Assert.NotEqual("Jazz Under the Stars", b.EventName));
    }
}
