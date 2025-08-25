// Environment setup for Jest tests

// Set NODE_ENV to test
process.env.NODE_ENV = 'test'

// Mock Next.js environment variables
process.env.NEXT_PUBLIC_API_URL = 'http://localhost:5001'
process.env.NEXT_PUBLIC_APP_NAME = 'Multi-Cloud CI/CD Test'
process.env.NEXT_PUBLIC_APP_VERSION = '1.0.0-test'

// Mock other environment variables that might be used in tests
process.env.JEST_WORKER_ID = '1'
