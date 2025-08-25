const nextJest = require('next/jest')

const createJestConfig = nextJest({
  // Provide the path to your Next.js app to load next.config.js and .env files
  dir: './../../src/frontend',
})

// Add any custom config to be passed to Jest
const customJestConfig = {
  // Add more setup options before each test is run
  setupFilesAfterEnv: ['<rootDir>/jest.setup.js'],
  
  // if using TypeScript with a baseUrl set to the root directory then you need the below for alias' to work
  moduleDirectories: ['node_modules', '<rootDir>/'],
  
  testEnvironment: 'jest-environment-jsdom',
  
  // Test file patterns
  testMatch: [
    '<rootDir>/**/__tests__/**/*.(js|jsx|ts|tsx)',
    '<rootDir>/**/*.(test|spec).(js|jsx|ts|tsx)'
  ],
  
  // Module file extensions
  moduleFileExtensions: ['js', 'jsx', 'ts', 'tsx', 'json'],
  
  // Transform files
  transform: {
    '^.+\\.(js|jsx|ts|tsx)$': ['babel-jest', { presets: ['next/babel'] }],
  },
  
  // Module name mapping for imports
  moduleNameMapping: {
    '^@/(.*)$': '<rootDir>/../../src/frontend/$1',
    '^@/components/(.*)$': '<rootDir>/../../src/frontend/components/$1',
    '^@/lib/(.*)$': '<rootDir>/../../src/frontend/lib/$1',
    '^@/app/(.*)$': '<rootDir>/../../src/frontend/app/$1',
  },
  
  // Coverage settings
  collectCoverage: true,
  collectCoverageFrom: [
    '../../src/frontend/**/*.{js,jsx,ts,tsx}',
    '!../../src/frontend/**/*.d.ts',
    '!../../src/frontend/node_modules/**',
    '!../../src/frontend/.next/**',
    '!../../src/frontend/coverage/**',
    '!../../src/frontend/jest.config.js',
    '!../../src/frontend/next.config.js',
  ],
  
  coverageDirectory: '<rootDir>/coverage',
  
  coverageReporters: [
    'text',
    'text-summary',
    'html',
    'lcov',
    'clover'
  ],
  
  // Coverage thresholds
  coverageThreshold: {
    global: {
      branches: 70,
      functions: 70,
      lines: 70,
      statements: 70,
    },
  },
  
  // Test environment variables
  testEnvironmentOptions: {
    customExportConditions: [''],
  },
  
  // Setup for test environment
  setupFiles: ['<rootDir>/jest.env.js'],
  
  // Ignore patterns
  testPathIgnorePatterns: [
    '<rootDir>/../../src/frontend/.next/',
    '<rootDir>/../../src/frontend/node_modules/',
  ],
  
  // Transform ignore patterns
  transformIgnorePatterns: [
    '/node_modules/',
    '^.+\\.module\\.(css|sass|scss)$',
  ],
  
  // Verbose output
  verbose: true,
  
  // Clear mocks between tests
  clearMocks: true,
  
  // Restore mocks after each test
  restoreMocks: true,
}

// createJestConfig is exported this way to ensure that next/jest can load the Next.js config which is async
module.exports = createJestConfig(customJestConfig)
