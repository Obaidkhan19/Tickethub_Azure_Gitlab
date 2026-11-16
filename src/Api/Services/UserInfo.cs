using System.Security.Claims;

namespace TicketHub.Api.Services;

public static class UserInfo
{
    public static string? UserId(ClaimsPrincipal u) => First(u,
        "oid", "http://schemas.microsoft.com/identity/claims/objectidentifier", ClaimTypes.NameIdentifier, "sub");

    public static string? Email(ClaimsPrincipal u) => First(u,
        "preferred_username", "email", ClaimTypes.Email, "upn", ClaimTypes.Upn);

    private static string? First(ClaimsPrincipal u, params string[] types) =>
        types.Select(t => u.FindFirstValue(t)).FirstOrDefault(v => !string.IsNullOrWhiteSpace(v));
}
