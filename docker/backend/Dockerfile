# ============================================================================
# Multi-stage Dockerfile for .NET 8 Backend API
# ============================================================================

# Base runtime image
FROM mcr.microsoft.com/dotnet/aspnet:8.0 AS base
WORKDIR /app
EXPOSE 5000
EXPOSE 5001

# Create non-root user for security
RUN addgroup --system --gid 1001 appgroup && \
    adduser --system --uid 1001 --ingroup appgroup appuser

# Install curl for health checks
RUN apt-get update && \
    apt-get install -y curl && \
    rm -rf /var/lib/apt/lists/*

# Build stage
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
ARG BUILD_CONFIGURATION=Release
WORKDIR /src

# Copy csproj files and restore dependencies
COPY ["src/backend/MultiCloudCicd.Api.csproj", "src/backend/"]
RUN dotnet restore "src/backend/MultiCloudCicd.Api.csproj"

# Copy source code
COPY src/backend/ src/backend/

# Build the application
WORKDIR "/src/src/backend"
RUN dotnet build -c $BUILD_CONFIGURATION -o /app/build

# Publish stage
FROM build AS publish
ARG BUILD_CONFIGURATION=Release
RUN dotnet publish -c $BUILD_CONFIGURATION -o /app/publish /p:UseAppHost=false

# Development stage
FROM mcr.microsoft.com/dotnet/sdk:8.0 AS development
WORKDIR /app

# Install dev tools
RUN dotnet tool install --global dotnet-ef && \
    dotnet tool install --global dotnet-watch && \
    export PATH="$PATH:/root/.dotnet/tools"

# Copy source for development
COPY src/backend/ .

# Set environment for development
ENV ASPNETCORE_ENVIRONMENT=Development
ENV DOTNET_USE_POLLING_FILE_WATCHER=true

# Run with hot reload
CMD ["dotnet", "watch", "run", "--urls", "http://0.0.0.0:5000"]

# Final production stage
FROM base AS final
WORKDIR /app

# Copy published application
COPY --from=publish /app/publish .

# Switch to non-root user
USER appuser

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=30s --retries=3 \
    CMD curl -f http://localhost:5000/health || exit 1

# Set entry point
ENTRYPOINT ["dotnet", "MultiCloudCicd.Api.dll"]
