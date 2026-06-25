using Xunit;
using AksCicdDemo.Api.Models;
using AksCicdDemo.Api.Services;

namespace AksCicdDemo.Api.Tests;

public sealed class InMemoryProductServiceTests
{
    [Fact]
    public void GetAll_ReturnsSeededProducts()
    {
        var service = new InMemoryProductService();

        var products = service.GetAll();

        Assert.Equal(2, products.Count);
    }

    [Fact]
    public void Create_AddsAndReturnsProduct()
    {
        var service = new InMemoryProductService();

        var created = service.Create(new CreateProductRequest("Monitor Arm", 79.95m));

        Assert.True(created.Id > 2);
        Assert.Equal("Monitor Arm", created.Name);
        Assert.Equal(created, service.GetById(created.Id));
    }

    [Fact]
    public void Update_MissingProduct_ReturnsFalse()
    {
        var service = new InMemoryProductService();

        var result = service.Update(999, new UpdateProductRequest("Missing", 10m));

        Assert.False(result);
    }

    [Fact]
    public void Delete_ExistingProduct_RemovesIt()
    {
        var service = new InMemoryProductService();

        var result = service.Delete(1);

        Assert.True(result);
        Assert.Null(service.GetById(1));
    }
}
