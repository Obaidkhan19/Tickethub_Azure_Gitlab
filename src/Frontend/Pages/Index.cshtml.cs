using Microsoft.AspNetCore.Mvc.RazorPages;
using TicketHub.Frontend.Services;
using TicketHub.Shared;

namespace TicketHub.Frontend.Pages;

public class IndexModel(TicketApiClient api, IConfiguration cfg, ILogger<IndexModel> log) : PageModel
{
    public IReadOnlyList<EventDto> Events { get; private set; } = [];
    public string? Error { get; private set; }

    public string ImageUrl(int id) => $"{cfg["Api:PublicPath"]!.TrimEnd('/')}/events/{id}/image";

    public async Task OnGetAsync(CancellationToken ct)
    {
        try { Events = await api.GetEventsAsync(ct) ?? []; }
        catch (HttpRequestException ex)
        {
            log.LogError(ex, "API unavailable");
            Error = "The event service is temporarily unavailable (the database may be waking up). Please retry in a minute.";
        }
    }
}
