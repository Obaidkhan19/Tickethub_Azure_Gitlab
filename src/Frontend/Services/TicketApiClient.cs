using System.Net;
using System.Net.Http.Headers;
using System.Net.Http.Json;
using Microsoft.Identity.Web;
using TicketHub.Shared;

namespace TicketHub.Frontend.Services;

public class ApiException(string message, HttpStatusCode status) : Exception(message)
{
    public HttpStatusCode Status { get; } = status;
}

/// <summary>Typed client for the TicketHub API. Adds the signed-in user's Entra access token.</summary>
public class TicketApiClient(HttpClient http, IConfiguration cfg, IServiceProvider services)
{
    public Task<List<EventDto>?> GetEventsAsync(CancellationToken ct = default) =>
        http.GetFromJsonAsync<List<EventDto>>("events", ct);

    public async Task<EventDto?> GetEventAsync(int id, CancellationToken ct = default)
    {
        var response = await http.GetAsync($"events/{id}", ct);
        if (response.StatusCode == HttpStatusCode.NotFound) return null;
        response.EnsureSuccessStatusCode();
        return await response.Content.ReadFromJsonAsync<EventDto>(ct);
    }

    public async Task<BookingDto> CreateBookingAsync(CreateBookingRequest request, CancellationToken ct = default)
    {
        using var message = new HttpRequestMessage(HttpMethod.Post, "bookings") { Content = JsonContent.Create(request) };
        await AuthorizeAsync(message);
        var response = await http.SendAsync(message, ct);
        if (!response.IsSuccessStatusCode)
            throw new ApiException((await response.Content.ReadAsStringAsync(ct)).Trim('"'), response.StatusCode);
        return (await response.Content.ReadFromJsonAsync<BookingDto>(ct))!;
    }

    public async Task<List<BookingDto>> GetMyBookingsAsync(CancellationToken ct = default)
    {
        using var message = new HttpRequestMessage(HttpMethod.Get, "bookings");
        await AuthorizeAsync(message);
        var response = await http.SendAsync(message, ct);
        response.EnsureSuccessStatusCode();
        return await response.Content.ReadFromJsonAsync<List<BookingDto>>(ct) ?? new();
    }

    private async Task AuthorizeAsync(HttpRequestMessage message)
    {
        if (cfg.GetValue<bool>("Auth:DevBypass")) return; // local compose: API trusts a fake user
        var tokens = services.GetRequiredService<ITokenAcquisition>();
        var token = await tokens.GetAccessTokenForUserAsync(new[] { cfg["Api:Scope"]! });
        message.Headers.Authorization = new AuthenticationHeaderValue("Bearer", token);
    }
}
