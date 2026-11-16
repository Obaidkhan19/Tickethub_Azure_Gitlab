using Xunit;
using TicketHub.Api.Services;

namespace TicketHub.Tests;

public class ImageRulesTests
{
    [Theory]
    [InlineData("image/jpeg", ".jpg")]
    [InlineData("image/PNG", ".png")]
    [InlineData("image/webp", ".webp")]
    public void Accepts_known_image_types(string contentType, string extension)
    {
        Assert.True(ImageRules.TryGetExtension(contentType, out var ext));
        Assert.Equal(extension, ext);
    }

    [Theory]
    [InlineData("text/html")]
    [InlineData("application/x-msdownload")]
    [InlineData(null)]
    public void Rejects_everything_else(string? contentType) =>
        Assert.False(ImageRules.TryGetExtension(contentType, out _));
}
