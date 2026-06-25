using System.ComponentModel.DataAnnotations;

namespace AksCicdDemo.Api.Models;

public sealed record CreateProductRequest(
    [property: Required, StringLength(100, MinimumLength = 2)] string Name,
    [property: Range(typeof(decimal), "0.01", "1000000")] decimal Price);

public sealed record UpdateProductRequest(
    [property: Required, StringLength(100, MinimumLength = 2)] string Name,
    [property: Range(typeof(decimal), "0.01", "1000000")] decimal Price);
