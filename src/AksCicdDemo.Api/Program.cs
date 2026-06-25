using AksCicdDemo.Api.Services;
using System.Reflection;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllers();
builder.Services.AddProblemDetails();
builder.Services.AddHealthChecks();
builder.Services.AddSingleton<IProductService, InMemoryProductService>();

var app = builder.Build();

app.UseExceptionHandler();

app.MapGet("/", (IConfiguration configuration) => Results.Ok(new
{
    service = "aks-cicd-demo-api",
    message = configuration["APP_MESSAGE"] ?? "Hello from ASP.NET Core",
    environment = app.Environment.EnvironmentName,
    endpoints = new[] { "/api/products", "/api/info", "/health/live", "/health/ready" }
}));

app.MapGet("/api/info", () => Results.Ok(new
{
    service = "aks-cicd-demo-api",
    version = Assembly.GetExecutingAssembly().GetName().Version?.ToString() ?? "unknown",
    releaseSha = Environment.GetEnvironmentVariable("RELEASE_SHA") ?? "local",
    machine = Environment.MachineName,
    utc = DateTimeOffset.UtcNow
}));

app.MapHealthChecks("/health/live", new HealthCheckOptions
{
    Predicate = _ => false
});

app.MapHealthChecks("/health/ready");
app.MapControllers();

app.Run();

public partial class Program;
