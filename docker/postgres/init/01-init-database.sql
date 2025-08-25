-- Multi-Cloud CI/CD Example - Database Initialization Script
-- This script sets up the initial database structure for development

-- Create the application database if it doesn't exist
SELECT 'CREATE DATABASE app_development'
WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'app_development');

-- Create application users with appropriate permissions
DO $$
BEGIN
    -- Create main application user
    IF NOT EXISTS (SELECT FROM pg_user WHERE usename = 'app_user') THEN
        CREATE USER app_user WITH ENCRYPTED PASSWORD 'app_password_dev';
    END IF;
    
    -- Create readonly user for monitoring and reporting
    IF NOT EXISTS (SELECT FROM pg_user WHERE usename = 'readonly_user') THEN
        CREATE USER readonly_user WITH ENCRYPTED PASSWORD 'readonly_password_dev';
    END IF;
    
    -- Create backup user
    IF NOT EXISTS (SELECT FROM pg_user WHERE usename = 'backup_user') THEN
        CREATE USER backup_user WITH ENCRYPTED PASSWORD 'backup_password_dev';
    END IF;
END
$$;

-- Grant database-level permissions
GRANT ALL PRIVILEGES ON DATABASE app_development TO app_user;
GRANT CONNECT ON DATABASE app_development TO readonly_user;
GRANT CONNECT ON DATABASE app_development TO backup_user;

-- Connect to the application database to set up schema
\c app_development;

-- Create extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_stat_statements";
CREATE EXTENSION IF NOT EXISTS "pg_trgm";
CREATE EXTENSION IF NOT EXISTS "btree_gin";

-- Create application schema
CREATE SCHEMA IF NOT EXISTS app AUTHORIZATION app_user;
CREATE SCHEMA IF NOT EXISTS monitoring AUTHORIZATION app_user;
CREATE SCHEMA IF NOT EXISTS audit AUTHORIZATION app_user;

-- Set default search path
ALTER DATABASE app_development SET search_path TO app, public;

-- Grant schema permissions
GRANT USAGE ON SCHEMA app TO readonly_user;
GRANT USAGE ON SCHEMA monitoring TO readonly_user;
GRANT USAGE ON SCHEMA audit TO readonly_user;

GRANT USAGE ON SCHEMA app TO backup_user;
GRANT USAGE ON SCHEMA monitoring TO backup_user;
GRANT USAGE ON SCHEMA audit TO backup_user;

-- Create sequences
CREATE SEQUENCE IF NOT EXISTS app.user_id_seq;
CREATE SEQUENCE IF NOT EXISTS app.log_id_seq;
CREATE SEQUENCE IF NOT EXISTS monitoring.metric_id_seq;

-- Grant sequence permissions
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA app TO readonly_user;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA monitoring TO readonly_user;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA audit TO readonly_user;

-- Create custom types
CREATE TYPE app.user_status AS ENUM ('active', 'inactive', 'suspended', 'pending');
CREATE TYPE app.log_level AS ENUM ('trace', 'debug', 'info', 'warn', 'error', 'fatal');
CREATE TYPE monitoring.metric_type AS ENUM ('counter', 'gauge', 'histogram', 'summary');

-- Create audit trigger function
CREATE OR REPLACE FUNCTION audit.audit_trigger()
RETURNS TRIGGER AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO audit.audit_log (
            table_name, operation, new_values, user_name, timestamp
        ) VALUES (
            TG_TABLE_NAME, TG_OP, row_to_json(NEW), current_user, NOW()
        );
        RETURN NEW;
    ELSIF TG_OP = 'UPDATE' THEN
        INSERT INTO audit.audit_log (
            table_name, operation, old_values, new_values, user_name, timestamp
        ) VALUES (
            TG_TABLE_NAME, TG_OP, row_to_json(OLD), row_to_json(NEW), current_user, NOW()
        );
        RETURN NEW;
    ELSIF TG_OP = 'DELETE' THEN
        INSERT INTO audit.audit_log (
            table_name, operation, old_values, user_name, timestamp
        ) VALUES (
            TG_TABLE_NAME, TG_OP, row_to_json(OLD), current_user, NOW()
        );
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Create updated_at trigger function
CREATE OR REPLACE FUNCTION app.update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;
