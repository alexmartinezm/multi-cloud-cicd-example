import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate, Trend } from 'k6/metrics';

// Custom metrics
const errorRate = new Rate('errors');
const responseTime = new Trend('response_time');

// Test configuration
export const options = {
  stages: [
    // Warm-up
    { duration: '30s', target: 10 },
    
    // Ramp-up
    { duration: '1m', target: 50 },
    
    // Sustained load
    { duration: '3m', target: 50 },
    
    // Peak load
    { duration: '1m', target: 100 },
    
    // Sustained peak
    { duration: '2m', target: 100 },
    
    // Ramp-down
    { duration: '1m', target: 10 },
    
    // Cool-down
    { duration: '30s', target: 0 },
  ],
  
  thresholds: {
    // Error rate should be less than 1%
    'errors': ['rate<0.01'],
    
    // 95% of requests should be below 500ms
    'http_req_duration': ['p(95)<500'],
    
    // 99% of requests should be below 1000ms
    'http_req_duration': ['p(99)<1000'],
    
    // Average response time should be below 200ms
    'http_req_duration': ['avg<200'],
    
    // HTTP failure rate should be less than 0.1%
    'http_req_failed': ['rate<0.001'],
    
    // Number of HTTP requests per second should be > 100
    'http_reqs': ['rate>100'],
  },
  
  // Environment variables
  env: {
    TARGET_URL: __ENV.TARGET_URL || 'http://localhost:3000',
    API_URL: __ENV.API_URL || 'http://localhost:5001',
  },
};

// Test scenarios
const scenarios = {
  // Health check endpoints
  healthCheck: {
    weight: 20,
    exec: 'healthCheck',
  },
  
  // Frontend pages
  frontendPages: {
    weight: 40,
    exec: 'frontendPages',
  },
  
  // API endpoints
  apiEndpoints: {
    weight: 30,
    exec: 'apiEndpoints',
  },
  
  // Mixed workflow
  userWorkflow: {
    weight: 10,
    exec: 'userWorkflow',
  },
};

// Setup function
export function setup() {
  const targetUrl = options.env.TARGET_URL;
  const apiUrl = options.env.API_URL;
  
  console.log(`Starting load test against: ${targetUrl}`);
  console.log(`API URL: ${apiUrl}`);
  
  // Warm-up request to ensure services are ready
  const warmupResponse = http.get(`${apiUrl}/health`);
  if (warmupResponse.status !== 200) {
    console.warn(`Warmup failed: ${warmupResponse.status}`);
  }
  
  return { targetUrl, apiUrl };
}

// Health check scenario
export function healthCheck(data) {
  const response = http.get(`${data.apiUrl}/health`);
  
  const success = check(response, {
    'health check status is 200': (r) => r.status === 200,
    'health check response time < 100ms': (r) => r.timings.duration < 100,
    'health check contains status': (r) => r.json().status !== undefined,
  });
  
  errorRate.add(!success);
  responseTime.add(response.timings.duration);
  
  sleep(1);
}

// Frontend pages scenario
export function frontendPages(data) {
  const pages = [
    '/',
    '/dashboard',
    '/monitoring', 
    '/deployments',
  ];
  
  const page = pages[Math.floor(Math.random() * pages.length)];
  const response = http.get(`${data.targetUrl}${page}`);
  
  const success = check(response, {
    'page status is 200': (r) => r.status === 200,
    'page response time < 2s': (r) => r.timings.duration < 2000,
    'page contains HTML': (r) => r.headers['Content-Type'] && r.headers['Content-Type'].includes('text/html'),
  });
  
  errorRate.add(!success);
  responseTime.add(response.timings.duration);
  
  sleep(2 + Math.random() * 3); // Simulate user reading time
}

// API endpoints scenario
export function apiEndpoints(data) {
  const endpoints = [
    '/health',
    '/health/ready',
    '/health/live',
    '/metrics',
  ];
  
  const endpoint = endpoints[Math.floor(Math.random() * endpoints.length)];
  const response = http.get(`${data.apiUrl}${endpoint}`);
  
  const success = check(response, {
    'API status is 200': (r) => r.status === 200,
    'API response time < 300ms': (r) => r.timings.duration < 300,
    'API returns JSON': (r) => {
      try {
        JSON.parse(r.body);
        return true;
      } catch {
        return endpoint === '/metrics'; // Metrics endpoint returns plain text
      }
    },
  });
  
  errorRate.add(!success);
  responseTime.add(response.timings.duration);
  
  sleep(0.5 + Math.random() * 1);
}

// User workflow scenario
export function userWorkflow(data) {
  // Simulate a complete user workflow
  
  // 1. Visit homepage
  let response = http.get(`${data.targetUrl}/`);
  check(response, {
    'homepage loaded': (r) => r.status === 200,
  });
  
  sleep(2);
  
  // 2. Check application health
  response = http.get(`${data.apiUrl}/health`);
  check(response, {
    'health check passed': (r) => r.status === 200,
  });
  
  sleep(1);
  
  // 3. Visit dashboard (if exists)
  response = http.get(`${data.targetUrl}/dashboard`);
  check(response, {
    'dashboard accessible': (r) => r.status === 200 || r.status === 404, // 404 is ok if page doesn't exist
  });
  
  sleep(3);
  
  // 4. Check metrics
  response = http.get(`${data.apiUrl}/metrics`);
  check(response, {
    'metrics available': (r) => r.status === 200,
  });
  
  sleep(2);
}

// Teardown function
export function teardown(data) {
  console.log('Load test completed');
  
  // Final health check
  const finalHealthCheck = http.get(`${data.apiUrl}/health`);
  if (finalHealthCheck.status === 200) {
    console.log('Application is still healthy after load test');
  } else {
    console.warn(`Application health check failed after load test: ${finalHealthCheck.status}`);
  }
}

// Helper functions
export function randomSleep(min = 1, max = 3) {
  sleep(min + Math.random() * (max - min));
}

// Stress test scenario (can be run separately)
export const stressOptions = {
  stages: [
    { duration: '1m', target: 200 },
    { duration: '2m', target: 400 },
    { duration: '1m', target: 600 },
    { duration: '2m', target: 800 },
    { duration: '1m', target: 1000 },
    { duration: '5m', target: 1000 },
    { duration: '2m', target: 0 },
  ],
  thresholds: {
    'http_req_duration': ['p(95)<1000'],
    'http_req_failed': ['rate<0.05'],
  },
};

// Spike test scenario
export const spikeOptions = {
  stages: [
    { duration: '30s', target: 10 },
    { duration: '30s', target: 500 }, // Spike
    { duration: '1m', target: 500 },
    { duration: '30s', target: 10 },
    { duration: '30s', target: 0 },
  ],
  thresholds: {
    'http_req_duration': ['p(95)<2000'],
    'http_req_failed': ['rate<0.1'],
  },
};
