using Microsoft.EntityFrameworkCore;

namespace TicketHub.Shared;

public class TicketHubDbContext(DbContextOptions<TicketHubDbContext> options) : DbContext(options)
{
    public DbSet<Event> Events => Set<Event>();
    public DbSet<Booking> Bookings => Set<Booking>();

    protected override void OnModelCreating(ModelBuilder b)
    {
        b.Entity<Event>(e =>
        {
            e.Property(x => x.Name).HasMaxLength(200).IsRequired();
            e.Property(x => x.Description).HasMaxLength(2000).IsRequired();
            e.Property(x => x.Venue).HasMaxLength(200).IsRequired();
            e.Property(x => x.Price).HasPrecision(10, 2);
            e.Property(x => x.ImageFile).HasMaxLength(260);
            e.HasData(SeedData.Events);
        });

        b.Entity<Booking>(e =>
        {
            e.Property(x => x.UserId).HasMaxLength(100).IsRequired();
            e.Property(x => x.UserEmail).HasMaxLength(320).IsRequired();
            e.Property(x => x.Status).HasMaxLength(20).IsRequired();
            e.HasIndex(x => x.UserId);
            e.HasOne(x => x.Event).WithMany().HasForeignKey(x => x.EventId).OnDelete(DeleteBehavior.Restrict);
        });
    }
}
