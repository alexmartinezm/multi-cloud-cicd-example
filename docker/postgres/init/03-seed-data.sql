-- Multi-Cloud CI/CD Example - Seed Data Script
-- This script inserts initial data for development and testing

-- Set search path
SET search_path TO app, public;

-- Insert sample users
INSERT INTO users (
    email, username, password_hash, first_name, last_name, status, email_verified
) VALUES
(
    'admin@multicloud.dev',
    'admin',
    '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LYi5.WjgBw8gANNDK', -- password: admin123
    'Admin',
    'User',
    'active',
    TRUE
),
(
    'developer@multicloud.dev',
    'developer',
    '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LYi5.WjgBw8gANNDK', -- password: dev123
    'Developer',
    'User',
    'active',
    TRUE
),
(
    'tester@multicloud.dev',
    'tester',
    '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LYi5.WjgBw8gANNDK', -- password: test123
    'Test',
    'User',
    'active',
    TRUE
),
(
    'demo@multicloud.dev',
    'demo',
    '$2a$12$LQv3c1yqBWVHxkd0LHAkCOYz6TtxMQJqhN8/LYi5.WjgBw8gANNDK', -- password: demo123
    'Demo',
    'User',
    'active',
    TRUE
)
ON CONFLICT (email) DO NOTHING;

-- Insert sample feature flags
INSERT INTO feature_flags (
    name, description, is_enabled, rollout_percentage
) VALUES
(
    'new_dashboard',
    'Enable the new dashboard interface',
    TRUE,
    100
),
(
    'advanced_monitoring',
    'Enable advanced monitoring features',
    TRUE,
    50
),
(
    'multi_cloud_deployment',
    'Enable multi-cloud deployment features',
    TRUE,
    25
),
(
    'experimental_features',
    'Enable experimental features for beta testing',
    FALSE,
    0
),
(
    'enhanced_security',
    'Enable enhanced security features',
    TRUE,
    75
)
ON CONFLICT (name) DO NOTHING;

-- Insert sample health check entries
INSERT INTO health_checks (
    service_name, component, status, response_time_ms, message
) VALUES
(
    'backend-api',
    'database',
    'healthy',
    15,
    'Database connection is healthy'
),
(
    'backend-api',
    'redis',
    'healthy',
    5,
    'Redis cache is responding normally'
),
(
    'backend-api',
    'external-api',
    'healthy',
    120,
    'External API is reachable'
),
(
    'frontend',
    'static-assets',
    'healthy',
    25,
    'Static assets are loading correctly'
),
(
    'monitoring',
    'prometheus',
    'healthy',
    30,
    'Prometheus is collecting metrics'
),
(
    'monitoring',
    'grafana',
    'healthy',
    45,
    'Grafana dashboards are accessible'
);

-- Insert sample performance metrics
INSERT INTO performance_metrics (
    metric_name, metric_type, value, unit, service_name, hostname
) VALUES
(
    'http_requests_total',
    'counter',
    1234.0,
    'requests',
    'backend-api',
    'backend-1'
),
(
    'http_request_duration_seconds',
    'histogram',
    0.045,
    'seconds',
    'backend-api',
    'backend-1'
),
(
    'memory_usage_bytes',
    'gauge',
    536870912.0,
    'bytes',
    'backend-api',
    'backend-1'
),
(
    'cpu_usage_percent',
    'gauge',
    25.5,
    'percent',
    'backend-api',
    'backend-1'
),
(
    'database_connections_active',
    'gauge',
    8.0,
    'connections',
    'postgres',
    'postgres-1'
),
(
    'redis_operations_total',
    'counter',
    5678.0,
    'operations',
    'redis',
    'redis-1'
);

