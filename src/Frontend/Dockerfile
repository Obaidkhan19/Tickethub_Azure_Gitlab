# syntax=docker/dockerfile:1
# Build context = repository root:  docker build -f src/Frontend/Dockerfile .
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY Directory.Build.props ./
COPY src/Shared/Shared.csproj src/Shared/
COPY src/Frontend/Frontend.csproj src/Frontend/
RUN dotnet restore src/Frontend/Frontend.csproj
COPY src/Shared src/Shared
COPY src/Frontend src/Frontend
RUN dotnet publish src/Frontend/Frontend.csproj -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS runtime
WORKDIR /app
COPY --from=build /app ./
ENV ASPNETCORE_URLS="http://+:8080" \
    DOTNET_EnableDiagnostics=0
EXPOSE 8080
USER $APP_UID
ENTRYPOINT ["dotnet", "TicketHub.Frontend.dll"]
