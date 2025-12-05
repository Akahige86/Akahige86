# Complete Setup Guide

This guide will walk you through setting up the entire Agricultural MLOps Platform from scratch.

## Prerequisites

### Required Tools

1. **Azure CLI** (version 2.50+)
   ```bash
   # Install Azure CLI
   curl -sL https://aka.ms/InstallAzureCLIDeb | sudo bash

   # Login to Azure
   az login

   # Set subscription
   az account set --subscription "your-subscription-id"
   ```

2. **Terraform** (version 1.6+)
   ```bash
   wget -O- https://apt.releases.hashicorp.com/gpg | sudo gpg --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
   echo "deb [signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $(lsb_release -cs) main" | sudo tee /etc/apt/sources.list.d/hashicorp.list
   sudo apt update && sudo apt install terraform
   ```

3. **kubectl** (version 1.28+)
   ```bash
   curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
   sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
   ```

4. **Docker** (for local development)
   ```bash
   curl -fsSL https://get.docker.com -o get-docker.sh
   sudo sh get-docker.sh
   sudo usermod -aG docker $USER
   ```

5. **Node.js 18+** (for Backstage)
   ```bash
   curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
   sudo apt-get install -y nodejs
   ```

### Azure Subscription Requirements

- Active Azure subscription
- Contributor access to create resources
- Azure OpenAI access (requires application approval)

## Step 1: Configure Environment

1. **Clone the repository**
   ```bash
   git clone https://github.com/YOUR_ORG/Akahige86.git
   cd Akahige86
   ```

2. **Create environment file**
   ```bash
   cp .env.example .env
   nano .env
   ```

3. **Fill in Azure credentials**
   ```bash
   # Get your Azure credentials
   az account show

   # Create service principal for Terraform
   az ad sp create-for-rbac \
     --name "sp-agri-mlops-terraform" \
     --role Contributor \
     --scopes /subscriptions/YOUR_SUBSCRIPTION_ID
   ```

   Copy the output to your `.env` file.

## Step 2: Deploy Infrastructure with Terraform

### Create State Storage

First, create a storage account for Terraform state:

```bash
# Create resource group for state
az group create \
  --name rg-terraform-state \
  --location eastus

# Create storage account
az storage account create \
  --name stterraformstate001 \
  --resource-group rg-terraform-state \
  --location eastus \
  --sku Standard_LRS

# Create container
az storage container create \
  --name tfstate \
  --account-name stterraformstate001
```

### Deploy Infrastructure

```bash
cd terraform/environments/dev

# Initialize Terraform
terraform init

# Review the plan
terraform plan -out=tfplan

# Apply the infrastructure
terraform apply tfplan
```

**What gets created:**
- ✅ Azure Kubernetes Service (AKS) cluster
- ✅ Azure Container Registry (ACR)
- ✅ Azure Machine Learning Workspace
- ✅ Azure OpenAI Service
- ✅ Azure Data Lake Storage
- ✅ Azure Key Vault
- ✅ Virtual Network with subnets
- ✅ Log Analytics Workspace
- ✅ Application Insights

**Expected time:** 15-20 minutes

## Step 3: Configure kubectl

```bash
# Get AKS credentials
az aks get-credentials \
  --resource-group rg-agri-mlops-dev \
  --name aks-agri-mlops-dev

# Verify connection
kubectl get nodes

# Expected output:
# NAME                                STATUS   ROLES   AGE   VERSION
# aks-system-12345678-vmss000000     Ready    agent   5m    v1.28.x
# aks-system-12345678-vmss000001     Ready    agent   5m    v1.28.x
# aks-system-12345678-vmss000002     Ready    agent   5m    v1.28.x
```

## Step 4: Deploy ArgoCD (GitOps)

```bash
# Create ArgoCD namespace
kubectl create namespace argocd

# Install ArgoCD
kubectl apply -n argocd -f https://raw.githubusercontent.com/argoproj/argo-cd/stable/manifests/install.yaml

# Wait for pods to be ready
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=argocd-server -n argocd --timeout=300s

# Get initial admin password
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath="{.data.password}" | base64 -d

# Port forward to access UI
kubectl port-forward svc/argocd-server -n argocd 8080:443

# Access ArgoCD UI at https://localhost:8080
# Username: admin
# Password: (from command above)
```

### Deploy Applications via ArgoCD

```bash
# Deploy the app-of-apps pattern
kubectl apply -f gitops/app-of-apps/platform.yaml

# Watch deployment
kubectl get applications -n argocd -w
```

## Step 5: Deploy Monitoring Stack

