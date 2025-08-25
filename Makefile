# ============================================================================
# Multi-Cloud CI/CD Pipeline Makefile
# ============================================================================

.PHONY: help setup build test deploy clean lint format check-deps docker-up docker-down

# Default target
.DEFAULT_GOAL := help

# Variables
PROJECT_NAME := multicloud-cicd
ENVIRONMENT ?= dev
AWS_REGION ?= us-east-1
AZURE_LOCATION ?= "East US 2"

# Colors for output
RED    := \033[31m
GREEN  := \033[32m
YELLOW := \033[33m
BLUE   := \033[34m
RESET  := \033[0m

# ============================================================================
# HELP
# ============================================================================

help: ## Show this help message
	@echo "$(BLUE)Multi-Cloud CI/CD Pipeline$(RESET)"
	@echo "$(GREEN)Available commands:$(RESET)"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z_-]+:.*?## / {printf "  $(YELLOW)%-20s$(RESET) %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# ============================================================================
# SETUP AND DEPENDENCIES
# ============================================================================

check-deps: ## Check if required tools are installed
	@echo "$(BLUE)Checking dependencies...$(RESET)"
	@command -v docker >/dev/null 2>&1 || { echo "$(RED)Docker is required but not installed$(RESET)"; exit 1; }
	@command -v docker-compose >/dev/null 2>&1 || { echo "$(RED)Docker Compose is required but not installed$(RESET)"; exit 1; }
	@command -v terraform >/dev/null 2>&1 || { echo "$(RED)Terraform is required but not installed$(RESET)"; exit 1; }
	@command -v aws >/dev/null 2>&1 || { echo "$(RED)AWS CLI is required but not installed$(RESET)"; exit 1; }
	@command -v az >/dev/null 2>&1 || { echo "$(RED)Azure CLI is required but not installed$(RESET)"; exit 1; }
	@command -v kubectl >/dev/null 2>&1 || { echo "$(RED)kubectl is required but not installed$(RESET)"; exit 1; }
	@command -v node >/dev/null 2>&1 || { echo "$(RED)Node.js is required but not installed$(RESET)"; exit 1; }
	@echo "$(GREEN)All dependencies are installed!$(RESET)"

setup: check-deps ## Set up the development environment
	@echo "$(BLUE)Setting up development environment...$(RESET)"
	@cp infrastructure/terraform.tfvars.example infrastructure/terraform.tfvars
	@cd infrastructure && npm install
	@echo "$(GREEN)Setup complete!$(RESET)"
	@echo "$(YELLOW)Don't forget to:$(RESET)"
	@echo "  1. Update infrastructure/terraform.tfvars with your values"
	@echo "  2. Configure AWS CLI: aws configure"
	@echo "  3. Login to Azure: az login"

# ============================================================================
# LOCAL DEVELOPMENT
# ============================================================================

docker-up: ## Start local development environment
	@echo "$(BLUE)Starting local development environment...$(RESET)"
	@docker-compose up -d
	@echo "$(GREEN)Services started!$(RESET)"
	@echo "$(YELLOW)Access points:$(RESET)"
	@echo "  Frontend:   http://localhost:3000"
	@echo "  Backend:    http://localhost:5001"
	@echo "  Grafana:    http://localhost:3001 (admin/admin123)"
	@echo "  Prometheus: http://localhost:9090"
	@echo "  Database:   localhost:5433 (postgres/postgres123)"

docker-down: ## Stop local development environment
	@echo "$(BLUE)Stopping local development environment...$(RESET)"
	@docker-compose down
	@echo "$(GREEN)Services stopped!$(RESET)"

docker-logs: ## Show logs from all services
	@docker-compose logs -f

docker-clean: ## Clean up Docker resources
	@echo "$(BLUE)Cleaning up Docker resources...$(RESET)"
	@docker-compose down -v --remove-orphans
	@docker system prune -f
	@echo "$(GREEN)Cleanup complete!$(RESET)"

# ============================================================================
# BUILD AND TEST
# ============================================================================

build: ## Build all components
	@echo "$(BLUE)Building all components...$(RESET)"
	@docker-compose build
	@echo "$(GREEN)Build complete!$(RESET)"

test: ## Run all tests
	@echo "$(BLUE)Running tests...$(RESET)"
	@docker-compose run --rm backend dotnet test
	@docker-compose run --rm frontend npm test
	@echo "$(GREEN)Tests complete!$(RESET)"

test-performance: ## Run performance tests
	@echo "$(BLUE)Running performance tests...$(RESET)"
	@docker-compose --profile testing run --rm k6
	@echo "$(GREEN)Performance tests complete!$(RESET)"

lint: ## Run linting
	@echo "$(BLUE)Running linting...$(RESET)"
	@cd infrastructure && npm run lint
	@docker-compose run --rm frontend npm run lint
	@echo "$(GREEN)Linting complete!$(RESET)"

format: ## Format code
	@echo "$(BLUE)Formatting code...$(RESET)"
	@cd infrastructure && npm run format
	@docker-compose run --rm frontend npm run format
	@echo "$(GREEN)Formatting complete!$(RESET)"

# ============================================================================
# INFRASTRUCTURE DEPLOYMENT
# ============================================================================

tf-init: ## Initialize Terraform
	@echo "$(BLUE)Initializing Terraform...$(RESET)"
	@cd infrastructure && terraform init
	@echo "$(GREEN)Terraform initialized!$(RESET)"

tf-plan: ## Plan Terraform changes
	@echo "$(BLUE)Planning Terraform changes...$(RESET)"
	@cd infrastructure && terraform plan -var="environment=$(ENVIRONMENT)"
	@echo "$(GREEN)Plan complete!$(RESET)"

tf-apply: ## Apply Terraform changes
	@echo "$(BLUE)Applying Terraform changes...$(RESET)"
	@cd infrastructure && terraform apply -var="environment=$(ENVIRONMENT)" -auto-approve
	@echo "$(GREEN)Infrastructure deployed!$(RESET)"

tf-destroy: ## Destroy Terraform infrastructure
	@echo "$(RED)Destroying Terraform infrastructure...$(RESET)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		cd infrastructure && terraform destroy -var="environment=$(ENVIRONMENT)" -auto-approve; \
		echo "$(GREEN)Infrastructure destroyed!$(RESET)"; \
	else \
		echo "$(YELLOW)Cancelled.$(RESET)"; \
	fi

cdk-install: ## Install CDK dependencies
	@echo "$(BLUE)Installing CDK dependencies...$(RESET)"
	@cd infrastructure && npm install
	@echo "$(GREEN)CDK dependencies installed!$(RESET)"

cdk-bootstrap: ## Bootstrap CDK
	@echo "$(BLUE)Bootstrapping CDK...$(RESET)"
	@cd infrastructure && npx cdk bootstrap
	@echo "$(GREEN)CDK bootstrapped!$(RESET)"

cdk-synth: ## Synthesize CDK stack
	@echo "$(BLUE)Synthesizing CDK stack...$(RESET)"
	@cd infrastructure && npx cdk synth
	@echo "$(GREEN)CDK synthesis complete!$(RESET)"

cdk-deploy: ## Deploy CDK stack
	@echo "$(BLUE)Deploying CDK stack...$(RESET)"
	@cd infrastructure && npx cdk deploy --all --require-approval never
	@echo "$(GREEN)CDK stack deployed!$(RESET)"

cdk-destroy: ## Destroy CDK stack
	@echo "$(RED)Destroying CDK stack...$(RESET)"
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		cd infrastructure && npx cdk destroy --all --force; \
		echo "$(GREEN)CDK stack destroyed!$(RESET)"; \
	else \
		echo "$(YELLOW)Cancelled.$(RESET)"; \
	fi

# ============================================================================
# KUBERNETES OPERATIONS
# ============================================================================

k8s-azure-creds: ## Get Azure AKS credentials
	@echo "$(BLUE)Getting Azure AKS credentials...$(RESET)"
	@az aks get-credentials --resource-group rg-$(PROJECT_NAME)-$(ENVIRONMENT) --name aks-$(PROJECT_NAME)-$(ENVIRONMENT)
	@echo "$(GREEN)Azure credentials configured!$(RESET)"

k8s-aws-creds: ## Get AWS EKS credentials
	@echo "$(BLUE)Getting AWS EKS credentials...$(RESET)"
	@aws eks update-kubeconfig --region $(AWS_REGION) --name $(PROJECT_NAME)-$(ENVIRONMENT)-cluster
	@echo "$(GREEN)AWS credentials configured!$(RESET)"

k8s-status: ## Check Kubernetes cluster status
	@echo "$(BLUE)Checking Kubernetes cluster status...$(RESET)"
	@kubectl cluster-info
	@kubectl get nodes
	@kubectl get pods --all-namespaces

k8s-deploy: ## Deploy to Kubernetes
	@echo "$(BLUE)Deploying to Kubernetes...$(RESET)"
	@kubectl apply -f k8s/
	@echo "$(GREEN)Deployment complete!$(RESET)"

# ============================================================================
# MONITORING AND OBSERVABILITY
# ============================================================================

monitoring-up: ## Start monitoring stack
	@echo "$(BLUE)Starting monitoring stack...$(RESET)"
	@docker-compose up -d prometheus grafana
	@echo "$(GREEN)Monitoring stack started!$(RESET)"

logs-backend: ## Show backend logs
	@docker-compose logs -f backend

logs-frontend: ## Show frontend logs
	@docker-compose logs -f frontend

logs-db: ## Show database logs
	@docker-compose logs -f postgres

logs-monitoring: ## Show monitoring logs
	@docker-compose logs -f prometheus grafana

# ============================================================================
# UTILITIES
# ============================================================================

clean: docker-clean ## Clean up all resources
	@echo "$(BLUE)Cleaning up all resources...$(RESET)"
	@rm -rf infrastructure/node_modules
	@rm -rf infrastructure/cdk.out
	@echo "$(GREEN)Cleanup complete!$(RESET)"

status: ## Show status of all services
	@echo "$(BLUE)Service Status:$(RESET)"
	@docker-compose ps

env: ## Show environment information
	@echo "$(BLUE)Environment Information:$(RESET)"
	@echo "Project: $(PROJECT_NAME)"
	@echo "Environment: $(ENVIRONMENT)"
	@echo "AWS Region: $(AWS_REGION)"
	@echo "Azure Location: $(AZURE_LOCATION)"

# ============================================================================
# SECURITY
# ============================================================================

security-scan: ## Run security scans
	@echo "$(BLUE)Running security scans...$(RESET)"
	@docker run --rm -v "$(PWD):/src" aquasec/trivy fs /src
	@echo "$(GREEN)Security scan complete!$(RESET)"

# ============================================================================
# CI/CD HELPERS
# ============================================================================

ci-setup: ## Setup for CI environment
	@echo "$(BLUE)Setting up CI environment...$(RESET)"
	@npm install -g @aws-cdk/cli
	@terraform --version
	@echo "$(GREEN)CI setup complete!$(RESET)"

validate: lint test security-scan ## Run all validation checks
	@echo "$(GREEN)All validation checks passed!$(RESET)"
