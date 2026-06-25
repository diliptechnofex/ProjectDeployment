#!/usr/bin/env bash
set -euo pipefail

dotnet restore AksCicdDemo.sln
dotnet build AksCicdDemo.sln --configuration Release --no-restore
dotnet test AksCicdDemo.sln --configuration Release --no-build
dotnet run --project src/AksCicdDemo.Api/AksCicdDemo.Api.csproj
