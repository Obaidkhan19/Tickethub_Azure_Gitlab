using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc.RazorPages;
using TicketHub.Frontend.Services;
using TicketHub.Shared;

namespace TicketHub.Frontend.Pages.Bookings;

[Authorize]
public class IndexModel(TicketApiClient api) : PageModel
{
    public IReadOnlyList<BookingDto> Bookings { get; private set; } = [];

    public async Task OnGetAsync(CancellationToken ct) => Bookings = await api.GetMyBookingsAsync(ct);
}
