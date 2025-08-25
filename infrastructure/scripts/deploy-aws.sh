#!/bin/bash

# Multi-Cloud CI/CD - AWS Infrastructure Deployment Script
# This script deploys the AWS infrastructure using AWS CDK

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
ENVIRONMENT="staging"
REGION="us-west-2"
PROJECT_NAME="multicloud-cicd"
DESTROY=false
DIFF_ONLY=false
AUTO_APPROVE=false

# Function to print colored output
print_message() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Function to check prerequisites
check_prerequisites() {
    print_message $BLUE "Checking prerequisites..."
    
    # Check if AWS CLI is installed
    if ! command -v aws &> /dev/null; then
        print_message $RED "AWS CLI is not installed. Please install it first."
        exit 1
    fi
    
    # Check if Node.js is installed
    if ! command -v node &> /dev/null; then
        print_message $RED "Node.js is not installed. Please install it first."
        exit 1
    fi
    
    # Check if npm is installed
    if ! command -v npm &> /dev/null; then
        print_message $RED "npm is not installed. Please install it first."
        exit 1
    fi
    
    # Check if CDK is installed
    if ! command -v cdk &> /dev/null; then
        print_message $RED "AWS CDK is not installed. Please install it with: npm install -g aws-cdk"
        exit 1
    fi
    
    # Check AWS credentials
    if ! aws sts get-caller-identity &> /dev/null; then
        print_message $RED "AWS credentials not configured. Please run 'aws configure' or set up credentials."
        exit 1
    fi
    
    print_message $GREEN "Prerequisites check passed!"
}

# Function to display usage
usage() {
    cat << EOF
Usage: $0 [OPTIONS]

Options:
    -e, --environment ENV       Environment to deploy (dev, staging, prod). Default: staging
    -r, --region REGION         AWS region to deploy to. Default: us-west-2
    -p, --project-name NAME     Project name for resources. Default: multicloud-cicd
    -d, --destroy               Destroy infrastructure instead of creating
    --diff                      Only show diff, don't deploy
    -y, --auto-approve          Auto approve deployment
    -h, --help                  Show this help message

Examples:
    $0 --environment prod --region us-east-1
    $0 --destroy --environment staging
    $0 --diff --environment dev
    $0 --auto-approve --environment prod

EOF
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -r|--region)
            REGION="$2"
            shift 2
            ;;
        -p|--project-name)
            PROJECT_NAME="$2"
            shift 2
            ;;
        -d|--destroy)
            DESTROY=true
            shift
            ;;
        --diff)
            DIFF_ONLY=true
            shift
            ;;
        -y|--auto-approve)
            AUTO_APPROVE=true
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            print_message $RED "Unknown option: $1"
            usage
            exit 1
            ;;
    esac
done

# Validate environment
if [[ ! "$ENVIRONMENT" =~ ^(dev|staging|prod)$ ]]; then
    print_message $RED "Invalid environment: $ENVIRONMENT. Must be one of: dev, staging, prod"
    exit 1
fi

