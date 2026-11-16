using Azure.Identity;
using Azure.Storage.Blobs;
using Azure.Storage.Blobs.Models;

namespace TicketHub.Api.Services;

public static class ImageRules
{
    public const long MaxBytes = 2 * 1024 * 1024;

    private static readonly Dictionary<string, string> Extensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ["image/jpeg"] = ".jpg",
        ["image/png"] = ".png",
        ["image/webp"] = ".webp",
    };

    public static bool TryGetExtension(string? contentType, out string extension)
    {
        extension = "";
        return contentType is not null && Extensions.TryGetValue(contentType, out extension!);
    }
}

public interface IImageStore
{
    Task SaveAsync(string blobName, Stream content, string contentType, CancellationToken ct);
    Task<(Stream Content, string ContentType)?> OpenAsync(string blobName, CancellationToken ct);
}

/// <summary>Event images in Azure Blob Storage (managed identity in Azure, connection string for Azurite locally).</summary>
public sealed class BlobImageStore : IImageStore
{
    private readonly BlobContainerClient _container;

    public BlobImageStore(IConfiguration cfg)
    {
        var name = cfg["Storage:Container"] ?? "event-images";
        var conn = cfg["Storage:ConnectionString"];
        var endpoint = cfg["Storage:BlobEndpoint"];
        var service = !string.IsNullOrEmpty(conn)
            ? new BlobServiceClient(conn)
            : new BlobServiceClient(new Uri(endpoint!), new DefaultAzureCredential());
        _container = service.GetBlobContainerClient(name);
    }

    public async Task SaveAsync(string blobName, Stream content, string contentType, CancellationToken ct)
    {
        await _container.CreateIfNotExistsAsync(cancellationToken: ct);
        await _container.GetBlobClient(blobName).UploadAsync(content,
            new BlobUploadOptions { HttpHeaders = new BlobHttpHeaders { ContentType = contentType } }, ct);
    }

    public async Task<(Stream Content, string ContentType)?> OpenAsync(string blobName, CancellationToken ct)
    {
        var blob = _container.GetBlobClient(blobName);
        if (!await blob.ExistsAsync(ct)) return null;
        var result = await blob.DownloadStreamingAsync(cancellationToken: ct);
        return (result.Value.Content, result.Value.Details.ContentType);
    }
}

/// <summary>Fallback when storage is not configured.</summary>
public sealed class NoImageStore : IImageStore
{
    public Task SaveAsync(string blobName, Stream content, string contentType, CancellationToken ct) =>
        throw new InvalidOperationException("Blob storage is not configured.");

    public Task<(Stream Content, string ContentType)?> OpenAsync(string blobName, CancellationToken ct) =>
        Task.FromResult<(Stream, string)?>(null);
}