```bash
# Add Prometheus Helm repo
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# Install Prometheus + Grafana
helm install prometheus prometheus-community/kube-prometheus-stack \
  -n monitoring \
  --create-namespace \
  -f monitoring/prometheus/values.yaml

# Wait for pods
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=grafana -n monitoring --timeout=300s

# Get Grafana password
kubectl get secret -n monitoring prometheus-grafana -o jsonpath="{.data.admin-password}" | base64 -d

# Port forward Grafana
kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80

# Access Grafana at http://localhost:3000
# Username: admin
# Password: (from command above)
```

## Step 6: Build and Push Docker Images

```bash
# Login to Azure Container Registry
az acr login --name acragrimlopsdev

# Build model server image
cd mlops/models
docker build -t acragrimlopsdev.azurecr.io/model-server:v1.0.0 .

# Push image
docker push acragrimlopsdev.azurecr.io/model-server:v1.0.0

# Tag as latest
docker tag acragrimlopsdev.azurecr.io/model-server:v1.0.0 acragrimlopsdev.azurecr.io/model-server:latest
docker push acragrimlopsdev.azurecr.io/model-server:latest
```

## Step 7: Deploy ML Pipeline

```bash
# Create namespace
kubectl create namespace agri-mlops

# Create secrets
kubectl create secret generic azure-storage-secret \
  -n agri-mlops \
  --from-literal=account-name=staгrimlopsdev \
  --from-literal=connection-string="YOUR_CONNECTION_STRING"

kubectl create secret generic postgres-secret \
  -n agri-mlops \
  --from-literal=password="YOUR_POSTGRES_PASSWORD"

# Deploy via Kustomize
kubectl apply -k k8s/overlays/dev

# Wait for deployment
kubectl wait --for=condition=available deployment/model-server -n agri-mlops --timeout=300s

# Check pods
kubectl get pods -n agri-mlops
```

## Step 8: Set Up Backstage

```bash
cd backstage

# Install dependencies
npm install

# Start Backstage (development mode)
npm run dev

# Access Backstage at http://localhost:3000
```

## Step 9: Verify Everything Works

### Test Model Server

```bash
# Port forward model server
kubectl port-forward -n agri-mlops svc/model-server 8000:80

# Test health endpoint
curl http://localhost:8000/health

# Test prediction
curl -X POST http://localhost:8000/predict \
  -H "Content-Type: application/json" \
  -d '{
    "temp_min": 15.0,
    "temp_max": 30.0,
    "temp_avg": 22.5,
    "rainfall": 120.0,
    "soil_moisture": 30.0,
    "soil_ph": 6.5,
    "nitrogen": 50.0,
    "phosphorus": 30.0,
    "potassium": 40.0,
    "previous_yield": 3500.0,
    "crop_age_days": 90
  }'
```

### Check MLflow

```bash
# Port forward MLflow
kubectl port-forward -n agri-mlops svc/mlflow 5000:5000

# Open browser to http://localhost:5000
```

## Troubleshooting

### Terraform fails during apply

**Issue:** Timeout or resource creation fails
**Solution:**
```bash
# Check Azure service health
az status

# Retry with specific resource
terraform apply -target=module.aks

# Check logs
terraform show
```

### Pods not starting

**Issue:** Pods in `Pending` or `CrashLoopBackOff` state
**Solution:**
```bash
# Check pod logs
kubectl logs -n agri-mlops POD_NAME

# Describe pod for events
kubectl describe pod -n agri-mlops POD_NAME

# Check resource quotas
kubectl describe resourcequota -n agri-mlops
```

### ArgoCD sync issues

**Issue:** Applications not syncing
**Solution:**
```bash
# Check application status
kubectl get applications -n argocd

# Describe application
kubectl describe application agri-mlops -n argocd

# Manual sync
argocd app sync agri-mlops
```

## Next Steps

1. ✅ Complete [MLOps Pipeline Guide](../04-mlops/ml-pipeline.md)
2. ✅ Read [Platform Engineering Concepts](../02-platform-engineering/backstage-guide.md)
3. ✅ Explore [Data Engineering Guide](../05-data-engineering/data-pipeline.md)
4. ✅ Review [Interview Preparation](../09-interview-prep/common-questions.md)

## Cost Management

Monitor your Azure costs:

```bash
# Check current costs
az consumption usage list --start-date 2024-01-01 --end-date 2024-01-31

# Set up cost alerts
az consumption budget create \
  --amount 500 \
  --budget-name agri-mlops-monthly \
  --category Cost \
  --time-grain Monthly
```

**Estimated Monthly Cost (Dev Environment):**
- AKS: $150
- Azure ML: $50
- Storage: $30
- OpenAI: $50 (usage-based)
- Networking: $20
- **Total: ~$300/month**

## Clean Up

To avoid charges, delete resources when not in use:

```bash
# Delete via Terraform
cd terraform/environments/dev
terraform destroy

# Or delete resource group
az group delete --name rg-agri-mlops-dev --yes
```
