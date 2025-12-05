"""
Crop Yield Prediction Model

This model predicts crop yield based on environmental and agricultural factors.
Uses XGBoost for better performance on tabular data.
"""

import os
import mlflow
import mlflow.sklearn
import pandas as pd
import numpy as np
from sklearn.model_selection import train_test_split, cross_val_score
from sklearn.preprocessing import StandardScaler
from sklearn.metrics import mean_squared_error, r2_score, mean_absolute_error
import xgboost as xgb
from datetime import datetime
import joblib

class CropYieldPredictor:
    """
    Predicts crop yield based on environmental factors.

    Features:
    - Temperature (min, max, avg)
    - Rainfall
    - Soil moisture
    - Soil pH
    - Nitrogen, Phosphorus, Potassium levels
    - Previous yield
    """

    def __init__(self, experiment_name="crop-yield-prediction"):
        self.experiment_name = experiment_name
        self.model = None
        self.scaler = StandardScaler()

        # Set MLflow tracking URI
        mlflow.set_tracking_uri(os.getenv("MLFLOW_TRACKING_URI", "http://mlflow:5000"))
        mlflow.set_experiment(experiment_name)

    def prepare_data(self, df):
        """Prepare and split data for training."""
        features = [
            'temp_min', 'temp_max', 'temp_avg',
            'rainfall', 'soil_moisture', 'soil_ph',
            'nitrogen', 'phosphorus', 'potassium',
            'previous_yield', 'crop_age_days'
        ]

        X = df[features]
        y = df['yield']

        # Train-test split
        X_train, X_test, y_train, y_test = train_test_split(
            X, y, test_size=0.2, random_state=42
        )

        # Scale features
        X_train_scaled = self.scaler.fit_transform(X_train)
        X_test_scaled = self.scaler.transform(X_test)

        return X_train_scaled, X_test_scaled, y_train, y_test, features

    def train(self, df, params=None):
        """Train the model with MLflow tracking."""

        if params is None:
            params = {
                'max_depth': 6,
                'learning_rate': 0.1,
                'n_estimators': 100,
                'min_child_weight': 1,
                'gamma': 0,
                'subsample': 0.8,
                'colsample_bytree': 0.8,
                'objective': 'reg:squarederror',
                'random_state': 42
            }

        X_train, X_test, y_train, y_test, features = self.prepare_data(df)

        # Start MLflow run
        with mlflow.start_run() as run:
            # Log parameters
            mlflow.log_params(params)
            mlflow.log_param("data_size", len(df))
            mlflow.log_param("features", ','.join(features))

            # Train model
            self.model = xgb.XGBRegressor(**params)
            self.model.fit(
                X_train, y_train,
                eval_set=[(X_test, y_test)],
                early_stopping_rounds=10,
                verbose=False
            )

            # Make predictions
            y_pred_train = self.model.predict(X_train)
            y_pred_test = self.model.predict(X_test)

            # Calculate metrics
            train_rmse = np.sqrt(mean_squared_error(y_train, y_pred_train))
            test_rmse = np.sqrt(mean_squared_error(y_test, y_pred_test))
            train_r2 = r2_score(y_train, y_pred_train)
            test_r2 = r2_score(y_test, y_pred_test)
            test_mae = mean_absolute_error(y_test, y_pred_test)

            # Log metrics
            mlflow.log_metric("train_rmse", train_rmse)
            mlflow.log_metric("test_rmse", test_rmse)
            mlflow.log_metric("train_r2", train_r2)
            mlflow.log_metric("test_r2", test_r2)
            mlflow.log_metric("test_mae", test_mae)

            # Log feature importance
            feature_importance = pd.DataFrame({
                'feature': features,
                'importance': self.model.feature_importances_
            }).sort_values('importance', ascending=False)

            mlflow.log_dict(
                feature_importance.to_dict(orient='records'),
                "feature_importance.json"
            )

            # Log model
            mlflow.sklearn.log_model(
                self.model,
                "model",
                registered_model_name="crop-yield-predictor"
            )

            # Log scaler
            joblib.dump(self.scaler, 'scaler.pkl')
            mlflow.log_artifact('scaler.pkl')

            print(f"Model trained successfully!")
            print(f"Test RMSE: {test_rmse:.2f}")
            print(f"Test R²: {test_r2:.3f}")
            print(f"Test MAE: {test_mae:.2f}")
            print(f"Run ID: {run.info.run_id}")

            return run.info.run_id

    def predict(self, features):
        """Make predictions on new data."""
        if self.model is None:
            raise ValueError("Model not trained yet!")

        features_scaled = self.scaler.transform(features)
        predictions = self.model.predict(features_scaled)

        return predictions

    def load_model(self, run_id):
        """Load a model from MLflow."""
        model_uri = f"runs:/{run_id}/model"
        self.model = mlflow.sklearn.load_model(model_uri)
        print(f"Model loaded from run {run_id}")


if __name__ == "__main__":
    # Example usage with synthetic data
    print("Generating synthetic agricultural data...")

    # Create synthetic dataset
    np.random.seed(42)
    n_samples = 1000

    data = {
        'temp_min': np.random.uniform(10, 20, n_samples),
        'temp_max': np.random.uniform(25, 35, n_samples),
        'temp_avg': np.random.uniform(18, 28, n_samples),
        'rainfall': np.random.uniform(50, 200, n_samples),
        'soil_moisture': np.random.uniform(20, 40, n_samples),
        'soil_ph': np.random.uniform(5.5, 7.5, n_samples),
        'nitrogen': np.random.uniform(20, 80, n_samples),
        'phosphorus': np.random.uniform(10, 50, n_samples),
        'potassium': np.random.uniform(15, 60, n_samples),
        'previous_yield': np.random.uniform(2000, 5000, n_samples),
        'crop_age_days': np.random.randint(60, 120, n_samples),
    }

    df = pd.DataFrame(data)

    # Generate yield based on features (with some randomness)
    df['yield'] = (
        df['temp_avg'] * 50 +
        df['rainfall'] * 10 +
        df['soil_moisture'] * 20 +
        df['nitrogen'] * 15 +
        df['phosphorus'] * 10 +
        df['potassium'] * 12 +
        df['previous_yield'] * 0.3 +
        np.random.normal(0, 200, n_samples)
    )

    # Train model
    predictor = CropYieldPredictor()
    run_id = predictor.train(df)

    print(f"\nModel training complete! Run ID: {run_id}")
