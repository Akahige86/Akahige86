# MLOps Pipeline Guide

Complete guide to the ML pipeline in the Agricultural MLOps Platform.

## Pipeline Overview

```
┌──────────────┐
│ Data Sources │ (Weather API, Soil Sensors, Historical Records)
└──────┬───────┘
       │
       ↓
┌──────────────────┐
│ Data Ingestion   │ (Azure Functions, Batch Jobs)
│ data_ingestion.py│
└──────┬───────────┘
       │
       ↓
┌──────────────────┐
│ Data Storage     │ (Azure Data Lake Gen2)
│ Raw Layer        │
└──────┬───────────┘
       │
       ↓
┌──────────────────────┐
│ Data Preprocessing   │ (Databricks/Spark)
│ Feature Engineering  │
└──────┬───────────────┘
       │
       ↓
┌──────────────────┐
│ Feature Store    │ (Consistency across train/serve)
└──────┬───────────┘
       │
       ↓
┌──────────────────────────┐
│ Model Training           │ (Azure ML / Local)
│ crop_yield_predictor.py  │
│ - XGBoost Regressor      │
│ - Hyperparameter Tuning  │
└──────┬───────────────────┘
       │
       ↓
┌──────────────────┐
│ Experiment       │ (MLflow)
│ Tracking         │ - Parameters
│                  │ - Metrics
│                  │ - Artifacts
└──────┬───────────┘
       │
       ↓
┌──────────────────┐
│ Model Registry   │ (MLflow Model Registry)
│                  │ Stages: None → Staging → Production
└──────┬───────────┘
       │
       ↓
┌──────────────────────┐
│ Model Deployment     │ (Kubernetes + ArgoCD)
│ model_server.py      │
│ - FastAPI            │
│ - Auto-scaling       │
└──────┬───────────────┘
       │
       ↓
┌──────────────────────────┐
│ Production Serving       │
│ - REST API               │
│ - Health Checks          │
│ - Metrics Collection     │
└──────┬───────────────────┘
       │
       ↓
┌──────────────────────────┐
│ Monitoring & Alerting    │ (Prometheus + Grafana)
│ - Latency                │
│ - Throughput             │
│ - Error Rate             │
│ - Model Drift            │
└──────────────────────────┘
```

## Step 1: Data Ingestion

### Running Data Ingestion

```bash
cd data/scripts

# Set environment variables
export AZURE_STORAGE_ACCOUNT="stagrimlopsdev"
export AZURE_STORAGE_CONNECTION_STRING="your-connection-string"

# Run ingestion
python data_ingestion.py
```

### What it does:

1. **Fetches data from multiple sources:**
   ```python
   weather_df = fetch_weather_data(location, start_date, end_date)
   soil_df = fetch_soil_data(location)
   crop_df = fetch_crop_data(location, crop_type)
   ```

2. **Uploads to Azure Blob Storage:**
   ```python
   self.upload_to_blob(weather_df, "weather/Iowa/weather_20240101.csv")
   ```

3. **Creates training dataset:**
   ```python
   combined_data = create_training_dataset(weather_df, soil_df, crop_df)
   ```

### Data Schema

**Weather Data:**
```python
{
    'date': datetime,
    'temp_min': float,      # °C
    'temp_max': float,      # °C
    'temp_avg': float,      # °C
    'rainfall': float,      # mm
    'humidity': float,      # %
    'wind_speed': float     # m/s
}
```

**Soil Data:**
```python
{
    'soil_ph': float,       # 5.5-7.5
    'nitrogen': float,      # ppm
    'phosphorus': float,    # ppm
    'potassium': float,     # ppm
    'soil_moisture': float, # %
    'organic_matter': float # %
}
```

## Step 2: Model Training

### Local Training

```bash
cd mlops/models

# Install dependencies
pip install -r requirements.txt

# Set MLflow tracking URI
export MLFLOW_TRACKING_URI="http://localhost:5000"

# Run training
python crop_yield_predictor.py
```

### Training Process

```python
class CropYieldPredictor:
    def train(self, df, params=None):
        # 1. Prepare data
        X_train, X_test, y_train, y_test = self.prepare_data(df)

        # 2. Start MLflow run
        with mlflow.start_run() as run:
            # 3. Log parameters
            mlflow.log_params(params)

            # 4. Train model
            self.model = xgb.XGBRegressor(**params)
            self.model.fit(X_train, y_train)

            # 5. Evaluate
            predictions = self.model.predict(X_test)
            rmse = np.sqrt(mean_squared_error(y_test, predictions))

            # 6. Log metrics
            mlflow.log_metric("test_rmse", rmse)

            # 7. Log model
            mlflow.sklearn.log_model(self.model, "model")
```

