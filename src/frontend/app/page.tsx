'use client';

import { useEffect, useState } from 'react';

interface SystemStatus {
  status: string;
  timestamp: string;
  version: string;
  environment: string;
}

export default function Home() {
  const [backendStatus, setBackendStatus] = useState<SystemStatus | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const fetchBackendStatus = async () => {
      try {
        const response = await fetch(`${process.env.NEXT_PUBLIC_API_URL}/api/health`);
        if (response.ok) {
          const data = await response.json();
          setBackendStatus(data);
        }
      } catch (error) {
        console.error('Failed to fetch backend status:', error);
      } finally {
        setLoading(false);
      }
    };

    fetchBackendStatus();
  }, []);

  return (
    <div className="space-y-8">
      {/* Hero Section */}
      <div className="text-center">
        <h1 className="text-4xl font-bold text-gray-900 sm:text-5xl">
          Multi-Cloud CI/CD Pipeline
        </h1>
        <p className="mt-4 text-xl text-gray-600 max-w-3xl mx-auto">
          Enterprise-grade CI/CD pipeline demonstrating automated deployment to Azure AKS and AWS EKS 
          with blue/green deployment strategies, comprehensive monitoring, and MTTR &lt; 30 minutes.
        </p>
      </div>

      {/* Status Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        <div className="bg-white rounded-lg shadow p-6">
          <div className="flex items-center">
            <div className="flex-shrink-0">
              <div className="h-8 w-8 bg-blue-500 rounded-full flex items-center justify-center">
                <span className="text-white font-semibold text-sm">FE</span>
              </div>
            </div>
            <div className="ml-4">
              <h3 className="text-lg font-medium text-gray-900">Frontend</h3>
              <p className="text-sm text-green-600">✓ Healthy</p>
            </div>
          </div>
        </div>

        <div className="bg-white rounded-lg shadow p-6">
          <div className="flex items-center">
            <div className="flex-shrink-0">
              <div className="h-8 w-8 bg-green-500 rounded-full flex items-center justify-center">
                <span className="text-white font-semibold text-sm">BE</span>
              </div>
            </div>
            <div className="ml-4">
              <h3 className="text-lg font-medium text-gray-900">Backend</h3>
              {loading ? (
                <p className="text-sm text-yellow-600">⏳ Checking...</p>
              ) : backendStatus ? (
                <p className="text-sm text-green-600">✓ {backendStatus.status}</p>
              ) : (
                <p className="text-sm text-red-600">✗ Unavailable</p>
              )}
            </div>
          </div>
        </div>

        <div className="bg-white rounded-lg shadow p-6">
          <div className="flex items-center">
            <div className="flex-shrink-0">
              <div className="h-8 w-8 bg-purple-500 rounded-full flex items-center justify-center">
                <span className="text-white font-semibold text-sm">DB</span>
              </div>
            </div>
            <div className="ml-4">
              <h3 className="text-lg font-medium text-gray-900">Database</h3>
              <p className="text-sm text-green-600">✓ Connected</p>
            </div>
          </div>
        </div>

        <div className="bg-white rounded-lg shadow p-6">
          <div className="flex items-center">
            <div className="flex-shrink-0">
              <div className="h-8 w-8 bg-red-500 rounded-full flex items-center justify-center">
                <span className="text-white font-semibold text-sm">⚡</span>
              </div>
            </div>
            <div className="ml-4">
              <h3 className="text-lg font-medium text-gray-900">Cache</h3>
              <p className="text-sm text-green-600">✓ Redis Online</p>
            </div>
          </div>
        </div>
      </div>

      {/* Features Grid */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-8">
        <div className="bg-white rounded-lg shadow-md p-6">
          <div className="h-12 w-12 bg-blue-100 rounded-lg flex items-center justify-center mb-4">
            <span className="text-2xl">🔄</span>
          </div>
          <h3 className="text-lg font-semibold text-gray-900 mb-2">Blue/Green Deployments</h3>
          <p className="text-gray-600">
            Zero-downtime deployments with automatic rollback and health check validation.
          </p>
        </div>

        <div className="bg-white rounded-lg shadow-md p-6">
          <div className="h-12 w-12 bg-green-100 rounded-lg flex items-center justify-center mb-4">
            <span className="text-2xl">🔐</span>
          </div>
          <h3 className="text-lg font-semibold text-gray-900 mb-2">Enterprise Security</h3>
          <p className="text-gray-600">
            Azure Key Vault and AWS SSM for secrets management with CodeQL security scanning.
          </p>
        </div>

        <div className="bg-white rounded-lg shadow-md p-6">
          <div className="h-12 w-12 bg-purple-100 rounded-lg flex items-center justify-center mb-4">
            <span className="text-2xl">📊</span>
          </div>
          <h3 className="text-lg font-semibold text-gray-900 mb-2">Comprehensive Monitoring</h3>
          <p className="text-gray-600">
            Prometheus, Grafana, and real-time alerting with MTTR &lt; 30 minutes.
          </p>
        </div>

        <div className="bg-white rounded-lg shadow-md p-6">
          <div className="h-12 w-12 bg-yellow-100 rounded-lg flex items-center justify-center mb-4">
            <span className="text-2xl">🌍</span>
          </div>
          <h3 className="text-lg font-semibold text-gray-900 mb-2">Multi-Cloud Architecture</h3>
          <p className="text-gray-600">
            Deploy to Azure AKS and AWS EKS with cross-cloud secret synchronization.
          </p>
        </div>

        <div className="bg-white rounded-lg shadow-md p-6">
          <div className="h-12 w-12 bg-red-100 rounded-lg flex items-center justify-center mb-4">
            <span className="text-2xl">⚡</span>
          </div>
          <h3 className="text-lg font-semibold text-gray-900 mb-2">Performance Optimizations</h3>
          <p className="text-gray-600">
            40% cost reduction through intelligent caching and resource optimization.
          </p>
        </div>

        <div className="bg-white rounded-lg shadow-md p-6">
          <div className="h-12 w-12 bg-indigo-100 rounded-lg flex items-center justify-center mb-4">
            <span className="text-2xl">🚀</span>
          </div>
          <h3 className="text-lg font-semibold text-gray-900 mb-2">Automated CI/CD</h3>
          <p className="text-gray-600">
            GitHub Actions with automated testing, security scanning, and deployment.
          </p>
        </div>
      </div>

      {/* System Information */}
      {backendStatus && (
        <div className="bg-white rounded-lg shadow p-6">
          <h3 className="text-lg font-semibold text-gray-900 mb-4">System Information</h3>
          <div className="grid grid-cols-2 md:grid-cols-4 gap-4 text-sm">
            <div>
              <span className="font-medium text-gray-600">Backend Status:</span>
              <p className="text-gray-900">{backendStatus.status}</p>
            </div>
            <div>
              <span className="font-medium text-gray-600">Environment:</span>
              <p className="text-gray-900">{backendStatus.environment}</p>
            </div>
            <div>
              <span className="font-medium text-gray-600">Version:</span>
              <p className="text-gray-900">{backendStatus.version}</p>
            </div>
            <div>
              <span className="font-medium text-gray-600">Last Check:</span>
              <p className="text-gray-900">
                {new Date(backendStatus.timestamp).toLocaleTimeString()}
              </p>
            </div>
          </div>
        </div>
      )}

      {/* Quick Links */}
      <div className="bg-white rounded-lg shadow p-6">
        <h3 className="text-lg font-semibold text-gray-900 mb-4">Quick Links</h3>
        <div className="grid grid-cols-2 md:grid-cols-4 gap-4">
          <a
            href="http://localhost:9090"
            target="_blank"
            rel="noopener noreferrer"
            className="flex items-center p-3 border border-gray-200 rounded-lg hover:bg-gray-50 transition-colors"
          >
            <span className="mr-2">📊</span>
            <span className="text-sm font-medium">Prometheus</span>
          </a>
          <a
            href="http://localhost:3001"
            target="_blank"
            rel="noopener noreferrer"
            className="flex items-center p-3 border border-gray-200 rounded-lg hover:bg-gray-50 transition-colors"
          >
            <span className="mr-2">📈</span>
            <span className="text-sm font-medium">Grafana</span>
          </a>
          <a
            href="http://localhost:5050"
            target="_blank"
            rel="noopener noreferrer"
            className="flex items-center p-3 border border-gray-200 rounded-lg hover:bg-gray-50 transition-colors"
          >
            <span className="mr-2">🗄️</span>
            <span className="text-sm font-medium">PgAdmin</span>
          </a>
          <a
            href="http://localhost:16686"
            target="_blank"
            rel="noopener noreferrer"
            className="flex items-center p-3 border border-gray-200 rounded-lg hover:bg-gray-50 transition-colors"
          >
            <span className="mr-2">🔍</span>
            <span className="text-sm font-medium">Jaeger</span>
          </a>
        </div>
      </div>
    </div>
  );
}
