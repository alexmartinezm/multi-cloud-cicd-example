using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using System.Net;
using System.Text.Json;
using Xunit;

namespace MultiCloudCicd.Tests.IntegrationTests
{
    public class HealthControllerIntegrationTests : IClassFixture<WebApplicationFactory<Program>>
    {
        private readonly WebApplicationFactory<Program> _factory;
        private readonly HttpClient _client;

        public HealthControllerIntegrationTests(WebApplicationFactory<Program> factory)
        {
            _factory = factory;
            _client = _factory.CreateClient();
        }

        [Fact]
        public async Task Get_Health_ReturnsOkResponse()
        {
            // Act
            var response = await _client.GetAsync("/health");

            // Assert
            response.EnsureSuccessStatusCode();
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            
            var content = await response.Content.ReadAsStringAsync();
            Assert.NotEmpty(content);
            
            // Verify JSON structure
            var jsonDocument = JsonDocument.Parse(content);
            var root = jsonDocument.RootElement;
            
            Assert.True(root.TryGetProperty("status", out _));
            Assert.True(root.TryGetProperty("timestamp", out _));
            Assert.True(root.TryGetProperty("environment", out _));
            Assert.True(root.TryGetProperty("version", out _));
        }

        [Fact]
        public async Task Get_Health_Ready_ReturnsOkResponse()
        {
            // Act
            var response = await _client.GetAsync("/health/ready");

            // Assert
            response.EnsureSuccessStatusCode();
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            
            var content = await response.Content.ReadAsStringAsync();
            Assert.NotEmpty(content);
            
            // Verify JSON structure
            var jsonDocument = JsonDocument.Parse(content);
            var root = jsonDocument.RootElement;
            
            Assert.True(root.TryGetProperty("status", out _));
            Assert.True(root.TryGetProperty("checks", out _));
        }

        [Fact]
        public async Task Get_Health_Live_ReturnsOkResponse()
        {
            // Act
            var response = await _client.GetAsync("/health/live");

            // Assert
            response.EnsureSuccessStatusCode();
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            
            var content = await response.Content.ReadAsStringAsync();
            Assert.NotEmpty(content);
            
            // Verify JSON structure
            var jsonDocument = JsonDocument.Parse(content);
            var root = jsonDocument.RootElement;
            
            Assert.True(root.TryGetProperty("status", out var statusElement));
            Assert.Equal("Healthy", statusElement.GetString());
        }

        [Fact]
        public async Task Get_Health_Metrics_ReturnsOkResponse()
        {
            // Act
            var response = await _client.GetAsync("/health/metrics");

            // Assert
            response.EnsureSuccessStatusCode();
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        }

        [Fact]
        public async Task Health_Endpoints_ReturnCorrectContentType()
        {
            // Arrange
            var endpoints = new[] { "/health", "/health/ready", "/health/live" };

            foreach (var endpoint in endpoints)
            {
                // Act
                var response = await _client.GetAsync(endpoint);

                // Assert
                response.EnsureSuccessStatusCode();
                Assert.Equal("application/json; charset=utf-8", response.Content.Headers.ContentType?.ToString());
            }
        }

        [Fact]
        public async Task Health_Endpoints_Performance_Test()
        {
            // Arrange
            var endpoints = new[] { "/health", "/health/ready", "/health/live" };
            var tasks = new List<Task<HttpResponseMessage>>();

            // Act - Make concurrent requests
            for (int i = 0; i < 10; i++)
            {
                foreach (var endpoint in endpoints)
                {
                    tasks.Add(_client.GetAsync(endpoint));
                }
            }

            var responses = await Task.WhenAll(tasks);

            // Assert
            foreach (var response in responses)
            {
                response.EnsureSuccessStatusCode();
                Assert.Equal(HttpStatusCode.OK, response.StatusCode);
            }
        }

        [Fact]
        public async Task Health_Check_Contains_Environment_Information()
        {
            // Act
            var response = await _client.GetAsync("/health");

            // Assert
            response.EnsureSuccessStatusCode();
            
            var content = await response.Content.ReadAsStringAsync();
            var jsonDocument = JsonDocument.Parse(content);
            var root = jsonDocument.RootElement;
            
            Assert.True(root.TryGetProperty("environment", out var environmentElement));
            var environment = environmentElement.GetString();
            Assert.NotNull(environment);
            Assert.NotEmpty(environment);
        }

        [Fact]
        public async Task Ready_Check_Contains_Dependency_Status()
        {
            // Act
            var response = await _client.GetAsync("/health/ready");

            // Assert
            response.EnsureSuccessStatusCode();
            
            var content = await response.Content.ReadAsStringAsync();
            var jsonDocument = JsonDocument.Parse(content);
            var root = jsonDocument.RootElement;
            
            Assert.True(root.TryGetProperty("checks", out var checksElement));
            Assert.True(checksElement.ValueKind == JsonValueKind.Array || checksElement.ValueKind == JsonValueKind.Object);
        }

        [Fact]
        public async Task Health_Endpoints_Return_Consistent_Response_Structure()
        {
            // Arrange
            var healthResponse = await _client.GetAsync("/health");
            var readyResponse = await _client.GetAsync("/health/ready");
            var liveResponse = await _client.GetAsync("/health/live");

            // Assert
            healthResponse.EnsureSuccessStatusCode();
            readyResponse.EnsureSuccessStatusCode();
            liveResponse.EnsureSuccessStatusCode();

            var healthContent = await healthResponse.Content.ReadAsStringAsync();
            var readyContent = await readyResponse.Content.ReadAsStringAsync();
            var liveContent = await liveResponse.Content.ReadAsStringAsync();

            // All should be valid JSON
            Assert.DoesNotThrow(() => JsonDocument.Parse(healthContent));
            Assert.DoesNotThrow(() => JsonDocument.Parse(readyContent));
            Assert.DoesNotThrow(() => JsonDocument.Parse(liveContent));
        }

        [Theory]
        [InlineData("/health")]
        [InlineData("/health/ready")]
        [InlineData("/health/live")]
        public async Task Health_Endpoints_Return_Success_Status_Code(string endpoint)
        {
            // Act
            var response = await _client.GetAsync(endpoint);

            // Assert
            Assert.Equal(HttpStatusCode.OK, response.StatusCode);
        }
    }
}
