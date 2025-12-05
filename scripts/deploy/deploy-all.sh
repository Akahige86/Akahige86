#!/bin/bash
set -e

# Agricultural MLOps Platform - Complete Deployment Script
# This script deploys the entire platform to Azure

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions
log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

check_prerequisites() {
    log_info "Checking prerequisites..."

    # Check Azure CLI
    if ! command -v az &> /dev/null; then
        log_error "Azure CLI not found. Please install: https://docs.microsoft.com/cli/azure/install-azure-cli"
        exit 1
    fi

    # Check Terraform
    if ! command -v terraform &> /dev/null; then
        log_error "Terraform not found. Please install: https://www.terraform.io/downloads"
        exit 1
    fi

    # Check kubectl
    if ! command -v kubectl &> /dev/null; then
        log_error "kubectl not found. Please install: https://kubernetes.io/docs/tasks/tools/"
        exit 1
    fi

    # Check Docker
    if ! command -v docker &> /dev/null; then
        log_error "Docker not found. Please install: https://docs.docker.com/get-docker/"
        exit 1
    fi

    # Check if logged into Azure
    if ! az account show &> /dev/null; then
        log_error "Not logged into Azure. Please run: az login"
        exit 1
    fi

    log_info "All prerequisites met!"
}

create_terraform_backend() {
    log_info "Creating Terraform backend storage..."

    # Variables
    RESOURCE_GROUP="rg-terraform-state"
    STORAGE_ACCOUNT="stterraformstate${RANDOM}"
    CONTAINER_NAME="tfstate"
    LOCATION="eastus"

    # Create resource group
    if ! az group show --name $RESOURCE_GROUP &> /dev/null; then
        az group create --name $RESOURCE_GROUP --location $LOCATION
        log_info "Created resource group: $RESOURCE_GROUP"
    else
        log_info "Resource group already exists: $RESOURCE_GROUP"
    fi

    # Create storage account
    if ! az storage account show --name $STORAGE_ACCOUNT --resource-group $RESOURCE_GROUP &> /dev/null; then
        az storage account create \
            --name $STORAGE_ACCOUNT \
            --resource-group $RESOURCE_GROUP \
            --location $LOCATION \
            --sku Standard_LRS \
            --encryption-services blob
        log_info "Created storage account: $STORAGE_ACCOUNT"
    else
        log_info "Storage account already exists: $STORAGE_ACCOUNT"
    fi

    # Get storage account key
    ACCOUNT_KEY=$(az storage account keys list \
        --resource-group $RESOURCE_GROUP \
        --account-name $STORAGE_ACCOUNT \
        --query '[0].value' -o tsv)

    # Create blob container
    if ! az storage container show \
        --name $CONTAINER_NAME \
        --account-name $STORAGE_ACCOUNT \
        --account-key $ACCOUNT_KEY &> /dev/null; then
        az storage container create \
            --name $CONTAINER_NAME \
            --account-name $STORAGE_ACCOUNT \
            --account-key $ACCOUNT_KEY
        log_info "Created container: $CONTAINER_NAME"
    else
        log_info "Container already exists: $CONTAINER_NAME"
    fi

    # Update backend configuration
    cat > terraform/environments/dev/backend.tf <<EOF
terraform {
  backend "azurerm" {
    resource_group_name  = "$RESOURCE_GROUP"
    storage_account_name = "$STORAGE_ACCOUNT"
    container_name       = "$CONTAINER_NAME"
    key                  = "agri-mlops-dev.tfstate"
  }
}
EOF

    log_info "Terraform backend configured!"
}

deploy_infrastructure() {
    log_info "Deploying infrastructure with Terraform..."

    cd terraform/environments/dev

    # Initialize Terraform
    log_info "Initializing Terraform..."
    terraform init

    # Validate configuration
    log_info "Validating Terraform configuration..."
    terraform validate

    # Plan deployment
    log_info "Planning infrastructure deployment..."
    terraform plan -out=tfplan

    # Ask for confirmation
    read -p "Do you want to apply this plan? (yes/no): " confirm
    if [ "$confirm" != "yes" ]; then
        log_warn "Deployment cancelled"
        exit 0
    fi

    # Apply
    log_info "Applying infrastructure (this may take 15-20 minutes)..."
    terraform apply tfplan

    # Save outputs
    terraform output -json > outputs.json

    log_info "Infrastructure deployed successfully!"

    cd ../../..
}

configure_kubectl() {
    log_info "Configuring kubectl..."

    # Get values from Terraform outputs
    RESOURCE_GROUP=$(cd terraform/environments/dev && terraform output -raw resource_group_name)
    AKS_NAME=$(cd terraform/environments/dev && terraform output -raw aks_cluster_name)

    # Get AKS credentials
    az aks get-credentials \
        --resource-group $RESOURCE_GROUP \
        --name $AKS_NAME \
        --overwrite-existing

    # Verify connection
    if kubectl get nodes &> /dev/null; then
        log_info "kubectl configured successfully!"
        kubectl get nodes
    else
        log_error "Failed to configure kubectl"
        exit 1
    fi
}