-- Insert sample application logs
INSERT INTO application_logs (
    level, message, source, properties
) VALUES
(
    'info',
    'Application started successfully',
    'startup',
    '{"version": "1.0.0", "environment": "development"}'
),
(
    'info',
    'Database migrations completed',
    'database',
    '{"migrations_applied": 5, "duration_ms": 1250}'
),
(
    'warn',
    'High memory usage detected',
    'monitoring',
    '{"memory_usage": "85%", "threshold": "80%"}'
),
(
    'error',
    'Failed to connect to external service',
    'external-api',
    '{"service": "payment-gateway", "error_code": "TIMEOUT", "retry_count": 3}'
),
(
    'info',
    'User logged in successfully',
    'auth',
    '{"user_id": "123e4567-e89b-12d3-a456-426614174000", "login_method": "email"}'
),
(
    'debug',
    'Cache hit for user preferences',
    'cache',
    '{"cache_key": "user_prefs_123", "hit_rate": "95%"}'
);

-- Insert sample background jobs
INSERT INTO background_jobs (
    queue_name, job_type, payload, status, priority
) VALUES
(
    'default',
    'email_notification',
    '{"to": "user@example.com", "template": "welcome", "data": {"name": "John Doe"}}',
    'completed',
    0
),
(
    'high_priority',
    'user_data_export',
    '{"user_id": "123e4567-e89b-12d3-a456-426614174000", "format": "json"}',
    'pending',
    10
),
(
    'analytics',
    'generate_daily_report',
    '{"date": "2024-01-15", "include_metrics": ["users", "performance", "errors"]}',
    'running',
    5
),
(
    'cleanup',
    'cleanup_old_logs',
    '{"retention_days": 30, "batch_size": 1000}',
    'pending',
    -5
);

-- Insert sample notifications
INSERT INTO notifications (
    user_id, type, title, message, data
) VALUES
(
    (SELECT id FROM users WHERE email = 'admin@multicloud.dev'),
    'system',
    'System Maintenance Scheduled',
    'A system maintenance window is scheduled for tonight at 2:00 AM UTC.',
    '{"maintenance_type": "database_upgrade", "estimated_duration": "30 minutes"}'
),
(
    (SELECT id FROM users WHERE email = 'developer@multicloud.dev'),
    'deployment',
    'Deployment Successful',
    'Your latest deployment to staging environment completed successfully.',
    '{"environment": "staging", "commit_hash": "abc123def", "deployment_time": "2024-01-15T10:30:00Z"}'
),
(
    (SELECT id FROM users WHERE email = 'tester@multicloud.dev'),
    'alert',
    'Test Environment Issue',
    'The test environment is experiencing high response times.',
    '{"environment": "test", "metric": "response_time", "current_value": "2.5s", "threshold": "1s"}'
);

-- Create sample API keys for testing
INSERT INTO api_keys (
    user_id, name, key_hash, permissions
) VALUES
(
    (SELECT id FROM users WHERE email = 'admin@multicloud.dev'),
    'Admin API Key',
    '$2a$12$API_KEY_HASH_PLACEHOLDER_FOR_ADMIN',
    '["read", "write", "admin"]'
),
(
    (SELECT id FROM users WHERE email = 'developer@multicloud.dev'),
    'Development API Key',
    '$2a$12$API_KEY_HASH_PLACEHOLDER_FOR_DEV',
    '["read", "write"]'
),
(
    (SELECT id FROM users WHERE email = 'demo@multicloud.dev'),
    'Demo Read-Only Key',
    '$2a$12$API_KEY_HASH_PLACEHOLDER_FOR_DEMO',
    '["read"]'
);

-- Insert audit log samples to show the audit system is working
INSERT INTO audit.audit_log (
    table_name, operation, new_values, user_name
) VALUES
(
    'users',
    'INSERT',
    '{"email": "admin@multicloud.dev", "username": "admin", "status": "active"}',
    'postgres'
),
(
    'feature_flags',
    'INSERT',
    '{"name": "new_dashboard", "is_enabled": true, "rollout_percentage": 100}',
    'postgres'
),
(
    'api_keys',
    'INSERT',
    '{"name": "Admin API Key", "permissions": ["read", "write", "admin"]}',
    'postgres'
);

-- Update statistics for better query planning
ANALYZE users;
ANALYZE user_sessions;
ANALYZE api_keys;
ANALYZE application_logs;
ANALYZE health_checks;
ANALYZE performance_metrics;
ANALYZE feature_flags;
ANALYZE notifications;
ANALYZE background_jobs;
ANALYZE audit.audit_log;
