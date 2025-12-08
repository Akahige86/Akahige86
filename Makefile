# Makefile for Azure IoT MLOps Platform
# Provides convenient commands for common operations

.PHONY: help setup deploy destroy test clean docs

# Default environment (can override with ENV=prod)
ENV ?= dev

# Colors for output
BLUE := \033[0;34m
GREEN := \033[0;32m
YELLOW := \033[1;33m
NC := \033[0m # No Color

help: ## Show this help message
	@echo "$(BLUE)Azure IoT MLOps Platform - Available Commands$(NC)"
	@echo ""
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  $(GREEN)%-20s$(NC) %s\n", $$1, $$2}'
	@echo ""
	@echo "$(BLUE)Examples:$(NC)"
	@echo "  make setup              # Initial setup (interactive)"
	@echo "  make deploy ENV=dev     # Deploy to dev environment"
	@echo "  make destroy ENV=prod   # Destroy prod infrastructure"
	@echo "  make simulator          # Run device simulator"
	@echo ""

setup: ## Run initial setup script
	@echo "$(BLUE)Running setup script...$(NC)"
	@./scripts/setup.sh

deploy: ## Deploy infrastructure with Terraform
	@echo "$(BLUE)Deploying infrastructure to $(ENV) environment...$(NC)"
	@cd terraform/environments/$(ENV) && \
		terraform init && \
		terraform plan -out=tfplan && \
		terraform apply tfplan
	@echo "$(GREEN)Deployment complete!$(NC)"

plan: ## Show Terraform plan
	@echo "$(BLUE)Running Terraform plan for $(ENV) environment...$(NC)"
	@cd terraform/environments/$(ENV) && \
		terraform init && \
		terraform plan

destroy: ## Destroy infrastructure
	@echo "$(YELLOW)WARNING: This will destroy all resources in $(ENV) environment$(NC)"
	@read -p "Are you sure? (yes/no): " confirm; \
	if [ "$$confirm" = "yes" ]; then \
		cd terraform/environments/$(ENV) && terraform destroy; \
	else \
		echo "Destroy cancelled"; \
	fi

validate: ## Validate Terraform configuration
	@echo "$(BLUE)Validating Terraform configuration...$(NC)"
	@terraform fmt -check -recursive terraform/
	@cd terraform/environments/$(ENV) && \
		terraform init -backend=false && \
		terraform validate

format: ## Format Terraform files
	@echo "$(BLUE)Formatting Terraform files...$(NC)"
	@terraform fmt -recursive terraform/

# Device Simulator
simulator-setup: ## Setup device simulator
	@echo "$(BLUE)Setting up device simulator...$(NC)"
	@cd src/device-simulator && \
		python3 -m venv venv && \
		. venv/bin/activate && \
		pip install -r requirements.txt
	@echo "$(GREEN)Device simulator setup complete!$(NC)"

simulator: ## Run device simulator
	@echo "$(BLUE)Starting device simulator...$(NC)"
	@if [ -z "$$IOT_HUB_CONNECTION_STRING" ]; then \
		echo "$(YELLOW)ERROR: IOT_HUB_CONNECTION_STRING not set$(NC)"; \
		echo "Run: export IOT_HUB_CONNECTION_STRING='<your-connection-string>'"; \
		exit 1; \
	fi
	@cd src/device-simulator && \
		. venv/bin/activate && \
		python simulator.py \
			--connection-string "$$IOT_HUB_CONNECTION_STRING" \
			--devices 10

# ML Training
ml-setup: ## Setup ML training environment
	@echo "$(BLUE)Setting up ML training environment...$(NC)"
	@cd src/ml-training && \
		python3 -m venv venv && \
		. venv/bin/activate && \
		pip install -r requirements.txt
	@echo "$(GREEN)ML training setup complete!$(NC)"

ml-train: ## Train ML model
	@echo "$(BLUE)Training ML model...$(NC)"
	@cd src/ml-training && \
		. venv/bin/activate && \
		python training/train.py \
			--data_path data/sample_data.csv \
			--model_output outputs/

# Kubernetes
k8s-deploy: ## Deploy applications to Kubernetes
	@echo "$(BLUE)Deploying to Kubernetes...$(NC)"
	@kubectl apply -f k8s/base/
	@kubectl get pods -n manufacturing-platform

k8s-delete: ## Delete Kubernetes applications
	@echo "$(BLUE)Deleting Kubernetes applications...$(NC)"
	@kubectl delete -f k8s/base/

k8s-logs: ## Show pod logs
	@echo "$(BLUE)Showing pod logs...$(NC)"
	@kubectl logs -f -l app=api-service -n manufacturing-platform

# Monitoring
monitor-iot: ## Monitor IoT Hub events
	@echo "$(BLUE)Monitoring IoT Hub events (Ctrl+C to stop)...$(NC)"
	@az iot hub monitor-events --hub-name $$(cd terraform/environments/$(ENV) && terraform output -raw iot_hub_name)

logs: ## Show Azure logs
	@echo "$(BLUE)Querying Azure logs...$(NC)"
	@az monitor log-analytics query \
		--workspace $$(cd terraform/environments/$(ENV) && terraform output -raw log_analytics_workspace_id) \
		--analytics-query "AzureDiagnostics | where TimeGenerated > ago(1h) | take 100"

# Testing
test-unit: ## Run unit tests
	@echo "$(BLUE)Running unit tests...$(NC)"
	@pytest tests/unit/ -v

test-integration: ## Run integration tests
	@echo "$(BLUE)Running integration tests...$(NC)"
	@pytest tests/integration/ -v

test-e2e: ## Run end-to-end tests
	@echo "$(BLUE)Running end-to-end tests...$(NC)"
	@./scripts/test-e2e.sh

test-all: test-unit test-integration test-e2e ## Run all tests

# Documentation
docs: ## Build documentation
	@echo "$(BLUE)Building documentation...$(NC)"
	@cd docs && mkdocs build
	@echo "$(GREEN)Documentation built! Open docs/site/index.html$(NC)"

docs-serve: ## Serve documentation locally
	@echo "$(BLUE)Serving documentation at http://localhost:8000$(NC)"
	@cd docs && mkdocs serve

# Cost Management
cost-estimate: ## Estimate infrastructure costs
	@echo "$(BLUE)Estimating infrastructure costs...$(NC)"
	@cd terraform/environments/$(ENV) && \
		infracost breakdown --path=.

# Security
security-scan: ## Run security scans
	@echo "$(BLUE)Running security scans...$(NC)"
	@echo "$(YELLOW)Checkov (Terraform security)...$(NC)"
	@checkov -d terraform/ || true
	@echo "$(YELLOW)tfsec (Terraform security)...$(NC)"
	@tfsec terraform/ || true

# Clean up
clean: ## Clean temporary files
	@echo "$(BLUE)Cleaning temporary files...$(NC)"
	@find . -type f -name "*.pyc" -delete
	@find . -type d -name "__pycache__" -delete
	@find . -type d -name ".pytest_cache" -delete
	@find . -type d -name "venv" -exec rm -rf {} + 2>/dev/null || true
	@find terraform/ -type f -name "tfplan" -delete
	@find terraform/ -type d -name ".terraform" -exec rm -rf {} + 2>/dev/null || true
	@echo "$(GREEN)Clean complete!$(NC)"

# Info
info: ## Show deployment information
	@echo "$(BLUE)Deployment Information$(NC)"
	@echo ""
	@echo "Environment: $(ENV)"
	@cd terraform/environments/$(ENV) && terraform output

# Quick start (all-in-one)
quickstart: setup simulator-setup ml-setup ## Quick start - setup everything
	@echo "$(GREEN)Quick start complete!$(NC)"
	@echo ""
	@echo "$(BLUE)Next steps:$(NC)"
	@echo "  1. Deploy infrastructure:  make deploy ENV=dev"
	@echo "  2. Run device simulator:   make simulator"
	@echo "  3. Monitor IoT Hub:        make monitor-iot ENV=dev"
	@echo ""

# Default target
.DEFAULT_GOAL := help
