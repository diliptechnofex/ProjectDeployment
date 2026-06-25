# syntax=docker/dockerfile:1

FROM mcr.microsoft.com/dotnet/sdk:8.0-bookworm-slim AS build
WORKDIR /src

COPY ["src/AksCicdDemo.Api/AksCicdDemo.Api.csproj", "src/AksCicdDemo.Api/"]
RUN dotnet restore "src/AksCicdDemo.Api/AksCicdDemo.Api.csproj"

COPY . .
RUN dotnet publish "src/AksCicdDemo.Api/AksCicdDemo.Api.csproj" \
    --configuration Release \
    --no-restore \
    --output /app/publish \
    /p:UseAppHost=false

FROM mcr.microsoft.com/dotnet/aspnet:8.0-bookworm-slim AS final
WORKDIR /app

ENV ASPNETCORE_HTTP_PORTS=8080 \
    ASPNETCORE_ENVIRONMENT=Production \
    DOTNET_EnableDiagnostics=0

EXPOSE 8080

COPY --from=build /app/publish .

USER app
ENTRYPOINT ["dotnet", "AksCicdDemo.Api.dll"]
