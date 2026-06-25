using System.Collections.Concurrent;
using AksCicdDemo.Api.Models;

namespace AksCicdDemo.Api.Services;

public sealed class InMemoryProductService : IProductService
{
    private readonly ConcurrentDictionary<int, Product> _products = new();
    private int _nextId = 2;

    public InMemoryProductService()
    {
        _products[1] = new Product(1, "Mechanical Keyboard", 129.00m, DateTimeOffset.UtcNow);
        _products[2] = new Product(2, "USB-C Dock", 189.00m, DateTimeOffset.UtcNow);
    }

    public IReadOnlyCollection<Product> GetAll() =>
        _products.Values.OrderBy(product => product.Id).ToArray();

    public Product? GetById(int id) =>
        _products.GetValueOrDefault(id);

    public Product Create(CreateProductRequest request)
    {
        var id = Interlocked.Increment(ref _nextId);
        var product = new Product(id, request.Name.Trim(), request.Price, DateTimeOffset.UtcNow);
        _products[id] = product;
        return product;
    }

    public bool Update(int id, UpdateProductRequest request)
    {
        if (!_products.TryGetValue(id, out var existing))
        {
            return false;
        }

        var updated = existing with
        {
            Name = request.Name.Trim(),
            Price = request.Price
        };

        return _products.TryUpdate(id, updated, existing);
    }

    public bool Delete(int id) =>
        _products.TryRemove(id, out _);
}
