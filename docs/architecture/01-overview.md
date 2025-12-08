# Architecture Overview

## Table of Contents
- [Introduction](#introduction)
- [Business Context](#business-context)
- [Architecture Principles](#architecture-principles)
- [System Components](#system-components)
- [Design Decisions](#design-decisions)
- [Non-Functional Requirements](#non-functional-requirements)

---

## Introduction

This document provides a comprehensive overview of the Smart Manufacturing Predictive Maintenance Platform architecture. This platform demonstrates how modern Azure IoT, data engineering, and MLOps practices work together to solve real-world manufacturing problems.

### What Problem Are We Solving?

Manufacturing equipment failures cause significant financial impact:
- **Unplanned Downtime**: $260,000/hour for automotive manufacturers
- **Emergency Repairs**: 3-5x more expensive than planned maintenance
- **Production Loss**: Missed delivery deadlines, customer dissatisfaction
- **Safety Risks**: Equipment failures can endanger workers

**Traditional Approach** (Reactive Maintenance):
```
Equipment → Failure → Emergency Repair → Resume Production
           ↑
         $$$$$
```

**Our Approach** (Predictive Maintenance):
```
Sensors → Data → ML Model → Prediction → Scheduled Maintenance
                                    ↑
                                  Savings
```

---

## Business Context

### Use Case: Manufacturing Plant Operations

**Scenario**: A manufacturing plant with 500 pieces of equipment:
- Pumps
- Motors
- Compressors
- Conveyors
- CNC machines

Each piece of equipment has sensors measuring:
- **Temperature**: Overheating indicates bearing wear
- **Vibration**: Abnormal patterns suggest mechanical issues
- **Pressure**: Changes indicate blockages or leaks
- **RPM**: Speed variations show motor problems
- **Power Consumption**: Spikes indicate inefficiency

### Value Proposition

| Metric | Before | After | Improvement |
|--------|--------|-------|-------------|
| Unplanned Downtime | 5% | 1% | 80% reduction |
| Maintenance Costs | $1M/year | $600k/year | 40% savings |
| Equipment Lifespan | 10 years | 13 years | 30% increase |
| Safety Incidents | 12/year | 3/year | 75% reduction |

**ROI**: Platform costs $200k/year, saves $600k/year = **3x ROI**

---

## Architecture Principles

### 1. **Cloud-Native Design**
- Leverage managed services (reduce operational burden)
- Auto-scaling based on demand
- Pay-as-you-go pricing model

### 2. **Security by Default**
- Managed identities (no passwords in code)
- Private endpoints (no public internet exposure)
- Encryption at rest and in transit
- Zero Trust network model

### 3. **Observability First**
- Metrics, logs, and traces for all components
- Distributed tracing across services
- Automated alerting on anomalies
- Business KPI dashboards

### 4. **Infrastructure as Code**
- Terraform for all resources
- Version controlled
- Reproducible across environments
- Testable (Terratest)

### 5. **GitOps for Deployments**
- Git as single source of truth
- Declarative configurations
- Automated drift detection
- Audit trail for all changes

### 6. **Separation of Concerns**
- Loosely coupled components
- Event-driven architecture
- Microservices where appropriate
- Single Responsibility Principle

### 7. **Data Quality Focus**
- Validate at ingestion
- Medallion architecture (bronze/silver/gold)
- Data contracts between teams
- Automated data quality checks

### 8. **ML Model Governance**
- Model versioning and lineage
- A/B testing before production
- Continuous monitoring
- Automated rollback on degradation

---

## System Components

### Layer 1: Edge Layer (Data Collection)

**Components**:
- IoT Devices (sensors)
- Azure IoT Edge (optional, for edge computing)
- Local storage (for offline scenarios)

**Responsibilities**:
- Collect sensor telemetry
- Local filtering (reduce cloud egress)
- Edge ML inference (low latency)
- Offline operation (resilience)

**Technologies**:
- Azure IoT SDK (Python/C#)
- MQTT protocol
- Docker containers (IoT Edge modules)

**Why This Design?**:
- ✅ **Latency**: Edge processing enables sub-second responses
- ✅ **Cost**: Filtering at edge reduces cloud ingestion costs by 60%
- ✅ **Resilience**: Works even when cloud connectivity is lost
- ✅ **Bandwidth**: Aggregates data before sending to cloud

**Example**:
Instead of sending 100 sensor readings/second, send 1 aggregated value/second:
- Raw: 100 msgs/sec × 86400 sec/day × 500 devices = 4.3 billion msgs/day
- Filtered: 1 msg/sec × 86400 sec/day × 500 devices = 43 million msgs/day
- **Cost Savings**: 99% reduction in ingestion costs

---

### Layer 2: Ingestion Layer (Data Collection)

**Component**: Azure IoT Hub

**Responsibilities**:
- Device authentication and management
- Secure bi-directional communication
- Message routing based on content
- Device twin (configuration management)

**Key Features**:
```
Device → IoT Hub → Multiple Endpoints
  ↑                       ↓
  └── Direct Methods ←────┘
  └── Device Twin   ←────┘
```

**Message Routing Example**:
```hcl
Route 1: temperature > 80 → Critical Alerts Queue
Route 2: messageType = "telemetry" → Event Hub (all telemetry)
Route 3: messageType = "diagnostic" → Blob Storage (diagnostics)
```

**Why IoT Hub vs Event Hub?**

| Feature | IoT Hub | Event Hub |
|---------|---------|-----------|
| Device Management | ✅ Yes | ❌ No |
| Per-Device Identity | ✅ Yes | ❌ No |
| Command & Control | ✅ Yes | ❌ No |
| Device Twin | ✅ Yes | ❌ No |
| Cost | Higher | Lower |
| **Use Case** | IoT devices | Application events |

**Decision**: Use IoT Hub for device management, route to Event Hub for downstream processing

---

### Layer 3: Stream Processing Layer (Hot Path)

**Component**: Azure Stream Analytics

**Responsibilities**:
- Real-time anomaly detection
- Windowed aggregations
- CEP (Complex Event Processing)
- Immediate alerts

**Sample Query**:
```sql
-- Detect temperature anomalies using sliding windows
SELECT
    deviceId,
    AVG(temperature) AS avg_temp,
    STDEV(temperature) AS std_temp,
    System.Timestamp() AS window_end
INTO
    alert_output
FROM
    telemetry_input TIMESTAMP BY eventTime
GROUP BY
    deviceId,
    SlidingWindow(minute, 5)
HAVING
    AVG(temperature) > 80 OR STDEV(temperature) > 10
```

**Why Stream Analytics vs Databricks?**

| Criteria | Stream Analytics | Databricks |
|----------|------------------|------------|
| Latency | < 1 second | Seconds to minutes |
| Learning Curve | Easy (SQL) | Complex (Spark, Python) |
| Cost | Lower | Higher |
| Scalability | Auto | Manual tuning |
| Complex Logic | Limited | Unlimited |
| **Best For** | Simple transformations | Complex ML, joins |

**Decision**: Stream Analytics for real-time alerts, Databricks for complex ML feature engineering

---

### Layer 4: Data Lake Layer (Cold Path)

**Component**: Azure Data Lake Gen2

**Structure** (Medallion Architecture):
```
/bronze/
  └── raw/
      ├── 2024/01/15/device001/telemetry.parquet
      └── 2024/01/15/device002/telemetry.parquet

/silver/
  └── cleaned/
      ├── 2024/01/15/devices_cleaned.parquet
      └── (deduplicated, validated, typed)

/gold/
  └── aggregated/
      ├── features/
      │   └── device_features_daily.parquet
      └── business/
          └── equipment_health_scores.parquet
```

**Why Medallion Architecture?**

1. **Bronze (Raw)**: Immutable, audit trail, can replay
2. **Silver (Cleaned)**: Validated, deduplicated, ready for analysis
3. **Gold (Curated)**: Business-level aggregates, ML features

**Benefits**:
- ✅ Clear data quality stages
- ✅ Easy to debug (check each layer)
- ✅ Self-service analytics (gold layer)
- ✅ Compliance (retain raw data)

---

### Layer 5: ETL/ELT Layer

**Component**: Azure Data Factory

**Responsibilities**:
- Orchestrate data pipelines
- Bronze → Silver transformation
- Silver → Gold aggregation
- Trigger ML training pipelines

**Sample Pipeline**:
```
Trigger: Every 1 hour
  ↓
1. Copy: IoT Hub → Bronze (Parquet)
  ↓
2. Dataflow: Clean & Validate → Silver
  ↓
3. Dataflow: Aggregate Features → Gold
  ↓
4. Trigger: ML Training (if data drift detected)
```

**Why Data Factory vs Azure Synapse?**

| Feature | Data Factory | Synapse |
|---------|--------------|---------|
| ETL Focus | ✅ Best | ✅ Good |
| Analytics | ❌ No | ✅ SQL Pools |
| Cost | Lower | Higher |
| Learning | Easier | Complex |
| **Best For** | Pure ETL | ETL + Analytics |

**Decision**: Data Factory for ETL, Synapse if SQL analytics needed

---

### Layer 6: Machine Learning Layer

**Component**: Azure Machine Learning

**Responsibilities**:
- Model training (automated pipelines)
- Experiment tracking (MLflow)
- Model registry
- Model deployment (endpoints)
- Model monitoring (drift detection)

**ML Workflow**:
```
Data (Gold) → Training Pipeline → Model
                    ↓
                 MLflow (tracking)
                    ↓
              Model Registry
                    ↓
             A/B Testing (30% new, 70% old)
                    ↓
            Production Endpoint
                    ↓
            Monitor Performance
                    ↓
        If degraded → Retrain
```

**Model Types**:
1. **Anomaly Detection**: Isolation Forest, Autoencoder
2. **Time-Series Forecasting**: LSTM, Prophet, ARIMA
3. **Classification**: Random Forest, XGBoost (predict failure class)
4. **Regression**: Predict remaining useful life (RUL)

**Why Azure ML vs Custom (EC2/VMs)?**

| Feature | Azure ML | Custom |
|---------|----------|--------|
| Managed Compute | ✅ Auto-scaling | ❌ Manual |
| Experiment Tracking | ✅ Built-in | ❌ Setup MLflow |
| Model Registry | ✅ Built-in | ❌ Custom |
| Deployment | ✅ One-click | ❌ Complex |
| Monitoring | ✅ Built-in | ❌ Custom |
| **Cost** | Higher | Lower |

**Decision**: Azure ML for faster time-to-value, accept higher cost

---

### Layer 7: AI/LLM Layer

**Component**: Azure OpenAI

**Use Cases**:
1. **Natural Language Insights**:
   ```
   User: "Why did pump #42 fail?"
   AI: "Pump #42 showed temperature spikes (+20°C) and vibration
        increases (+30%) over 3 days, indicating bearing degradation."
   ```

2. **Anomaly Explanation**:
   ```python
   anomaly_data = get_device_telemetry(device_id, time_range)
   prompt = f"""
   Explain this anomaly in simple terms:
   {anomaly_data}

   Focus on:
   - What deviated from normal
   - Possible causes
   - Recommended actions
   """
   explanation = openai.ChatCompletion.create(
       model="gpt-4",
       messages=[{"role": "user", "content": prompt}]
   )
   ```

3. **Maintenance Recommendations**:
   - RAG (Retrieval-Augmented Generation) on maintenance manuals
   - Equipment-specific guidance

**Why Azure OpenAI vs OpenAI API?**

| Feature | Azure OpenAI | OpenAI API |
|---------|--------------|------------|
| Data Privacy | ✅ Your tenant | ❌ Shared |
| Compliance | ✅ GDPR, HIPAA | ❌ Limited |
| Integration | ✅ Azure services | ❌ Separate |
| SLA | ✅ Enterprise | ❌ Best effort |
| **Cost** | Similar | Similar |

**Decision**: Azure OpenAI for enterprise data privacy

---

### Layer 8: Application Layer

**Component**: Azure Kubernetes Service (AKS)

**Services Deployed**:
1. **API Gateway** (FastAPI)
   - REST endpoints
   - Authentication (Azure AD)
   - Rate limiting
   - Request validation

2. **Web Dashboard** (React)
   - Real-time device status
   - Prediction visualizations
   - Alert management

3. **Background Workers** (Celery)
   - Batch predictions
   - Report generation
   - Data exports

**Why Kubernetes?**

| Benefit | Description |
|---------|-------------|
| **Portability** | Run anywhere (Azure, AWS, on-prem) |
| **Scaling** | Horizontal pod autoscaling |
| **Rolling Updates** | Zero-downtime deployments |
| **Service Discovery** | Built-in DNS, load balancing |
| **Ecosystem** | Helm, Istio, monitoring tools |

**Why AKS vs Azure Container Apps?**

| Feature | AKS | Container Apps |
|---------|-----|----------------|
| Control | Full | Limited |
| Complexity | High | Low |
| Cost | Higher | Lower |
| K8s Native | ✅ Yes | ❌ Abstracted |
| **Best For** | Complex platforms | Simple apps |

**Decision**: AKS for learning K8s skills, Container Apps for simpler production

---

### Layer 9: Observability Layer

**Components**:
- Azure Monitor (metrics, logs)
- Application Insights (APM)
- Grafana (dashboards)
- Prometheus (metrics collection)

**What We Monitor**:

| Layer | Metrics | Why |
|-------|---------|-----|
| **Devices** | Connection status, telemetry rate | Detect offline devices |
| **IoT Hub** | Message count, throttling | Capacity planning |
| **Stream Analytics** | Watermark delay, errors | Processing health |
| **Data Lake** | Storage usage, costs | Cost control |
| **ML Models** | Prediction latency, accuracy | Model performance |
| **API** | Response time, error rate | User experience |

**Dashboards**:
1. **Operations Dashboard**: Real-time system health
2. **Business Dashboard**: Equipment health scores, cost savings
3. **ML Dashboard**: Model performance, drift metrics

---

## Design Decisions

### Decision 1: Lambda vs Kappa Architecture

**Options**:
- **Lambda**: Separate batch and stream processing
- **Kappa**: Only stream processing (reprocess from log)

**Decision**: Lambda Architecture

**Rationale**:
- ✅ Batch processing better for ML training (can replay, optimize)
- ✅ Stream processing for real-time alerts (low latency)
- ✅ Different storage optimizations (stream=hot, batch=cold)
- ❌ More complex to maintain (accepted trade-off)

---

### Decision 2: Terraform vs ARM Templates vs Bicep

**Options**:
- **ARM Templates**: Azure native (JSON)
- **Bicep**: Azure native (better syntax)
- **Terraform**: Multi-cloud (HCL)

**Decision**: Terraform

**Rationale**:
- ✅ Multi-cloud (learn once, use everywhere)
- ✅ Large ecosystem (modules, providers)
- ✅ State management (tracking)
- ✅ Better testing (Terratest)
- ❌ Less Azure-specific than Bicep (accepted)

**When to use Bicep**: If 100% Azure-only, no multi-cloud

---

### Decision 3: GitOps Tool (Flux vs ArgoCD)

**Decision**: Provide both options (user choice)

**Flux**:
- ✅ Lightweight
- ✅ Native Git integration
- ✅ Built into AKS
- ❌ Less UI

**ArgoCD**:
- ✅ Rich UI
- ✅ Multi-cluster management
- ✅ Better RBAC
- ❌ More complex setup

**Recommendation**: Flux for simplicity, ArgoCD for teams

---

### Decision 4: Monorepo vs Polyrepo

**Decision**: Monorepo

**Rationale**:
- ✅ Easier to learn (one place for everything)
- ✅ Atomic changes across components
- ✅ Simplified CI/CD
- ❌ Larger repo size (accepted)

**When to split**: When teams are independent and need autonomy

---

## Non-Functional Requirements

### Performance

| Metric | Target | Measurement |
|--------|--------|-------------|
| **Telemetry Ingestion** | 10k msgs/sec | IoT Hub metrics |
| **Alert Latency** | < 5 seconds | End-to-end trace |
| **API Response** | < 200ms (p95) | Application Insights |
| **Model Inference** | < 100ms | ML endpoint metrics |
| **Dashboard Load** | < 2 seconds | Browser timing |

### Scalability

| Resource | Initial | Target | Strategy |
|----------|---------|--------|----------|
| **Devices** | 1,000 | 100,000 | IoT Hub scale units |
| **Data Volume** | 1 GB/day | 1 TB/day | Auto-scaling, partitioning |
| **API QPS** | 100 | 10,000 | AKS horizontal scaling |
| **ML Training** | Daily | Hourly | Azure ML compute clusters |

### Availability

| Component | SLA | Strategy |
|-----------|-----|----------|
| **IoT Hub** | 99.9% | Azure managed |
| **API** | 99.5% | Multi-replica, health checks |
| **ML Endpoint** | 99% | Multi-instance deployment |
| **Overall** | 99% | Redundancy, circuit breakers |

### Security

| Requirement | Implementation |
|-------------|----------------|
| **Authentication** | Azure AD, device certificates |
| **Authorization** | RBAC, managed identities |
| **Encryption (transit)** | TLS 1.2+ |
| **Encryption (rest)** | Azure Storage encryption |
| **Network Isolation** | Private endpoints, VNet |
| **Secrets Management** | Azure Key Vault |
| **Audit Logging** | Azure Monitor, Log Analytics |

### Cost

**Monthly Estimate** (1000 devices, dev environment):

| Service | Cost |
|---------|------|
| IoT Hub (S1) | $25 |
| Event Hub (Standard) | $11 |
| Data Lake (100GB) | $2 |
| Stream Analytics (1 SU) | $81 |
| Data Factory (10 runs/day) | $5 |
| Azure ML (training 10hrs) | $20 |
| AKS (2 nodes, D2s_v3) | $140 |
| Azure OpenAI (100k tokens) | $2 |
| Monitoring | $10 |
| **Total** | **~$300/month** |

**Production (10k devices)**: ~$1,500-2,000/month

---

## Summary

This architecture demonstrates:

1. ✅ **End-to-end IoT platform**: Devices → Cloud → Insights
2. ✅ **Modern data engineering**: Lambda architecture, medallion structure
3. ✅ **Production ML**: Automated training, deployment, monitoring
4. ✅ **AI integration**: LLMs for explainability
5. ✅ **DevOps excellence**: IaC, GitOps, CI/CD
6. ✅ **Enterprise-ready**: Security, observability, scalability

**Next Steps**:
- Read [Data Flow](02-data-flow.md) for detailed message paths
- Read [Security](03-security.md) for threat model and mitigations
- Start [Tutorials](../tutorials/) for hands-on implementation

---

**Feedback**: If any concept is unclear, create an issue or discussion!
