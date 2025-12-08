#!/bin/bash

# Azure IoT MLOps Platform - Setup Script
# This script sets up the entire Azure infrastructure and deploys the platform

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print colored output
log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Banner
echo "================================================"
echo "  Azure IoT MLOps Platform Setup"
echo "================================================"
echo ""

# Check prerequisites
log_info "Checking prerequisites..."

# Check Azure CLI
if ! command -v az &> /dev/null; then
    log_error "Azure CLI not found. Install: https://docs.microsoft.com/cli/azure/install-azure-cli"
    exit 1
fi
log_success "Azure CLI found: $(az version --query '\"azure-cli\"' -o tsv)"

# Check Terraform
if ! command -v terraform &> /dev/null; then
    log_error "Terraform not found. Install: https://www.terraform.io/downloads"
    exit 1
fi
log_success "Terraform found: $(terraform version -json | jq -r '.terraform_version')"

# Check kubectl
if ! command -v kubectl &> /dev/null; then
    log_warning "kubectl not found. Install: https://kubernetes.io/docs/tasks/tools/"
    log_info "Kubectl is needed for AKS deployment (can skip for now)"
else
    log_success "kubectl found: $(kubectl version --client -o json | jq -r '.clientVersion.gitVersion')"
fi

# Check Python
if ! command -v python3 &> /dev/null; then
    log_error "Python 3 not found. Install: https://www.python.org/downloads/"
    exit 1
fi
log_success "Python found: $(python3 --version)"

echo ""

# Get configuration from user
log_info "Configuration Setup"
echo ""

read -p "Enter environment (dev/staging/prod) [dev]: " ENVIRONMENT
ENVIRONMENT=${ENVIRONMENT:-dev}

read -p "Enter Azure region [eastus]: " LOCATION
LOCATION=${LOCATION:-eastus}

read -p "Enter project name [iot-platform]: " PROJECT_NAME
PROJECT_NAME=${PROJECT_NAME:-iot-platform}

read -p "Enter your email for alerts: " EMAIL
if [ -z "$EMAIL" ]; then
    log_warning "No email provided. Alerts will not be configured."
fi

echo ""
log_info "Configuration:"
echo "  Environment: $ENVIRONMENT"
echo "  Region: $LOCATION"
echo "  Project: $PROJECT_NAME"
echo "  Email: ${EMAIL:-<not provided>}"
echo ""

read -p "Continue with this configuration? (y/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log_info "Setup cancelled"
    exit 0
fi

# Azure Login
log_info "Checking Azure login status..."
if ! az account show &> /dev/null; then
    log_info "Logging in to Azure..."
    az login
else
    CURRENT_ACCOUNT=$(az account show --query name -o tsv)
    log_success "Already logged in as: $CURRENT_ACCOUNT"
fi

# Select subscription
log_info "Selecting subscription..."
SUBSCRIPTIONS=$(az account list --query "[].{name:name, id:id, isDefault:isDefault}" -o table)
echo "$SUBSCRIPTIONS"
echo ""

read -p "Enter subscription ID (or press Enter to use default): " SUBSCRIPTION_ID
if [ -n "$SUBSCRIPTION_ID" ]; then
    az account set --subscription "$SUBSCRIPTION_ID"
    log_success "Subscription set to: $(az account show --query name -o tsv)"
else
    log_info "Using default subscription: $(az account show --query name -o tsv)"
fi

SUBSCRIPTION_ID=$(az account show --query id -o tsv)

# Create resource group for Terraform state
log_info "Setting up Terraform backend..."

TF_STATE_RG="rg-terraform-state"
TF_STATE_STORAGE="tfstate$(head /dev/urandom | tr -dc a-z0-9 | head -c 8)"
TF_STATE_CONTAINER="tfstate"

# Check if resource group exists
if az group show --name "$TF_STATE_RG" &> /dev/null; then
    log_success "Terraform state resource group already exists"
else
    log_info "Creating resource group for Terraform state..."
    az group create --name "$TF_STATE_RG" --location "$LOCATION" --output none
    log_success "Resource group created: $TF_STATE_RG"
fi

# Check if storage account exists
if az storage account show --name "$TF_STATE_STORAGE" --resource-group "$TF_STATE_RG" &> /dev/null; then
    log_success "Terraform state storage account already exists"
else
    log_info "Creating storage account for Terraform state..."
    az storage account create \
        --name "$TF_STATE_STORAGE" \
        --resource-group "$TF_STATE_RG" \
        --location "$LOCATION" \
        --sku Standard_LRS \
        --encryption-services blob \
        --output none
    log_success "Storage account created: $TF_STATE_STORAGE"

    log_info "Creating container for Terraform state..."
    az storage container create \
        --name "$TF_STATE_CONTAINER" \
        --account-name "$TF_STATE_STORAGE" \
        --output none
    log_success "Container created: $TF_STATE_CONTAINER"
fi

# Create terraform.tfvars
log_info "Creating terraform.tfvars..."

TFVARS_FILE="terraform/environments/$ENVIRONMENT/terraform.tfvars"

cat > "$TFVARS_FILE" <<EOF
# Auto-generated by setup.sh on $(date)

# Project Configuration
project_name = "$PROJECT_NAME"
environment  = "$ENVIRONMENT"
location     = "$LOCATION"

# Azure Configuration
subscription_id = "$SUBSCRIPTION_ID"

# Contact Information
admin_email = "$EMAIL"

# Tags
tags = {
  Environment = "$ENVIRONMENT"
  Project     = "$PROJECT_NAME"
  ManagedBy   = "Terraform"
  Owner       = "$(az account show --query user.name -o tsv)"
  CreatedDate = "$(date +%Y-%m-%d)"
}