### Hyperparameter Tuning

```python
from sklearn.model_selection import GridSearchCV

param_grid = {
    'max_depth': [3, 5, 7],
    'learning_rate': [0.01, 0.1, 0.3],
    'n_estimators': [50, 100, 200]
}

grid_search = GridSearchCV(
    xgb.XGBRegressor(),
    param_grid,
    cv=5,
    scoring='neg_mean_squared_error'
)

grid_search.fit(X_train, y_train)
best_params = grid_search.best_params_
```

## Step 3: Experiment Tracking with MLflow

### Viewing Experiments

```bash
# Start MLflow UI (local)
mlflow ui --host 0.0.0.0 --port 5000

# Or port-forward from Kubernetes
kubectl port-forward -n agri-mlops svc/mlflow 5000:5000
```

Access at: http://localhost:5000

### Experiment Structure

```
Experiments
└── crop-yield-prediction
    ├── Run 1 (2024-01-15 10:30)
    │   ├── Parameters
    │   │   ├── max_depth: 6
    │   │   ├── learning_rate: 0.1
    │   │   └── n_estimators: 100
    │   ├── Metrics
    │   │   ├── test_rmse: 245.3
    │   │   ├── test_r2: 0.87
    │   │   └── test_mae: 189.2
    │   └── Artifacts
    │       ├── model/
    │       ├── scaler.pkl
    │       └── feature_importance.json
    ├── Run 2 (2024-01-15 14:20)
    └── Run 3 (2024-01-16 09:15)
```

### Comparing Experiments

```python
import mlflow

# Search runs
runs = mlflow.search_runs(
    experiment_names=["crop-yield-prediction"],
    filter_string="metrics.test_rmse < 250",
    order_by=["metrics.test_r2 DESC"]
)

print(runs[['run_id', 'metrics.test_rmse', 'metrics.test_r2']])
```

## Step 4: Model Registry

### Registering Models

#### Via Python:
```python
import mlflow

# Register model from run
mlflow.register_model(
    model_uri=f"runs:/{run_id}/model",
    name="crop-yield-predictor"
)

# Or during training
mlflow.sklearn.log_model(
    model,
    "model",
    registered_model_name="crop-yield-predictor"
)
```

#### Via MLflow UI:
1. Go to MLflow UI
2. Select the best run
3. Click "Register Model"
4. Choose name: "crop-yield-predictor"

### Model Lifecycle

```
┌────────────┐
│   None     │ (Newly registered)
└─────┬──────┘
      │
      ↓
┌────────────┐
│  Staging   │ (Testing in staging environment)
└─────┬──────┘
      │
      ↓
┌────────────┐
│ Production │ (Serving live traffic)
└─────┬──────┘
      │
      ↓
┌────────────┐
│  Archived  │ (Deprecated)
└────────────┘
```

### Transitioning Stages

```python
from mlflow.tracking import MlflowClient

client = MlflowClient()

# Promote to staging
client.transition_model_version_stage(
    name="crop-yield-predictor",
    version=3,
    stage="Staging"
)

# After testing, promote to production
client.transition_model_version_stage(
    name="crop-yield-predictor",
    version=3,
    stage="Production"
)
```

## Step 5: Model Deployment

### Building Docker Image

```bash
cd mlops/models

# Build image
docker build -t model-server:v1.0.0 .

# Test locally
docker run -p 8000:8000 \
  -e MLFLOW_TRACKING_URI=http://mlflow:5000 \
  model-server:v1.0.0

# Test endpoint
curl http://localhost:8000/health
```

### Pushing to Azure Container Registry

```bash
# Login
az acr login --name acragrimlopsdev

# Tag
docker tag model-server:v1.0.0 acragrimlopsdev.azurecr.io/model-server:v1.0.0

# Push
docker push acragrimlopsdev.azurecr.io/model-server:v1.0.0
```

### Deploying to Kubernetes

#### Manual deployment:
```bash
kubectl apply -k k8s/overlays/dev
```

#### GitOps deployment (recommended):
```bash
# 1. Update image tag in Git
cd k8s/overlays/dev
kustomize edit set image model-server=acragrimlopsdev.azurecr.io/model-server:v1.0.0

# 2. Commit and push
git add kustomization.yaml
git commit -m "Deploy model server v1.0.0"
git push

# 3. ArgoCD automatically syncs (if auto-sync enabled)
# Or manually sync:
argocd app sync agri-mlops
```

## Step 6: Model Serving

### API Endpoints

#### Health Check:
```bash
curl http://localhost:8000/health
```

