using AksCicdDemo.Api.Models;

namespace AksCicdDemo.Api.Services;

public interface IProductService
{
    IReadOnlyCollection<Product> GetAll();
    Product? GetById(int id);
    Product Create(CreateProductRequest request);
    bool Update(int id, UpdateProductRequest request);
    bool Delete(int id);
}
