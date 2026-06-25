namespace AksCicdDemo.Api.Models;

public sealed record Product(
    int Id,
    string Name,
    decimal Price,
    DateTimeOffset CreatedAtUtc);