Response:
```json
{
  "status": "healthy",
  "timestamp": "2024-01-15T10:30:00Z",
  "model_loaded": true,
  "model_version": "3"
}
```

#### Make Prediction:
```bash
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

Response:
```json
{
  "prediction": 4235.6,
  "model_version": "3",
  "prediction_id": "pred_1705315800000",
  "timestamp": "2024-01-15T10:30:00Z"
}
```

#### Batch Prediction:
```bash
curl -X POST http://localhost:8000/batch-predict \
  -H "Content-Type: application/json" \
  -d '[
    {
      "temp_min": 15.0,
      ...
    },
    {
      "temp_min": 16.0,
      ...
    }
  ]'
```

### Model Reloading (Zero Downtime)

```bash
curl -X POST http://localhost:8000/reload-model
```

## Step 7: Monitoring

### Key Metrics

#### Latency:
```promql
# P95 latency
histogram_quantile(0.95,
  rate(model_prediction_latency_seconds_bucket[5m])
)
```

#### Throughput:
```promql
# Predictions per second
rate(model_predictions_total[5m])
```

#### Error Rate:
```promql
# Errors per second
rate(model_prediction_errors_total[5m])
```

### Grafana Dashboards

Access: `kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80`

Dashboards:
- ML Model Performance
- Kubernetes Resources
- Application Metrics

### Alerts

Configured in `monitoring/prometheus/values.yaml`:

```yaml
- alert: HighModelLatency
  expr: histogram_quantile(0.95, rate(model_prediction_latency_seconds_bucket[5m])) > 2
  for: 5m
  annotations:
    summary: "P95 latency exceeds 2 seconds"

- alert: HighErrorRate
  expr: rate(model_prediction_errors_total[5m]) > 0.1
  annotations:
    summary: "Error rate exceeds 10%"
```

## Common Tasks

### Retrain Model

```bash
# 1. Get latest data
python data/scripts/data_ingestion.py

# 2. Train new model
python mlops/models/crop_yield_predictor.py

# 3. Evaluate in MLflow UI
# 4. Promote to Staging
# 5. Test in staging environment
# 6. Promote to Production
```

### Rollback Model

```python
# Demote current production model
client.transition_model_version_stage(
    name="crop-yield-predictor",
    version=3,  # Current production
    stage="Archived"
)

# Promote previous version
client.transition_model_version_stage(
    name="crop-yield-predictor",
    version=2,  # Previous version
    stage="Production"
)

# Reload model in server
curl -X POST http://model-server/reload-model
```

### A/B Testing

Deploy two versions:
```yaml
# k8s/overlays/dev/ab-test-deployment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: model-server-v1
spec:
  replicas: 2
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: model-server-v2
spec:
  replicas: 1
---
# Istio routes 67% to v1, 33% to v2
apiVersion: networking.istio.io/v1alpha3
kind: VirtualService
spec:
  http:
  - route:
    - destination:
        host: model-server-v1
      weight: 67
    - destination:
        host: model-server-v2
      weight: 33
```

## Troubleshooting

### Model not loading

**Check logs:**
```bash
kubectl logs -n agri-mlops deployment/model-server
```

**Common issues:**
- MLflow server unreachable
- Model not in registry
- Incorrect model version

**Solution:**
```bash
# Verify MLflow
kubectl port-forward -n agri-mlops svc/mlflow 5000:5000

# Check model exists
mlflow models list --name crop-yield-predictor
```

### High prediction latency

**Check metrics:**
```bash
kubectl top pods -n agri-mlops
```

**Solutions:**
- Increase replicas
- Add resource limits
- Enable caching
- Use batch predictions

### Model drift detected

**Steps:**
1. Analyze recent predictions
2. Check feature distributions
3. Investigate data source changes
4. Retrain with recent data

## Best Practices

1. ✅ **Version Everything**
   - Code (Git)
   - Data (DVC)
   - Models (MLflow)
   - Infrastructure (Terraform)

2. ✅ **Automate Training**
   - Scheduled retraining
   - Triggered by data drift
   - Continuous validation

3. ✅ **Monitor Continuously**
   - Model performance
   - Data quality
   - System health

4. ✅ **Test Before Production**
   - Staging environment
   - A/B testing
   - Canary deployments

5. ✅ **Document Everything**
   - Model cards
   - Feature definitions
   - Deployment procedures

## Next Steps

- Review [Monitoring Guide](../08-observability/monitoring-setup.md)
- Explore [LLM Integration](../06-llm-integration/azure-openai.md)
- Practice [Interview Questions](../09-interview-prep/common-questions.md)
