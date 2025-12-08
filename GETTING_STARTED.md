# Getting Started with Azure IoT MLOps Platform

This guide will help you get the platform up and running in **under 30 minutes**.

## 📋 Prerequisites Checklist

Before you begin, ensure you have:

- [ ] **Azure Account** with active subscription ([Free trial](https://azure.microsoft.com/free/))
- [ ] **Azure CLI** installed ([Install guide](https://docs.microsoft.com/cli/azure/install-azure-cli))
- [ ] **Terraform** >= 1.6 installed ([Install guide](https://www.terraform.io/downloads))
- [ ] **Python** >= 3.10 installed ([Install guide](https://www.python.org/downloads/))
- [ ] **Git** installed ([Install guide](https://git-scm.com/downloads))
- [ ] **kubectl** installed (optional, for AKS) ([Install guide](https://kubernetes.io/docs/tasks/tools/))
- [ ] **VS Code** or preferred editor ([Download](https://code.visualstudio.com/))

### Verify Installation

```bash
az --version      # Should show Azure CLI version
terraform version # Should show 1.6 or higher
python3 --version # Should show 3.10 or higher
git --version     # Should show git version
```

---

## 🚀 Quick Start (Automated Setup)

The fastest way to get started:

### Step 1: Clone Repository

```bash
git clone https://github.com/yourusername/azure-iot-mlops-platform.git
cd azure-iot-mlops-platform
```

### Step 2: Run Setup Script

```bash
./scripts/setup.sh
```

This interactive script will:
1. ✅ Check all prerequisites
2. ✅ Prompt for configuration (environment, region, etc.)
3. ✅ Create Azure resources for Terraform state
4. ✅ Initialize Terraform
5. ✅ Deploy infrastructure (IoT Hub, Data Lake, etc.)
6. ✅ Configure kubectl for AKS
7. ✅ Provide next steps

**Time**: ~20 minutes (mostly Azure deployment time)

### Step 3: Verify Deployment

```bash
# Check deployed resources
make info ENV=dev

# Should show outputs like:
# iot_hub_name = "iot-hub-iot-platform-dev"
# storage_account_name = "dliot-platform-dev"
# aks_cluster_name = "aks-iot-platform-dev"
```

---

## 📚 Manual Setup (Step-by-Step)

If you prefer manual control or want to understand each step:

### Step 1: Azure Login

```bash
# Login to Azure
az login

# List subscriptions
az account list --output table

# Set subscription (if you have multiple)
az account set --subscription "Your Subscription Name"

# Verify
az account show
```

### Step 2: Create Terraform Backend

Terraform stores state remotely in Azure Storage for collaboration:

```bash
# Variables
LOCATION="eastus"
TF_STATE_RG="rg-terraform-state"
TF_STATE_STORAGE="tfstate$RANDOM"

# Create resource group
az group create --name $TF_STATE_RG --location $LOCATION

# Create storage account
az storage account create \
  --name $TF_STATE_STORAGE \
  --resource-group $TF_STATE_RG \
  --location $LOCATION \
  --sku Standard_LRS \
  --encryption-services blob

# Create container
az storage container create \
  --name tfstate \
  --account-name $TF_STATE_STORAGE

# Save for later
echo "TF_STATE_RESOURCE_GROUP=$TF_STATE_RG" >> .env
echo "TF_STATE_STORAGE_ACCOUNT=$TF_STATE_STORAGE" >> .env
```

### Step 3: Configure Terraform Variables

```bash
# Copy example variables
cp terraform/environments/dev/terraform.tfvars.example \
   terraform/environments/dev/terraform.tfvars

# Edit with your values
vim terraform/environments/dev/terraform.tfvars
```

**Minimal configuration**:

```hcl
project_name = "iot-platform"
environment  = "dev"
location     = "eastus"

# Your email for alerts
admin_email = "your.email@example.com"

# Azure subscription ID
subscription_id = "YOUR-SUBSCRIPTION-ID"

# Cost control (set false to save money)
enable_aks              = true   # ~$140/month (can disable for learning)
enable_stream_analytics = true   # ~$81/month
enable_azure_openai     = false  # Requires special access

tags = {
  Environment = "dev"
  Project     = "iot-platform"
  ManagedBy   = "Terraform"
}
```

### Step 4: Deploy Infrastructure

```bash
cd terraform/environments/dev

# Initialize Terraform
terraform init \
  -backend-config="resource_group_name=$TF_STATE_RG" \
  -backend-config="storage_account_name=$TF_STATE_STORAGE" \
  -backend-config="container_name=tfstate" \
  -backend-config="key=dev.tfstate"

# Review plan
terraform plan

# Apply (creates resources)
terraform apply
# Type 'yes' when prompted
```

**This will create**:
- Resource Group
- IoT Hub (for device connectivity)
- Data Lake Gen2 (bronze/silver/gold layers)
- Stream Analytics (real-time processing)
- Azure ML Workspace (model training)
- AKS Cluster (application hosting)
- Log Analytics (monitoring)
- Key Vault (secrets)

**Time**: 15-20 minutes

### Step 5: Save Outputs

```bash
# Get important outputs
terraform output -json > ../../../outputs.json

# Extract key values
IOT_HUB_NAME=$(terraform output -raw iot_hub_name)
echo "export IOT_HUB_NAME=$IOT_HUB_NAME" >> ~/.bashrc

# Connection string (sensitive)
terraform output -raw iot_hub_connection_string > ~/.iot_hub_conn
chmod 600 ~/.iot_hub_conn
```

---

## 🤖 Run Device Simulator

Now that infrastructure is deployed, let's send some data!

### Step 1: Create Device Identity

```bash
# Create a device in IoT Hub
az iot hub device-identity create \
  --hub-name $IOT_HUB_NAME \
  --device-id pump001

# Get connection string
DEVICE_CONN_STRING=$(az iot hub device-identity connection-string show \
  --hub-name $IOT_HUB_NAME \
  --device-id pump001 \
  --query connectionString -o tsv)

echo "Device connection string: $DEVICE_CONN_STRING"
# Save this - you'll need it!
```

### Step 2: Setup Simulator

```bash
cd src/device-simulator

# Create virtual environment
python3 -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt
```

### Step 3: Run Simulator

```bash
# Run with your device connection string
python simulator.py \
  --connection-string "$DEVICE_CONN_STRING" \
  --devices 10

# You should see output like:
# [INFO] Connected successfully
# ✅ [pump001] Sent: T=65.3°C, V=2.1, Health=healthy
# ✅ [pump001] Sent: T=66.1°C, V=2.3, Health=healthy
```

### Step 4: Monitor Telemetry

Open a new terminal:

```bash
# Monitor IoT Hub events in real-time
az iot hub monitor-events --hub-name $IOT_HUB_NAME

# You should see messages flowing:
# {
#   "device_id": "pump001",
#   "temperature": 65.3,
#   "vibration": 2.1,
#   "timestamp": "2024-01-15T10:30:00Z"
# }
```

---

## 📊 Verify Data Pipeline

### Check Data Lake

```bash
# Get storage account name
STORAGE_ACCOUNT=$(terraform output -raw storage_account_name)

# List data in bronze layer
az storage blob list \
  --account-name $STORAGE_ACCOUNT \
  --container-name bronze \
  --output table

# You should see files like:
# Name                                      Last Modified
# ----------------------------------------  -------------------------
# raw/2024/01/15/pump001/telemetry.parquet  2024-01-15T10:35:00+00:00
```

### Check Stream Analytics

```bash
# Get Stream Analytics job name
SA_JOB=$(terraform output -raw stream_analytics_job_name)

# Check job status
az stream-analytics job show \
  --name $SA_JOB \
  --resource-group rg-iot-platform-dev \
  --query jobState

# Should show "Running"
```

---

## 🧠 Train ML Model

### Step 1: Generate Sample Data

If you don't have enough real data yet, generate sample data:

```bash
cd src/ml-training

# Run simulator for 1 hour to collect data
# (Or use provided sample data)
```

### Step 2: Setup Training Environment

```bash
python3 -m venv venv
source venv/bin/activate

pip install -r requirements.txt
```

### Step 3: Train Model

```bash
# Train model on sample data
python training/train.py \
  --data_path data/sample_data.csv \
  --model_output outputs/ \
  --n_estimators 100 \
  --max_depth 10

# Output:
# Loading data from data/sample_data.csv
# Engineering features...
# Training Random Forest model...
# Model Performance:
#   Accuracy:  0.9234
#   Precision: 0.8912
#   Recall:    0.8765
#   F1 Score:  0.8838
# Model saved to outputs/model.pkl
```

### Step 4: Test Predictions

```python
import joblib
import pandas as pd

# Load model
model = joblib.load('outputs/model.pkl')

# Sample data
test_data = pd.DataFrame({
    'temperature': [72.5],
    'vibration': [3.2],
    'temp_rolling_mean': [71.0],
    # ... other features
})

# Predict
prediction = model.predict(test_data)
probability = model.predict_proba(test_data)

print(f"Will fail: {prediction[0]}")
print(f"Probability: {probability[0][1]:.2%}")
```

---

## ☸️ Deploy to Kubernetes (Optional)

If you enabled AKS:

### Step 1: Configure kubectl

```bash
# Get AKS credentials
az aks get-credentials \
  --resource-group rg-iot-platform-dev \
  --name $AKS_CLUSTER_NAME

# Verify
kubectl get nodes
```

### Step 2: Deploy Application

```bash
# Create namespace
kubectl create namespace manufacturing-platform

# Deploy
kubectl apply -f k8s/base/

# Check deployment
kubectl get pods -n manufacturing-platform
```

### Step 3: Access Application

```bash
# Get external IP (takes a few minutes)
kubectl get service api-service -n manufacturing-platform

# Access API
curl http://<EXTERNAL-IP>/health
```

---

## 📈 View Dashboards

### Azure Portal

1. Go to [Azure Portal](https://portal.azure.com)
2. Navigate to your resource group: `rg-iot-platform-dev`
3. Click on IoT Hub → **Overview** → View metrics
4. Click on Stream Analytics → **Monitoring** → Metrics

### Log Analytics

```bash
# Query logs
WORKSPACE_ID=$(terraform output -raw log_analytics_workspace_id)

az monitor log-analytics query \
  --workspace $WORKSPACE_ID \
  --analytics-query "AzureDiagnostics | where TimeGenerated > ago(1h) | take 100"
```

### Grafana (Optional)

If you set up Grafana dashboards:

```bash
# Port forward to Grafana pod
kubectl port-forward -n monitoring svc/grafana 3000:3000

# Access at http://localhost:3000
# Default login: admin/admin
```

---

## 🔥 Common Issues & Solutions

### Issue 1: Terraform Backend Error

**Error**: `Error: Failed to get existing workspaces`

**Solution**:
```bash
# Re-initialize backend
terraform init -reconfigure \
  -backend-config="resource_group_name=$TF_STATE_RG" \
  -backend-config="storage_account_name=$TF_STATE_STORAGE"
```

### Issue 2: Device Connection Fails

**Error**: `ConnectionFailedError: Connection refused`

**Solution**:
- Verify device exists: `az iot hub device-identity show --hub-name $IOT_HUB_NAME --device-id pump001`
- Check connection string is correct
- Verify IoT Hub is running: `az iot hub show --name $IOT_HUB_NAME --query properties.state`

### Issue 3: No Data in Data Lake

**Possible causes**:
1. **Message routing not configured**: Check IoT Hub → Message Routing
2. **Stream Analytics not running**: Start job
3. **Storage permissions**: Verify IoT Hub has write access

**Debug**:
```bash
# Check if messages are reaching IoT Hub
az iot hub monitor-events --hub-name $IOT_HUB_NAME

# Check Stream Analytics job
az stream-analytics job show --name $SA_JOB --resource-group $RG
```

### Issue 4: AKS Deployment Fails

**Error**: `ImagePullBackOff`

**Solution**:
- Build and push Docker images first:
  ```bash
  ./scripts/build-and-push.sh
  ```
- Verify Azure Container Registry access:
  ```bash
  az acr list
  ```

### Issue 5: High Azure Costs

**Immediate actions**:
```bash
# Stop Stream Analytics
az stream-analytics job stop --name $SA_JOB --resource-group $RG

# Scale down AKS
az aks scale --name $AKS_CLUSTER_NAME --resource-group $RG --node-count 1

# Delete AKS entirely (saves ~$140/month)
terraform apply -var="enable_aks=false"
```

---

## 🎓 Learning Path

Now that you have the basics running:

### Week 1: Understand Each Component
- [ ] Read [Architecture Overview](docs/architecture/01-overview.md)
- [ ] Complete [IoT Basics Tutorial](docs/tutorials/01-iot-basics.md)
- [ ] Experiment with device simulator (change failure rates)
- [ ] Monitor data flow through system

### Week 2: Data Engineering
- [ ] Understand Medallion architecture (bronze/silver/gold)
- [ ] Query data with Spark/Databricks
- [ ] Create custom Stream Analytics queries
- [ ] Build Data Factory pipeline

### Week 3: Machine Learning
- [ ] Train model with different algorithms
- [ ] Tune hyperparameters
- [ ] Deploy model to endpoint
- [ ] Test predictions

### Week 4: MLOps
- [ ] Automate training pipeline
- [ ] Implement A/B testing
- [ ] Set up model monitoring
- [ ] Handle model drift

### Week 5: DevOps
- [ ] Customize Terraform modules
- [ ] Set up CI/CD pipelines
- [ ] Implement GitOps
- [ ] Add monitoring alerts

### Week 6: Interview Prep
- [ ] Study [Interview Guide](docs/interview-prep/comprehensive-guide.md)
- [ ] Practice explaining architecture
- [ ] Prepare demo for interviews
- [ ] Answer sample questions

---

## 📞 Getting Help

### Documentation
- [Architecture Docs](docs/architecture/)
- [Tutorials](docs/tutorials/)
- [Interview Prep](docs/interview-prep/)

### Community
- Create GitHub Issue for bugs
- GitHub Discussions for questions
- Azure IoT Discord: [aka.ms/iot/discord](https://aka.ms/iot/discord)

### Useful Commands

```bash
# Quick reference
make help              # Show all available commands
make info ENV=dev      # Show deployment info
make monitor-iot       # Monitor IoT Hub events
make logs              # Query Azure logs
make cost-estimate     # Estimate costs

# Terraform
make plan ENV=dev      # Preview changes
make deploy ENV=dev    # Deploy infrastructure
make destroy ENV=dev   # Destroy (clean up)

# Applications
make simulator         # Run device simulator
make ml-train          # Train ML model
make k8s-deploy        # Deploy to Kubernetes
```

---

## 💰 Cost Management

### Free Tier Options

To minimize costs while learning:

```hcl
# In terraform.tfvars
iot_hub_sku_name        = "F1"  # Free tier (8k msgs/day)
enable_aks              = false # Skip AKS ($140/month saved)
enable_stream_analytics = false # Skip SA ($81/month saved)
```

**Free tier limitations**:
- IoT Hub F1: 8,000 messages/day (enough for 10 devices at 1 msg/10 sec)
- Only 1 free IoT Hub per subscription

### Estimated Costs

| Configuration | Monthly Cost | Use Case |
|---------------|--------------|----------|
| **Minimal** (F1 IoT Hub, no AKS/SA) | ~$5-10 | Learning, testing |
| **Dev** (S1 IoT Hub, 2-node AKS, SA) | ~$250-300 | Development |
| **Production** (S1 IoT Hub, multi-region) | ~$500-1000 | Real workloads |

### Cost Optimization Tips

1. **Stop when not in use**:
   ```bash
   # Stop Stream Analytics
   az stream-analytics job stop --name $SA_JOB --resource-group $RG

   # Scale down AKS
   az aks stop --name $AKS_CLUSTER_NAME --resource-group $RG
   ```

2. **Use lifecycle policies** (auto-archive old data)
3. **Set budget alerts** in Azure Portal
4. **Destroy infrastructure when done**:
   ```bash
   make destroy ENV=dev
   ```

---

## 🎉 Next Steps

You now have:
- ✅ Working Azure IoT infrastructure
- ✅ Device simulator sending data
- ✅ Data pipeline (IoT Hub → Data Lake)
- ✅ ML model trained on sensor data
- ✅ Comprehensive learning materials

**Ready to dive deeper?**

1. **Customize**: Modify Terraform to add new services
2. **Experiment**: Change ML algorithms, add features
3. **Interview Prep**: Study [interview guide](docs/interview-prep/comprehensive-guide.md)
4. **Portfolio**: Deploy publicly, add to resume
5. **Contribute**: Improve this project, help others

**Good luck with your learning journey! 🚀**

---

## 📝 Cleanup (When Done)

To avoid ongoing charges:

```bash
# Destroy all infrastructure
cd terraform/environments/dev
terraform destroy

# Confirm by typing 'yes'

# Also delete Terraform state storage (optional)
az group delete --name rg-terraform-state --yes
```

**This deletes everything**. Make sure to save any data you need first!

---

**Questions?** Create an issue or discussion on GitHub!