deploy_argocd() {
    log_info "Deploying ArgoCD..."

    # Create namespace
    kubectl create namespace argocd --dry-run=client -o yaml | kubectl apply -f -

    # Install ArgoCD
    kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

    # Wait for ArgoCD to be ready
    log_info "Waiting for ArgoCD to be ready..."
    kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-server -n argocd --timeout=300s

    # Get initial password
    ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d)

    log_info "ArgoCD deployed successfully!"
    log_info "ArgoCD Password: $ARGOCD_PASSWORD"
    log_info "Access ArgoCD: kubectl port-forward svc/argocd-server -n argocd 8080:443"
}

deploy_monitoring() {
    log_info "Deploying monitoring stack (Prometheus + Grafana)..."

    # Add Helm repo
    helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
    helm repo update

    # Install Prometheus stack
    helm upgrade --install prometheus prometheus-community/kube-prometheus-stack \
        -n monitoring \
        --create-namespace \
        -f monitoring/prometheus/values.yaml \
        --wait

    # Get Grafana password
    GRAFANA_PASSWORD=$(kubectl get secret -n monitoring prometheus-grafana -o jsonpath="{.data.admin-password}" | base64 -d)

    log_info "Monitoring stack deployed successfully!"
    log_info "Grafana Password: $GRAFANA_PASSWORD"
    log_info "Access Grafana: kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80"
}

build_and_push_images() {
    log_info "Building and pushing Docker images..."

    # Get ACR name from Terraform
    ACR_NAME=$(cd terraform/environments/dev && terraform output -raw acr_login_server)

    # Login to ACR
    az acr login --name ${ACR_NAME%%.*}

    # Build model server
    log_info "Building model server image..."
    cd mlops/models
    docker build -t ${ACR_NAME}/model-server:latest .
    docker push ${ACR_NAME}/model-server:latest
    cd ../..

    log_info "Images built and pushed successfully!"
}

deploy_applications() {
    log_info "Deploying applications via GitOps..."

    # Create namespaces
    kubectl create namespace agri-mlops --dry-run=client -o yaml | kubectl apply -f -

    # Create secrets
    log_info "Creating Kubernetes secrets..."

    STORAGE_ACCOUNT=$(cd terraform/environments/dev && terraform output -raw storage_account_name)
    STORAGE_KEY=$(az storage account keys list \
        --account-name $STORAGE_ACCOUNT \
        --query '[0].value' -o tsv)

    kubectl create secret generic azure-storage-secret \
        -n agri-mlops \
        --from-literal=account-name=$STORAGE_ACCOUNT \
        --from-literal=account-key=$STORAGE_KEY \
        --dry-run=client -o yaml | kubectl apply -f -

    kubectl create secret generic postgres-secret \
        -n agri-mlops \
        --from-literal=password="ChangeMe123!" \
        --dry-run=client -o yaml | kubectl apply -f -

    # Deploy via Kustomize
    log_info "Deploying applications..."
    kubectl apply -k k8s/overlays/dev

    # Wait for deployments
    log_info "Waiting for deployments to be ready..."
    kubectl wait --for=condition=available deployment --all -n agri-mlops --timeout=300s

    log_info "Applications deployed successfully!"
}

print_access_info() {
    log_info "==================================="
    log_info "Deployment Complete!"
    log_info "==================================="
    echo ""
    log_info "Access Information:"
    echo ""
    echo "ArgoCD:"
    echo "  kubectl port-forward svc/argocd-server -n argocd 8080:443"
    echo "  URL: https://localhost:8080"
    echo "  Username: admin"
    echo "  Password: $ARGOCD_PASSWORD"
    echo ""
    echo "Grafana:"
    echo "  kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80"
    echo "  URL: http://localhost:3000"
    echo "  Username: admin"
    echo "  Password: $GRAFANA_PASSWORD"
    echo ""
    echo "Model Server:"
    echo "  kubectl port-forward -n agri-mlops svc/model-server 8000:80"
    echo "  URL: http://localhost:8000"
    echo ""
    echo "MLflow:"
    echo "  kubectl port-forward -n agri-mlops svc/mlflow 5000:5000"
    echo "  URL: http://localhost:5000"
    echo ""
    log_info "Next Steps:"
    echo "1. Access Backstage: cd backstage && npm install && npm run dev"
    echo "2. Review documentation: docs/01-getting-started/setup-guide.md"
    echo "3. Train your first model: python mlops/models/crop_yield_predictor.py"
    echo ""
}

# Main execution
main() {
    log_info "Starting Agricultural MLOps Platform Deployment"
    echo ""

    check_prerequisites
    create_terraform_backend
    deploy_infrastructure
    configure_kubectl
    deploy_argocd
    deploy_monitoring
    build_and_push_images
    deploy_applications
    print_access_info

    log_info "Deployment completed successfully!"
}

# Run main function
main "$@"
