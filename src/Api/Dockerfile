# syntax=docker/dockerfile:1
# Build context = repository root:  docker build -f src/Api/Dockerfile .
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY Directory.Build.props ./
COPY src/Shared/Shared.csproj src/Shared/
COPY src/Api/Api.csproj src/Api/
RUN dotnet restore src/Api/Api.csproj
COPY src/Shared src/Shared
COPY src/Api src/Api
RUN dotnet publish src/Api/Api.csproj -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS runtime
WORKDIR /app
COPY --from=build /app ./
# 8080 = API, 9090 = Prometheus metrics (internal only)
ENV ASPNETCORE_URLS="http://+:8080;http://+:9090" \
    DOTNET_EnableDiagnostics=0
EXPOSE 8080 9090
# Non-root: the official image ships a built-in unprivileged user (uid 1654).
USER $APP_UID
ENTRYPOINT ["dotnet", "TicketHub.Api.dll"]
