FROM python:3.11-slim

LABEL maintainer="DevOps Team"
LABEL description="Crop Yield Prediction Model Server"

# Set working directory
WORKDIR /app

# Install system dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements
COPY requirements.txt .

# Install Python dependencies
RUN pip install --no-cache-dir -r requirements.txt

# Copy application code
COPY crop_yield_predictor.py .
COPY model_server.py .

# Create non-root user
RUN useradd -m -u 1000 modeluser && \
    chown -R modeluser:modeluser /app

USER modeluser

# Expose port
EXPOSE 8000

# Health check
HEALTHCHECK --interval=30s --timeout=3s --start-period=40s --retries=3 \
    CMD python -c "import requests; requests.get('http://localhost:8000/health')"

# Run the application
CMD ["uvicorn", "model_server:app", "--host", "0.0.0.0", "--port", "8000", "--workers", "2"]