# Main deployment function
main() {
    print_message $BLUE "Starting AWS infrastructure deployment..."
    print_message $YELLOW "Environment: $ENVIRONMENT"
    print_message $YELLOW "Region: $REGION"
    print_message $YELLOW "Project: $PROJECT_NAME"
    
    # Check prerequisites
    check_prerequisites
    
    # Get current AWS account info
    ACCOUNT_ID=$(aws sts get-caller-identity --query Account --output text)
    USER_ARN=$(aws sts get-caller-identity --query Arn --output text)
    print_message $YELLOW "Using AWS account: $ACCOUNT_ID"
    print_message $YELLOW "User/Role: $USER_ARN"
    
    # Navigate to infrastructure directory
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"
    cd "$SCRIPT_DIR/.."
    
    # Install dependencies
    print_message $BLUE "Installing dependencies..."
    npm install
    
    # Build TypeScript
    print_message $BLUE "Building TypeScript..."
    npm run build
    
    # Set environment variables
    export CDK_DEFAULT_ACCOUNT=$ACCOUNT_ID
    export CDK_DEFAULT_REGION=$REGION
    
    # Stack name
    STACK_NAME="MultiCloudCicdStack-$ENVIRONMENT"
    
    # Check if CDK is bootstrapped
    print_message $BLUE "Checking CDK bootstrap status..."
    if ! cdk bootstrap aws://$ACCOUNT_ID/$REGION; then
        print_message $RED "CDK bootstrap failed!"
        exit 1
    fi
    
    # Synthesize CloudFormation template
    print_message $BLUE "Synthesizing CloudFormation template..."
    cdk synth $STACK_NAME \
        --context environment=$ENVIRONMENT \
        --context projectName=$PROJECT_NAME
    
    # Run diff if requested
    if $DIFF_ONLY; then
        print_message $BLUE "Showing infrastructure diff..."
        cdk diff $STACK_NAME \
            --context environment=$ENVIRONMENT \
            --context projectName=$PROJECT_NAME
        exit 0
    fi
    
    # Deploy or destroy
    if $DESTROY; then
        # Confirm destruction
        if ! $AUTO_APPROVE; then
            echo
            print_message $YELLOW "This will DESTROY the infrastructure in environment: $ENVIRONMENT"
            print_message $YELLOW "Stack: $STACK_NAME"
            read -p "Are you sure you want to continue? (y/N): " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                print_message $YELLOW "Destruction cancelled."
                exit 0
            fi
        fi
        
        print_message $BLUE "Destroying AWS infrastructure..."
        if cdk destroy $STACK_NAME \
            --context environment=$ENVIRONMENT \
            --context projectName=$PROJECT_NAME \
            --force; then
            print_message $GREEN "Infrastructure destroyed successfully!"
        else
            print_message $RED "Infrastructure destruction failed!"
            exit 1
        fi
    else
        # Show diff before deployment
        print_message $BLUE "Showing infrastructure diff..."
        cdk diff $STACK_NAME \
            --context environment=$ENVIRONMENT \
            --context projectName=$PROJECT_NAME
        
        # Confirm deployment
        if ! $AUTO_APPROVE; then
            echo
            print_message $YELLOW "This will deploy/update the infrastructure in environment: $ENVIRONMENT"
            print_message $YELLOW "Stack: $STACK_NAME"
            read -p "Are you sure you want to continue? (y/N): " -n 1 -r
            echo
            if [[ ! $REPLY =~ ^[Yy]$ ]]; then
                print_message $YELLOW "Deployment cancelled."
                exit 0
            fi
        fi
        
        print_message $BLUE "Deploying AWS infrastructure..."
        if cdk deploy $STACK_NAME \
            --context environment=$ENVIRONMENT \
            --context projectName=$PROJECT_NAME \
            --require-approval never; then
            print_message $GREEN "Infrastructure deployed successfully!"
            
            # Show stack outputs
            print_message $BLUE "Stack Outputs:"
            aws cloudformation describe-stacks \
                --stack-name $STACK_NAME \
                --query 'Stacks[0].Outputs[*].[OutputKey,OutputValue]' \
                --output table
            
            # Show useful commands
            print_message $BLUE "Useful Commands:"
            echo "Get EKS kubeconfig:"
            echo "  aws eks update-kubeconfig --region $REGION --name $(aws cloudformation describe-stacks --stack-name $STACK_NAME --query 'Stacks[0].Outputs[?OutputKey==\`EksClusterName\`].OutputValue' --output text)"
            echo
            echo "Login to ECR:"
            echo "  aws ecr get-login-password --region $REGION | docker login --username AWS --password-stdin $(aws cloudformation describe-stacks --stack-name $STACK_NAME --query 'Stacks[0].Outputs[?OutputKey==\`ContainerRepositoryUri\`].OutputValue' --output text | cut -d'/' -f1)"
            
        else
            print_message $RED "Infrastructure deployment failed!"
            exit 1
        fi
    fi
}

# Run main function
main "$@"