# IoT Hub Configuration
iot_hub_sku_name     = "S1"  # Use F1 for free tier (limited)
iot_hub_sku_capacity = 1

# AKS Configuration
aks_node_count     = 2
aks_node_vm_size   = "Standard_D2s_v3"  # 2 vCPU, 8GB RAM
aks_enable_autoscaler = false  # Enable for production

# Data Lake Configuration
data_lake_replication_type = "LRS"  # Use GRS for production

# Enable/Disable Components (for cost control)
enable_aks               = true   # Set false to skip AKS (saves ~$140/month)
enable_stream_analytics  = true   # Set false to skip SA (saves ~$81/month)
enable_dps               = false  # Device Provisioning Service (set true if needed)
enable_private_endpoints = false  # Set true for production (requires VNet)
enable_azure_openai      = false  # Set true if you have Azure OpenAI access

# Alert Configuration
enable_alerts = true
min_connected_devices = 10
EOF

log_success "Created: $TFVARS_FILE"

# Initialize Terraform
log_info "Initializing Terraform..."

cd "terraform/environments/$ENVIRONMENT"

terraform init \
    -backend-config="resource_group_name=$TF_STATE_RG" \
    -backend-config="storage_account_name=$TF_STATE_STORAGE" \
    -backend-config="container_name=$TF_STATE_CONTAINER" \
    -backend-config="key=$ENVIRONMENT.tfstate"

log_success "Terraform initialized"

# Terraform Plan
log_info "Running Terraform plan..."

terraform plan -out=tfplan

echo ""
log_info "Terraform plan complete. Review the plan above."
echo ""

read -p "Apply this Terraform plan? (y/n) " -n 1 -r
echo ""
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    log_warning "Terraform apply cancelled"
    log_info "To apply later, run: cd terraform/environments/$ENVIRONMENT && terraform apply tfplan"
    exit 0
fi

# Terraform Apply
log_info "Applying Terraform configuration (this takes 15-20 minutes)..."

terraform apply -auto-approve tfplan

log_success "Infrastructure deployed successfully!"

# Get outputs
log_info "Retrieving outputs..."

IOT_HUB_NAME=$(terraform output -raw iot_hub_name 2>/dev/null || echo "")
IOT_HUB_CONNECTION_STRING=$(terraform output -raw iot_hub_connection_string 2>/dev/null || echo "")
STORAGE_ACCOUNT_NAME=$(terraform output -raw storage_account_name 2>/dev/null || echo "")
AKS_CLUSTER_NAME=$(terraform output -raw aks_cluster_name 2>/dev/null || echo "")

echo ""
echo "================================================"
echo "  Deployment Complete!"
echo "================================================"
echo ""
echo "Resources Created:"
echo "  IoT Hub: $IOT_HUB_NAME"
if [ -n "$STORAGE_ACCOUNT_NAME" ]; then
    echo "  Storage: $STORAGE_ACCOUNT_NAME"
fi
if [ -n "$AKS_CLUSTER_NAME" ]; then
    echo "  AKS Cluster: $AKS_CLUSTER_NAME"
fi
echo ""

# Save outputs to file
OUTPUTS_FILE="../../../.env.local"
cat > "$OUTPUTS_FILE" <<EOF
# Auto-generated by setup.sh on $(date)
# DO NOT COMMIT THIS FILE (contains secrets)

IOT_HUB_NAME=$IOT_HUB_NAME
IOT_HUB_CONNECTION_STRING=$IOT_HUB_CONNECTION_STRING
STORAGE_ACCOUNT_NAME=$STORAGE_ACCOUNT_NAME
AKS_CLUSTER_NAME=$AKS_CLUSTER_NAME
AZURE_SUBSCRIPTION_ID=$SUBSCRIPTION_ID
AZURE_LOCATION=$LOCATION
ENVIRONMENT=$ENVIRONMENT
EOF

log_success "Configuration saved to: $OUTPUTS_FILE"

# Set up AKS credentials
if [ -n "$AKS_CLUSTER_NAME" ]; then
    log_info "Configuring kubectl for AKS..."
    RESOURCE_GROUP=$(terraform output -raw resource_group_name)

    az aks get-credentials \
        --resource-group "$RESOURCE_GROUP" \
        --name "$AKS_CLUSTER_NAME" \
        --overwrite-existing

    log_success "kubectl configured for AKS cluster"

    kubectl get nodes
fi

# Next steps
echo ""
echo "================================================"
echo "  Next Steps"
echo "================================================"
echo ""
echo "1. Create IoT devices:"
echo "   az iot hub device-identity create --hub-name $IOT_HUB_NAME --device-id device001"
echo ""
echo "2. Run device simulator:"
echo "   cd src/device-simulator"
echo "   python3 -m venv venv"
echo "   source venv/bin/activate"
echo "   pip install -r requirements.txt"
echo "   python simulator.py --connection-string \"<device-connection-string>\" --devices 10"
echo ""
echo "3. Monitor telemetry:"
echo "   az iot hub monitor-events --hub-name $IOT_HUB_NAME"
echo ""
echo "4. Deploy applications (if AKS is enabled):"
echo "   kubectl apply -f k8s/base/"
echo ""
echo "5. Train ML model:"
echo "   cd src/ml-training"
echo "   python training/train.py --data_path <path-to-data>"
echo ""
echo "================================================"
echo ""

log_success "Setup complete! 🎉"
log_info "Estimated monthly cost for this deployment: \$200-300 (dev environment)"
log_warning "Remember to destroy resources when done to avoid charges:"
echo "  cd terraform/environments/$ENVIRONMENT && terraform destroy"
echo ""
