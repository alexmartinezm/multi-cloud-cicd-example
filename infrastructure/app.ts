#!/usr/bin/env node
import 'source-map-support/register';
import * as cdk from 'aws-cdk-lib';
import { MultiCloudCicdStack } from './aws-cdk-stack';

const app = new cdk.App();

// Get environment from context or default to staging
const environment = app.node.tryGetContext('environment') || 'staging';
const projectName = app.node.tryGetContext('projectName') || 'multicloud-cicd';

// Environment configurations
const envConfigs = {
  dev: {
    account: process.env.CDK_DEFAULT_ACCOUNT,
    region: process.env.CDK_DEFAULT_REGION || 'us-west-2',
  },
  staging: {
    account: process.env.CDK_DEFAULT_ACCOUNT,
    region: process.env.CDK_DEFAULT_REGION || 'us-west-2',
  },
  prod: {
    account: process.env.CDK_DEFAULT_ACCOUNT,
    region: process.env.CDK_DEFAULT_REGION || 'us-west-2',
  },
};

if (!['dev', 'staging', 'prod'].includes(environment)) {
  throw new Error(`Invalid environment: ${environment}. Must be one of: dev, staging, prod`);
}

const envConfig = envConfigs[environment as keyof typeof envConfigs];

// Create the stack
new MultiCloudCicdStack(app, `MultiCloudCicdStack-${environment}`, {
  environment: environment as 'dev' | 'staging' | 'prod',
  projectName,
  env: {
    account: envConfig.account,
    region: envConfig.region,
  },
  description: `Multi-Cloud CI/CD Infrastructure for ${environment} environment`,
  tags: {
    Project: projectName,
    Environment: environment,
    ManagedBy: 'AWS-CDK',
    CostCenter: 'Engineering',
    Owner: 'DevOps-Team',
  },
});

app.synth();
