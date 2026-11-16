using Microsoft.AspNetCore.Mvc.RazorPages;
using TicketHub.Frontend.Services;
using TicketHub.Shared;

namespace TicketHub.Frontend.Pages.Events;

public class DetailsModel(TicketApiClient api, IConfiguration cfg) : PageModel
{
    public EventDto? Event { get; private set; }
    public string ImageUrl => $"{cfg["Api:PublicPath"]!.TrimEnd('/')}/events/{Event!.Id}/image";

    public async Task OnGetAsync(int id, CancellationToken ct) => Event = await api.GetEventAsync(id, ct);
}
