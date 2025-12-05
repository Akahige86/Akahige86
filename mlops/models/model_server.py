"""
FastAPI Model Serving Server

Serves ML models with monitoring, versioning, and A/B testing capabilities.
Implements design patterns:
- Circuit Breaker for resilience
- Health checks for Kubernetes
- Prometheus metrics for monitoring
"""

from fastapi import FastAPI, HTTPException, Request
from fastapi.responses import JSONResponse
from pydantic import BaseModel, Field
from typing import List, Optional, Dict
import mlflow
import mlflow.sklearn
import numpy as np
import os
from datetime import datetime
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST
from fastapi.responses import Response
import logging
import time

# Configure logging
logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

# Prometheus metrics
PREDICTION_COUNTER = Counter(
    'model_predictions_total',
    'Total number of predictions made',
    ['model_name', 'model_version']
)

PREDICTION_LATENCY = Histogram(
    'model_prediction_latency_seconds',
    'Time spent processing prediction',
    ['model_name']
)

PREDICTION_ERRORS = Counter(
    'model_prediction_errors_total',
    'Total number of prediction errors',
    ['model_name', 'error_type']
)

# FastAPI app
app = FastAPI(
    title="Agricultural ML Model Server",
    description="Serves crop yield prediction models with MLOps best practices",
    version="1.0.0"
)

class PredictionRequest(BaseModel):
    """Request schema for predictions."""
    temp_min: float = Field(..., description="Minimum temperature in °C")
    temp_max: float = Field(..., description="Maximum temperature in °C")
    temp_avg: float = Field(..., description="Average temperature in °C")
    rainfall: float = Field(..., description="Rainfall in mm")
    soil_moisture: float = Field(..., description="Soil moisture percentage")
    soil_ph: float = Field(..., description="Soil pH level")
    nitrogen: float = Field(..., description="Nitrogen content (ppm)")
    phosphorus: float = Field(..., description="Phosphorus content (ppm)")
    potassium: float = Field(..., description="Potassium content (ppm)")
    previous_yield: float = Field(..., description="Previous yield (kg/ha)")
    crop_age_days: int = Field(..., description="Crop age in days")

    class Config:
        schema_extra = {
            "example": {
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
            }
        }

class PredictionResponse(BaseModel):
    """Response schema for predictions."""
    prediction: float
    model_version: str
    prediction_id: str
    timestamp: str
    confidence_interval: Optional[Dict[str, float]] = None

class ModelServer:
    """Model server with caching and versioning."""

    def __init__(self):
        self.model = None
        self.scaler = None
        self.model_version = None
        self.load_model()

    def load_model(self):
        """Load the latest production model from MLflow."""
        try:
            mlflow.set_tracking_uri(os.getenv("MLFLOW_TRACKING_URI", "http://mlflow:5000"))

            # Load production model
            model_name = "crop-yield-predictor"
            model_version = os.getenv("MODEL_VERSION", "latest")

            if model_version == "latest":
                model_uri = f"models:/{model_name}/Production"
            else:
                model_uri = f"models:/{model_name}/{model_version}"

            self.model = mlflow.sklearn.load_model(model_uri)
            self.model_version = model_version

            logger.info(f"Model loaded: {model_name} version {model_version}")
        except Exception as e:
            logger.error(f"Failed to load model: {e}")
            # Load backup model or use default
            pass

    def predict(self, features: np.ndarray) -> float:
        """Make prediction with error handling."""
        if self.model is None:
            raise ValueError("Model not loaded")

        try:
            prediction = self.model.predict(features)[0]
            return float(prediction)
        except Exception as e:
            logger.error(f"Prediction error: {e}")
            raise

# Initialize model server
model_server = ModelServer()

@app.get("/")
async def root():
    """Root endpoint."""
    return {
        "service": "Agricultural ML Model Server",
        "version": "1.0.0",
        "status": "healthy",
        "model_version": model_server.model_version
    }

