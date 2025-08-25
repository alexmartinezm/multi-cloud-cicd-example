#!/bin/bash

# Multi-Cloud CI/CD - Azure Infrastructure Deployment Script
# This script deploys the Azure infrastructure using Terraform

set -euo pipefail

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
ENVIRONMENT="staging"
LOCATION="East US 2"
DESTROY=false
PLAN_ONLY=false
AUTO_APPROVE=false
TF_VAR_FILE=""

# Function to print colored output
print_message() {
    local color=$1
    local message=$2
    echo -e "${color}${message}${NC}"
}

# Function to check prerequisites
check_prerequisites() {
    print_message $BLUE "Checking prerequisites..."
    
    # Check if Azure CLI is installed
    if ! command -v az &> /dev/null; then
        print_message $RED "Azure CLI is not installed. Please install it first."
        exit 1
    fi
    
    # Check if Terraform is installed
    if ! command -v terraform &> /dev/null; then
        print_message $RED "Terraform is not installed. Please install it first."
        exit 1
    fi
    
    # Check if logged into Azure
    if ! az account show &> /dev/null; then
        print_message $RED "Not logged into Azure. Please run 'az login' first."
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
    -l, --location LOCATION     Azure region to deploy to. Default: East US 2
    -f, --var-file FILE         Terraform variables file to use
    -d, --destroy               Destroy infrastructure instead of creating
    -p, --plan-only             Only run terraform plan, don't apply
    -y, --auto-approve          Auto approve terraform apply
    -h, --help                  Show this help message

Examples:
    $0 --environment prod --location "West US 2"
    $0 --destroy --environment staging
    $0 --plan-only --var-file terraform.tfvars.prod
    $0 --auto-approve --environment dev

EOF
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -e|--environment)
            ENVIRONMENT="$2"
            shift 2
            ;;
        -l|--location)
            LOCATION="$2"
            shift 2
            ;;
        -f|--var-file)
            TF_VAR_FILE="$2"
            shift 2
            ;;
        -d|--destroy)
            DESTROY=true
            shift
            ;;
        -p|--plan-only)
            PLAN_ONLY=true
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
    print_message $BLUE "Starting Azure infrastructure deployment..."
    print_message $YELLOW "Environment: $ENVIRONMENT"
    print_message $YELLOW "Location: $LOCATION"
    
    # Check prerequisites
    check_prerequisites
    
    # Get current Azure subscription info
    SUBSCRIPTION_ID=$(az account show --query id -o tsv)
    SUBSCRIPTION_NAME=$(az account show --query name -o tsv)
    print_message $YELLOW "Using Azure subscription: $SUBSCRIPTION_NAME ($SUBSCRIPTION_ID)"
    
    # Navigate to infrastructure directory
    SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" &> /dev/null && pwd)"
    cd "$SCRIPT_DIR/.."
    
    # Initialize Terraform
    print_message $BLUE "Initializing Terraform..."
    terraform init
    
    # Validate Terraform configuration
    print_message $BLUE "Validating Terraform configuration..."
    terraform validate
    
    # Prepare Terraform variables
    TF_VARS=(
        "-var=environment=$ENVIRONMENT"
        "-var=location=$LOCATION"
    )
    
    # Add var file if specified
    if [[ -n "$TF_VAR_FILE" ]]; then
        if [[ -f "$TF_VAR_FILE" ]]; then
            TF_VARS+=("-var-file=$TF_VAR_FILE")
            print_message $YELLOW "Using variables file: $TF_VAR_FILE"
        else
            print_message $RED "Variables file not found: $TF_VAR_FILE"
            exit 1
        fi
    fi
    
    # Run Terraform plan
    print_message $BLUE "Running Terraform plan..."
    if $DESTROY; then
        terraform plan -destroy "${TF_VARS[@]}" -out=tfplan
    else
        terraform plan "${TF_VARS[@]}" -out=tfplan
    fi
    
    # If plan-only, exit here
    if $PLAN_ONLY; then
        print_message $GREEN "Plan completed successfully!"
        exit 0
    fi
    
    # Confirm before applying
    if ! $AUTO_APPROVE; then
        echo
        if $DESTROY; then
            print_message $YELLOW "This will DESTROY the infrastructure in environment: $ENVIRONMENT"
        else
            print_message $YELLOW "This will deploy/update the infrastructure in environment: $ENVIRONMENT"
        fi
        read -p "Are you sure you want to continue? (y/N): " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            print_message $YELLOW "Deployment cancelled."
            exit 0
        fi
    fi
    
    # Apply Terraform configuration
    print_message $BLUE "Applying Terraform configuration..."
    if terraform apply tfplan; then
        if $DESTROY; then
            print_message $GREEN "Infrastructure destroyed successfully!"
        else
            print_message $GREEN "Infrastructure deployed successfully!"
            
            # Show deployment summary
            print_message $BLUE "Deployment Summary:"
            terraform output deployment_summary
            
            # Show useful commands
            print_message $BLUE "Useful Commands:"
            terraform output deployment_commands
        fi
    else
        print_message $RED "Terraform apply failed!"
        exit 1
    fi
    
    # Cleanup
    rm -f tfplan
}

# Trap to cleanup on exit
trap 'rm -f tfplan' EXIT

# Run main function
main "$@"
