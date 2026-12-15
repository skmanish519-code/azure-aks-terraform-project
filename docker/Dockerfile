# ---------- Build stage ----------
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src

# Restore first so the dependency layer is cached between builds
COPY DevOpsApp/DevOpsApp.csproj ./DevOpsApp/
RUN dotnet restore ./DevOpsApp/DevOpsApp.csproj

COPY DevOpsApp/ ./DevOpsApp/
RUN dotnet publish ./DevOpsApp/DevOpsApp.csproj -c Release -o /app/publish --no-restore

# ---------- Runtime stage ----------
FROM mcr.microsoft.com/dotnet/aspnet:8.0
WORKDIR /app
COPY --from=build /app/publish .

# Run as the built-in non-root user that ships with the .NET 8 images
USER $APP_UID

EXPOSE 5000
ENTRYPOINT ["dotnet", "DevOpsApp.dll"]