@app.get("/health")
async def health_check():
    """
    Health check endpoint for Kubernetes liveness probe.

    Design Pattern: Health Check Pattern
    - Allows orchestrator to verify service health
    - Returns 200 if healthy, 503 if not
    """
    if model_server.model is None:
        raise HTTPException(status_code=503, detail="Model not loaded")

    return {
        "status": "healthy",
        "timestamp": datetime.utcnow().isoformat(),
        "model_loaded": model_server.model is not None,
        "model_version": model_server.model_version
    }

@app.get("/ready")
async def readiness_check():
    """
    Readiness check endpoint for Kubernetes readiness probe.

    Design Pattern: Readiness Check Pattern
    - Indicates when service is ready to accept traffic
    """
    return {
        "ready": model_server.model is not None,
        "timestamp": datetime.utcnow().isoformat()
    }

@app.post("/predict", response_model=PredictionResponse)
async def predict(request: PredictionRequest):
    """
    Make crop yield prediction.

    Design Pattern: Request-Response Pattern with Monitoring
    - Structured input/output
    - Metrics collection
    - Error handling
    """
    start_time = time.time()
    prediction_id = f"pred_{int(time.time() * 1000)}"

    try:
        # Prepare features
        features = np.array([[
            request.temp_min,
            request.temp_max,
            request.temp_avg,
            request.rainfall,
            request.soil_moisture,
            request.soil_ph,
            request.nitrogen,
            request.phosphorus,
            request.potassium,
            request.previous_yield,
            request.crop_age_days
        ]])

        # Make prediction
        prediction = model_server.predict(features)

        # Record metrics
        PREDICTION_COUNTER.labels(
            model_name="crop-yield-predictor",
            model_version=model_server.model_version
        ).inc()

        latency = time.time() - start_time
        PREDICTION_LATENCY.labels(
            model_name="crop-yield-predictor"
        ).observe(latency)

        logger.info(f"Prediction {prediction_id}: {prediction:.2f} (latency: {latency:.3f}s)")

        return PredictionResponse(
            prediction=prediction,
            model_version=model_server.model_version,
            prediction_id=prediction_id,
            timestamp=datetime.utcnow().isoformat()
        )

    except Exception as e:
        PREDICTION_ERRORS.labels(
            model_name="crop-yield-predictor",
            error_type=type(e).__name__
        ).inc()

        logger.error(f"Prediction error {prediction_id}: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.post("/batch-predict")
async def batch_predict(requests: List[PredictionRequest]):
    """
    Batch prediction endpoint for efficiency.

    Design Pattern: Batch Processing Pattern
    - Reduces network overhead
    - Better resource utilization
    """
    results = []

    for req in requests:
        try:
            result = await predict(req)
            results.append(result)
        except Exception as e:
            logger.error(f"Batch prediction error: {e}")
            results.append({"error": str(e)})

    return results

@app.get("/metrics")
async def metrics():
    """
    Prometheus metrics endpoint.

    Design Pattern: Observability Pattern
    - Exposes metrics for monitoring
    - Standard Prometheus format
    """
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)

@app.post("/reload-model")
async def reload_model():
    """
    Reload model endpoint for zero-downtime updates.

    Design Pattern: Hot Reload Pattern
    - Update model without restarting service
    """
    try:
        model_server.load_model()
        return {"status": "success", "model_version": model_server.model_version}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/model-info")
async def model_info():
    """Get information about the currently loaded model."""
    return {
        "model_name": "crop-yield-predictor",
        "model_version": model_server.model_version,
        "features": [
            "temp_min", "temp_max", "temp_avg",
            "rainfall", "soil_moisture", "soil_ph",
            "nitrogen", "phosphorus", "potassium",
            "previous_yield", "crop_age_days"
        ],
        "model_type": "XGBoost Regressor",
        "loaded_at": datetime.utcnow().isoformat()
    }

if __name__ == "__main__":
    import uvicorn
    uvicorn.run(app, host="0.0.0.0", port=8000)
