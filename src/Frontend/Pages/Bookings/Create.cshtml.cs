using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.AspNetCore.Mvc.RazorPages;
using TicketHub.Frontend.Services;
using TicketHub.Shared;

namespace TicketHub.Frontend.Pages.Bookings;

[Authorize]
public class CreateModel(TicketApiClient api) : PageModel
{
    public EventDto? Event { get; private set; }
    [BindProperty] public int Quantity { get; set; } = 1;
    public string? Error { get; private set; }

    public async Task OnGetAsync(int eventId, CancellationToken ct) => Event = await api.GetEventAsync(eventId, ct);

    public async Task<IActionResult> OnPostAsync(int eventId, CancellationToken ct)
    {
        try
        {
            await api.CreateBookingAsync(new CreateBookingRequest(eventId, Quantity), ct);
            TempData["Message"] = "Booking received - you will get a confirmation e-mail shortly.";
            return RedirectToPage("Index");
        }
        catch (ApiException ex)
        {
            Error = ex.Message;
            Event = await api.GetEventAsync(eventId, ct);
            return Page();
        }
    }
}
