# Design Patterns in the Agricultural MLOps Platform

This document explains all design patterns used in the project, where they're implemented, and why they matter.

## Table of Contents

1. [Platform Engineering Patterns](#platform-engineering-patterns)
2. [MLOps Patterns](#mlops-patterns)
3. [Infrastructure Patterns](#infrastructure-patterns)
4. [Application Patterns](#application-patterns)
5. [Data Patterns](#data-patterns)

---

## Platform Engineering Patterns

### 1. Golden Path Pattern

**What it is:** A curated, paved path that provides the best developer experience for common tasks.

**Where:** `backstage/templates/ml-model-template/`

**Implementation:**
```yaml
# backstage/templates/ml-model-template/template.yaml
apiVersion: scaffolder.backstage.io/v1beta3
kind: Template
metadata:
  name: ml-model-template
  title: ML Model Template
spec:
  steps:
    - id: fetch-base
      name: Fetch Base Template
      action: fetch:template
      input:
        url: ./skeleton
```

**Benefits:**
- ✅ Faster onboarding for new team members
- ✅ Consistency across projects
- ✅ Best practices built-in (security, monitoring, testing)
- ✅ Reduced decision fatigue

**Why it matters for interviews:**
"Golden Paths are central to platform engineering. They show you understand developer experience and can reduce time-to-production from weeks to hours."

---

### 2. Self-Service Platform Pattern

**What it is:** Platform that enables developers to provision and manage resources independently.

**Where:** Entire Backstage setup

**Implementation:**
```yaml
# backstage/app-config.yaml
scaffolder:
  defaultAuthor:
    name: Platform Team

catalog:
  providers:
    # Auto-discovery of services
```

**Components:**
1. **Service Catalog** - What's available
2. **Software Templates** - How to create
3. **Documentation** - How to use
4. **APIs** - How to interact

**Benefits:**
- ✅ Reduces ops team bottlenecks
- ✅ Faster delivery cycles
- ✅ Developer autonomy
- ✅ Standardization without friction

**Interview Tip:**
"Self-service platforms are the future of DevOps. Instead of tickets and waiting, developers can provision what they need immediately while maintaining governance."

---

### 3. App of Apps Pattern

**What it is:** Hierarchical application management where one application manages other applications.

**Where:** `gitops/app-of-apps/platform.yaml`

**Implementation:**
```yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
metadata:
  name: platform
spec:
  source:
    path: gitops/applications  # Contains all sub-applications
  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

**Architecture:**
```
Root App (platform)
├── Application: agri-mlops
├── Application: monitoring
├── Application: logging
└── Application: security
```

**Benefits:**
- ✅ Manage complex systems as single unit
- ✅ Consistent deployment across environments
- ✅ Easy disaster recovery (deploy one app, get everything)
- ✅ Clear dependency management

**Real-world value:**
"Used by companies like Lyft, Spotify, and Adobe for managing hundreds of microservices."

---

## MLOps Patterns

### 4. Model Registry Pattern

**What it is:** Centralized repository for ML models with versioning and metadata.

**Where:** `mlops/models/crop_yield_predictor.py`

**Implementation:**
```python
with mlflow.start_run() as run:
    # Training code...

    # Register model
    mlflow.sklearn.log_model(
        model,
        "model",
        registered_model_name="crop-yield-predictor"
    )
```

**Model Lifecycle:**
```
Trained → Staging → Production → Archived
```

**Metadata Tracked:**
- Parameters used
- Metrics achieved
- Training data version
- Code version
- Docker image
- Deployment timestamp

**Benefits:**
- ✅ Model versioning and lineage
- ✅ Easy rollback to previous versions
- ✅ Reproducibility
- ✅ Compliance and auditability

**Interview Story:**
"The Model Registry prevents 'model zoo' chaos. You can track exactly which model is in production, who trained it, and what data it used."

---

### 5. Experiment Tracking Pattern

**What it is:** Systematic logging of ML experiments with parameters, metrics, and artifacts.

**Where:** `mlops/models/crop_yield_predictor.py`

**Implementation:**
```python
with mlflow.start_run() as run:
    # Log hyperparameters
    mlflow.log_params({
        'max_depth': 6,
        'learning_rate': 0.1,
        'n_estimators': 100
    })

    # Log metrics
    mlflow.log_metric("test_rmse", rmse)
    mlflow.log_metric("test_r2", r2)

    # Log artifacts
    mlflow.log_artifact('feature_importance.png')
```

**Tracked Information:**
| Category | Examples |
|----------|----------|
| Parameters | Learning rate, batch size, architecture |
| Metrics | RMSE, R², accuracy, precision |
| Artifacts | Model files, plots, datasets |
| Code | Git commit hash, dependencies |
| System | Hardware, runtime, environment |

**Benefits:**
- ✅ Compare experiments easily
- ✅ Reproduce results
- ✅ Share findings with team
- ✅ Track model performance over time

---

### 6. Feature Store Pattern

**What it is:** Centralized repository for ML features, ensuring consistency between training and serving.

**Where:** `terraform/modules/storage/main.tf` (features container)

**Implementation:**
```hcl
resource "azurerm_storage_container" "features" {
  name                  = "features"
  storage_account_name  = azurerm_storage_account.main.name
}
```

**Architecture:**
```
Data Sources → Feature Engineering → Feature Store
                                          ↓
                          ┌──────────────┴──────────────┐
                          ↓                              ↓
                    Training Pipeline            Serving Pipeline
```

**Benefits:**
- ✅ **Consistency:** Same features for training and serving
- ✅ **Reusability:** Share features across models
- ✅ **Performance:** Pre-computed features
- ✅ **Governance:** Feature definitions as code

**Training vs Serving Skew:**
Without feature store:
```python
# Training
feature_x = complex_calculation(raw_data)

# Serving (6 months later, code drifted)
feature_x = slightly_different_calculation(raw_data)
# Model performs poorly! 📉
```

With feature store:
```python
# Both use same feature definition
feature_x = feature_store.get("feature_x", entity_id)
```

---

### 7. Model Serving Pattern

**What it is:** Exposing ML models as REST APIs with production-grade features.

**Where:** `mlops/models/model_server.py`

**Implementation:**
```python
@app.post("/predict", response_model=PredictionResponse)
async def predict(request: PredictionRequest):
    # Input validation
    # Feature preparation
    prediction = model_server.predict(features)
    # Output formatting
    return PredictionResponse(prediction=prediction)
```

**Production Features:**

1. **Health Checks:**
```python
@app.get("/health")
async def health_check():
    if model_server.model is None:
        raise HTTPException(status_code=503)
    return {"status": "healthy"}
```

2. **Metrics:**
```python
PREDICTION_LATENCY = Histogram(
    'model_prediction_latency_seconds'
)
```

3. **Batch Predictions:**
```python
@app.post("/batch-predict")
async def batch_predict(requests: List[PredictionRequest]):
    # More efficient than individual calls
```

4. **Hot Reload:**
```python
@app.post("/reload-model")
async def reload_model():
    model_server.load_model()  # Zero downtime update
```

**Benefits:**
- ✅ Standardized interface
- ✅ Easy integration
- ✅ Scalability
- ✅ Observability

---

## Infrastructure Patterns

### 8. Infrastructure as Code (IaC) Pattern

**What it is:** Managing infrastructure through code rather than manual processes.

**Where:** `terraform/` directory

**Implementation:**
```hcl
# terraform/modules/aks/main.tf
resource "azurerm_kubernetes_cluster" "main" {
  name                = "aks-${var.project_name}-${var.environment}"
  location            = var.location
  resource_group_name = var.resource_group_name

  default_node_pool {
    name       = "system"
    node_count = var.node_count
    vm_size    = var.node_size
  }
}
```

**Benefits:**

| Aspect | Manual | IaC |
|--------|--------|-----|
| Reproducibility | ❌ Varies | ✅ Identical |
| Version Control | ❌ No | ✅ Yes |
| Documentation | ❌ Outdated | ✅ Self-documenting |
| Testing | ❌ Hard | ✅ Automated |
| Rollback | ❌ Manual | ✅ Git revert |

**Module Pattern:**
```
terraform/
├── modules/           # Reusable components
│   ├── aks/
│   ├── acr/
│   └── networking/
└── environments/      # Environment-specific configs
    ├── dev/
    ├── staging/
    └── prod/
```

**Why it matters:**
"IaC is foundational to modern infrastructure. It enables treating infrastructure changes like code changes - with reviews, tests, and automation."

---

### 9. GitOps Pattern

**What it is:** Using Git as the single source of truth for declarative infrastructure and applications.

**Where:** `gitops/applications/`

**Implementation:**
```yaml
# gitops/applications/agri-mlops-app.yaml
apiVersion: argoproj.io/v1alpha1
kind: Application
spec:
  source:
    repoURL: https://github.com/YOUR_ORG/Akahige86.git
    path: k8s/overlays/dev

  syncPolicy:
    automated:
      prune: true
      selfHeal: true
```

**Flow:**
```
Developer → Git Commit → ArgoCD Detects Change →
Compares Desired State (Git) vs Actual State (Cluster) →
Applies Changes → Health Checks → Done
```

**Principles:**

1. **Declarative:** Desired state in Git
```yaml
# What we want, not how to get there
replicas: 3
```

2. **Versioned & Immutable:**
```bash
git log  # Complete audit trail
git revert  # Easy rollback
```

3. **Pulled Automatically:**
ArgoCD constantly checks Git and syncs

4. **Continuously Reconciled:**
If someone manually changes cluster, ArgoCD reverts it

**Benefits:**
- ✅ **Disaster Recovery:** Git is backup
- ✅ **Audit Trail:** Who changed what, when
- ✅ **Rollback:** Simple git revert
- ✅ **Security:** No direct cluster access needed

**Interview Gold:**
"GitOps inverts the typical CI/CD model. Instead of CI pushing to environments, environments pull from Git. This provides better security, auditability, and disaster recovery."

---

### 10. Secrets Management Pattern

**What it is:** Secure handling of sensitive configuration data.

**Where:** `terraform/modules/keyvault/`, Kubernetes External Secrets

**Implementation:**

**Storage:**
```hcl
# terraform/modules/keyvault/main.tf
resource "azurerm_key_vault" "main" {
  name                = "kv-${var.project_name}-${var.environment}"
  purge_protection_enabled = true
  soft_delete_retention_days = 7
}

resource "azurerm_key_vault_secret" "api_key" {
  name         = "openai-api-key"
  value        = var.api_key
  key_vault_id = azurerm_key_vault.main.id
}
```

**Usage in Kubernetes:**
```yaml
# k8s/base/model-server-deployment.yaml
env:
  - name: AZURE_OPENAI_API_KEY
    valueFrom:
      secretKeyRef:
        name: azure-keyvault-secret
        key: openai-api-key
```

**Best Practices:**

1. ✅ **Never in code:**
```python
# BAD
api_key = "sk-abc123..."

# GOOD
api_key = os.getenv("API_KEY")
```

2. ✅ **Rotation:**
```hcl
rotation_policy {
  expire_after = "P90D"  # Rotate every 90 days
}
```

3. ✅ **Access Control:**
```hcl
access_policy {
  object_id = azurerm_kubernetes_cluster.main.identity
  secret_permissions = ["Get", "List"]  # Least privilege
}
```

4. ✅ **Encryption:**
All secrets encrypted at rest and in transit

---

## Application Patterns

### 11. Sidecar Pattern

**What it is:** Deploy helper container alongside main application container.

**Where:** Istio service mesh injection

**Implementation:**
```yaml
# k8s/base/namespace.yaml
metadata:
  labels:
    istio-injection: enabled  # Auto-inject sidecar
```

**Sidecar Functions:**

```
┌─────────────────────────┐
│   Pod                    │
│  ┌──────────┐            │
│  │   App    │            │
│  │Container │            │
│  └────┬─────┘            │
│       │                  │
│  ┌────┴─────┐            │
│  │  Istio   │ ← Sidecar │
│  │  Proxy   │            │
│  └──────────┘            │
└─────────────────────────┘
```

**Capabilities Added:**
- Traffic routing
- Load balancing
- TLS encryption
- Metrics collection
- Distributed tracing
- Circuit breaking

**Benefits:**
- ✅ **Separation of Concerns:** App doesn't handle routing/security
- ✅ **Consistency:** Same sidecar across all services
- ✅ **Upgradeable:** Update sidecar without touching app

**Example Use Case:**
```yaml
# Automatic retries via Istio sidecar
apiVersion: networking.istio.io/v1alpha3
kind: VirtualService
spec:
  retries:
    attempts: 3
    perTryTimeout: 2s
```

---

### 12. Circuit Breaker Pattern

**What it is:** Prevent cascading failures by stopping requests to failing services.

**Where:** Istio configuration

**Implementation:**
```yaml
# k8s/istio/destination-rule.yaml
apiVersion: networking.istio.io/v1alpha3
kind: DestinationRule
metadata:
  name: model-server-circuit-breaker
spec:
  host: model-server
  trafficPolicy:
    connectionPool:
      tcp:
        maxConnections: 100
      http:
        http1MaxPendingRequests: 50
        maxRequestsPerConnection: 2

    outlierDetection:
      consecutiveErrors: 5
      interval: 30s
      baseEjectionTime: 30s
      maxEjectionPercent: 50
```

**States:**

```
┌─────────┐  Failures exceed threshold  ┌─────────┐
│ CLOSED  │ ────────────────────────────→│  OPEN   │
│(Normal) │                              │(Blocked)│
└────┬────┘                              └────┬────┘
     ↑                                        │
     │    ┌───────────────────────────────────┘
     │    │ After timeout
     │    ↓
     │  ┌──────────┐  Success  ┌──────────────┐
     └──│HALF-OPEN │←──────────│ Test request │
        └──────────┘           └──────────────┘
```

**Benefits:**
- ✅ Prevents cascading failures
- ✅ Fast failure (no waiting for timeout)
- ✅ Automatic recovery
- ✅ System stability

**Real Example:**
```
Model server overloaded
→ Circuit breaker opens
→ Requests fail fast (return cached predictions)
→ System recovers
→ Circuit breaker closes
```

---

### 13. Health Check Pattern

**What it is:** Endpoints that report service health status.

**Where:** `mlops/models/model_server.py`

**Implementation:**
```python
@app.get("/health")
async def health_check():
    """Liveness probe - is service alive?"""
    if model_server.model is None:
        raise HTTPException(status_code=503)
    return {"status": "healthy"}

@app.get("/ready")
async def readiness_check():
    """Readiness probe - can service handle traffic?"""
    return {
        "ready": model_server.model is not None,
        "dependencies": check_dependencies()
    }
```

**Kubernetes Integration:**
```yaml
livenessProbe:
  httpGet:
    path: /health
  initialDelaySeconds: 30
  periodSeconds: 10

readinessProbe:
  httpGet:
    path: /ready
  initialDelaySeconds: 10
  periodSeconds: 5
```

**Difference:**

| Probe | Purpose | Action on Failure |
|-------|---------|-------------------|
| Liveness | Is it alive? | Restart pod |
| Readiness | Can it serve? | Remove from load balancer |

**Benefits:**
- ✅ Automatic recovery from crashes
- ✅ No traffic to unhealthy pods
- ✅ Graceful deployments
- ✅ Better uptime

---

## Data Patterns

### 14. Lambda Architecture Pattern

**What it is:** Data processing architecture with batch and speed layers.

**Where:** `data/scripts/data_ingestion.py`

**Architecture:**
```
         Data Sources
              │
      ┌───────┴───────┐
      ↓               ↓
┌──────────┐    ┌──────────┐
│  Batch   │    │  Speed   │
│  Layer   │    │  Layer   │
│ (hours)  │    │ (seconds)│
└────┬─────┘    └────┬─────┘
     │               │
     └───────┬───────┘
             ↓
       ┌──────────┐
       │ Serving  │
       │  Layer   │
       └──────────┘
```

**Implementation:**

**Batch Layer:**
```python
# data/scripts/data_ingestion.py
def run_ingestion_pipeline():
    # Process historical data
    weather_df = self.fetch_weather_data(start_date, end_date)

    # Upload to Data Lake
    self.upload_to_blob(weather_df, "raw-data/weather/...")
```

**Speed Layer (future enhancement):**
```python
# Real-time processing with Azure Stream Analytics
def process_realtime_data(stream):
    # Process incoming sensor data
    # Update predictions in real-time
```

**Benefits:**
- ✅ Comprehensive view (historical + real-time)
- ✅ Fault-tolerant
- ✅ Scalable
- ✅ Flexible queries

---

### 15. Data Versioning Pattern

**What it is:** Version control for datasets, similar to Git for code.

**Where:** DVC integration with Azure Blob Storage

**Implementation:**
```bash
# Track large datasets
dvc add data/raw/crop_data.csv

# Generates .dvc file (tracked in Git)
# Actual data in blob storage

# Version data alongside code
git add data/raw/crop_data.csv.dvc
git commit -m "Update crop dataset v2.0"
git tag data-v2.0
```

**Benefits:**

| Challenge | Without Versioning | With Versioning |
|-----------|-------------------|-----------------|
| Reproducibility | ❌ "Which data?" | ✅ Exact version |
| Storage | ❌ Multiple copies | ✅ Deduplicated |
| Collaboration | ❌ Email files | ✅ Pull/push |
| Rollback | ❌ Manual | ✅ `dvc checkout` |

**MLflow Integration:**
```python
with mlflow.start_run():
    # Track data version
    mlflow.log_param("data_version", "v2.0")
    mlflow.log_param("data_dvc_hash", "a1b2c3...")
```

---

## Anti-Patterns to Avoid

### ❌ Manual Deployments
**Instead:** Use GitOps (ArgoCD)

### ❌ Secrets in Code
**Instead:** Use Azure Key Vault

### ❌ Monolithic Applications
**Instead:** Microservices architecture

### ❌ No Monitoring
**Instead:** Prometheus + Grafana

### ❌ Testing in Production
**Instead:** Multi-environment setup (dev/staging/prod)

---

## Pattern Selection Guide

### For Platform Engineering:
- Start with Self-Service Platform
- Add Golden Paths for common tasks
- Implement App of Apps for complexity

### For MLOps:
- Model Registry for all models
- Feature Store for consistency
- Experiment Tracking for reproducibility

### For Infrastructure:
- IaC for all resources
- GitOps for deployments
- Secrets Management for security

### For Applications:
- Health Checks for reliability
- Circuit Breakers for resilience
- Sidecar for cross-cutting concerns

---

## Interview Tips

### When discussing patterns:

1. **Name the pattern**
   "We use the Circuit Breaker pattern..."

2. **Explain the problem it solves**
   "...to prevent cascading failures when services are slow..."

3. **Show the implementation**
   "...implemented via Istio DestinationRules with outlier detection..."

4. **Quantify the impact**
   "...reducing P99 latency by 40% and improving uptime to 99.95%"

### Common Questions:

**Q: "What design patterns have you used?"**
A: Choose 3-5 patterns from this document, explain thoroughly.

**Q: "How do you ensure consistency in a distributed system?"**
A: Feature Store, Model Registry, GitOps patterns.

**Q: "How do you handle failures?"**
A: Circuit Breaker, Health Checks, Auto-scaling patterns.

---

## Further Reading

- [12-Factor App](https://12factor.net/)
- [Cloud Design Patterns](https://docs.microsoft.com/en-us/azure/architecture/patterns/)
- [ML Design Patterns Book](https://www.oreilly.com/library/view/machine-learning-design/9781098115777/)
- [GitOps Principles](https://opengitops.dev/)

This patterns document serves as both implementation reference and interview preparation material. Understanding these patterns shows architectural maturity and production experience.
