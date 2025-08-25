using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Moq;
using Xunit;
using MultiCloudCicd.Api.Controllers;

namespace MultiCloudCicd.Tests.UnitTests
{
    public class HealthControllerTests
    {
        private readonly Mock<ILogger<HealthController>> _mockLogger;
        private readonly Mock<IHostEnvironment> _mockEnvironment;
        private readonly HealthController _controller;

        public HealthControllerTests()
        {
            _mockLogger = new Mock<ILogger<HealthController>>();
            _mockEnvironment = new Mock<IHostEnvironment>();
            _controller = new HealthController(_mockLogger.Object, _mockEnvironment.Object);
        }

        [Fact]
        public async Task Get_ReturnsOkResult_WithHealthStatus()
        {
            // Arrange
            _mockEnvironment.Setup(x => x.EnvironmentName).Returns("Test");

            // Act
            var result = await _controller.Get();

            // Assert
            var okResult = Assert.IsType<OkObjectResult>(result);
            var healthStatus = okResult.Value;
            
            Assert.NotNull(healthStatus);
            
            // Verify the response contains expected properties
            var properties = healthStatus.GetType().GetProperties();
            Assert.Contains(properties, p => p.Name == "Status");
            Assert.Contains(properties, p => p.Name == "Timestamp");
            Assert.Contains(properties, p => p.Name == "Environment");
            Assert.Contains(properties, p => p.Name == "Version");
        }

        [Fact]
        public async Task GetReady_ReturnsOkResult_WhenApplicationIsReady()
        {
            // Arrange
            _mockEnvironment.Setup(x => x.EnvironmentName).Returns("Development");

            // Act
            var result = await _controller.GetReady();

            // Assert
            var okResult = Assert.IsType<OkObjectResult>(result);
            var readinessStatus = okResult.Value;
            
            Assert.NotNull(readinessStatus);
            
            // Verify the response contains expected properties
            var properties = readinessStatus.GetType().GetProperties();
            Assert.Contains(properties, p => p.Name == "Status");
            Assert.Contains(properties, p => p.Name == "Checks");
        }

        [Fact]
        public async Task GetLive_ReturnsOkResult_WhenApplicationIsLive()
        {
            // Arrange & Act
            var result = await _controller.GetLive();

            // Assert
            var okResult = Assert.IsType<OkObjectResult>(result);
            var livenessStatus = okResult.Value;
            
            Assert.NotNull(livenessStatus);
            
            // Verify the response contains status property
            var statusProperty = livenessStatus.GetType().GetProperty("Status");
            Assert.NotNull(statusProperty);
            
            var statusValue = statusProperty.GetValue(livenessStatus)?.ToString();
            Assert.Equal("Healthy", statusValue);
        }

        [Theory]
        [InlineData("Development")]
        [InlineData("Staging")]
        [InlineData("Production")]
        public async Task Get_ReturnsCorrectEnvironment_ForDifferentEnvironments(string environment)
        {
            // Arrange
            _mockEnvironment.Setup(x => x.EnvironmentName).Returns(environment);

            // Act
            var result = await _controller.Get();

            // Assert
            var okResult = Assert.IsType<OkObjectResult>(result);
            var healthStatus = okResult.Value;
            
            var environmentProperty = healthStatus.GetType().GetProperty("Environment");
            Assert.NotNull(environmentProperty);
            
            var environmentValue = environmentProperty.GetValue(healthStatus)?.ToString();
            Assert.Equal(environment, environmentValue);
        }

        [Fact]
        public async Task Get_LogsHealthCheckRequest()
        {
            // Arrange
            _mockEnvironment.Setup(x => x.EnvironmentName).Returns("Test");

            // Act
            await _controller.Get();

            // Assert
            _mockLogger.Verify(
                x => x.Log(
                    LogLevel.Information,
                    It.IsAny<EventId>(),
                    It.Is<It.IsAnyType>((v, t) => v.ToString().Contains("Health check")),
                    It.IsAny<Exception>(),
                    It.IsAny<Func<It.IsAnyType, Exception, string>>()),
                Times.Once);
        }

        [Fact]
        public async Task GetReady_PerformsDependencyChecks()
        {
            // Arrange
            _mockEnvironment.Setup(x => x.EnvironmentName).Returns("Test");

            // Act
            var result = await _controller.GetReady();

            // Assert
            var okResult = Assert.IsType<OkObjectResult>(result);
            var readinessStatus = okResult.Value;
            
            var checksProperty = readinessStatus.GetType().GetProperty("Checks");
            Assert.NotNull(checksProperty);
            
            var checks = checksProperty.GetValue(readinessStatus);
            Assert.NotNull(checks);
        }

        [Fact]
        public async Task GetMetrics_ReturnsOkResult_WithMetricsData()
        {
            // Act
            var result = await _controller.GetMetrics();

            // Assert
            Assert.IsType<OkObjectResult>(result);
        }

        [Fact]
        public void Controller_HasCorrectRouteAttributes()
        {
            // Arrange
            var controllerType = typeof(HealthController);

            // Act
            var routeAttribute = controllerType.GetCustomAttributes(typeof(RouteAttribute), false)
                .FirstOrDefault() as RouteAttribute;

            // Assert
            Assert.NotNull(routeAttribute);
        }

        [Fact]
        public void HealthEndpoint_HasCorrectHttpGetAttribute()
        {
            // Arrange
            var methodInfo = typeof(HealthController).GetMethod("Get");

            // Act
            var httpGetAttribute = methodInfo?.GetCustomAttributes(typeof(HttpGetAttribute), false)
                .FirstOrDefault() as HttpGetAttribute;

            // Assert
            Assert.NotNull(httpGetAttribute);
        }

        [Fact]
        public void ReadyEndpoint_HasCorrectHttpGetAttribute()
        {
            // Arrange
            var methodInfo = typeof(HealthController).GetMethod("GetReady");

            // Act
            var httpGetAttribute = methodInfo?.GetCustomAttributes(typeof(HttpGetAttribute), false)
                .FirstOrDefault() as HttpGetAttribute;

            // Assert
            Assert.NotNull(httpGetAttribute);
        }

        [Fact]
        public void LiveEndpoint_HasCorrectHttpGetAttribute()
        {
            // Arrange
            var methodInfo = typeof(HealthController).GetMethod("GetLive");

            // Act
            var httpGetAttribute = methodInfo?.GetCustomAttributes(typeof(HttpGetAttribute), false)
                .FirstOrDefault() as HttpGetAttribute;

            // Assert
            Assert.NotNull(httpGetAttribute);
        }
    }
}
