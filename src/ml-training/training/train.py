"""
Predictive Maintenance Model Training
Uses time-series features to predict equipment failures
"""

import argparse
import os
import json
import joblib
import pandas as pd
import numpy as np
from datetime import datetime
from pathlib import Path
from sklearn.ensemble import RandomForestClassifier, IsolationForest
from sklearn.model_selection import train_test_split, GridSearchCV
from sklearn.metrics import (
    classification_report,
    confusion_matrix,
    accuracy_score,
    precision_score,
    recall_score,
    f1_score,
    roc_auc_score
)
import mlflow
import mlflow.sklearn
from azure.ai.ml import MLClient
from azure.identity import DefaultAzureCredential

# For Azure ML compatibility
from azureml.core import Run


def parse_args():
    """Parse command line arguments"""
    parser = argparse.ArgumentParser(description="Train predictive maintenance model")
    parser.add_argument("--data_path", type=str, help="Path to training data")
    parser.add_argument("--model_output", type=str, default="./outputs", help="Output path for model")
    parser.add_argument("--n_estimators", type=int, default=100, help="Number of trees")
    parser.add_argument("--max_depth", type=int, default=10, help="Maximum tree depth")
    parser.add_argument("--test_size", type=float, default=0.2, help="Test set size")
    parser.add_argument("--random_state", type=int, default=42, help="Random seed")
    return parser.parse_args()


def load_data(data_path: str) -> pd.DataFrame:
    """Load and prepare data"""
    print(f"Loading data from {data_path}")

    if data_path.endswith('.parquet'):
        df = pd.read_parquet(data_path)
    elif data_path.endswith('.csv'):
        df = pd.read_csv(data_path)
    else:
        raise ValueError("Data must be CSV or Parquet format")

    print(f"Loaded {len(df)} rows")
    print(f"Columns: {df.columns.tolist()}")

    return df


def engineer_features(df: pd.DataFrame) -> pd.DataFrame:
    """Create features for ML model"""
    print("Engineering features...")

    # Convert timestamp to datetime
    df['timestamp'] = pd.to_datetime(df['timestamp'])

    # Sort by device and time
    df = df.sort_values(['device_id', 'timestamp'])

    # Rolling window features (24-hour window)
    window = 288  # 24 hours at 5-minute intervals

    features_df = []

    for device_id in df['device_id'].unique():
        device_df = df[df['device_id'] == device_id].copy()

        # Rolling statistics
        device_df['temp_rolling_mean'] = device_df['temperature'].rolling(window, min_periods=1).mean()
        device_df['temp_rolling_std'] = device_df['temperature'].rolling(window, min_periods=1).std()
        device_df['temp_rolling_min'] = device_df['temperature'].rolling(window, min_periods=1).min()
        device_df['temp_rolling_max'] = device_df['temperature'].rolling(window, min_periods=1).max()

        device_df['vibration_rolling_mean'] = device_df['vibration'].rolling(window, min_periods=1).mean()
        device_df['vibration_rolling_std'] = device_df['vibration'].rolling(window, min_periods=1).std()

        # Lag features (previous values)
        device_df['temp_lag_1'] = device_df['temperature'].shift(1)
        device_df['temp_lag_12'] = device_df['temperature'].shift(12)  # 1 hour ago
        device_df['temp_lag_288'] = device_df['temperature'].shift(288)  # 24 hours ago

        device_df['vibration_lag_1'] = device_df['vibration'].shift(1)

        # Rate of change
        device_df['temp_change'] = device_df['temperature'] - device_df['temp_lag_1']
        device_df['vibration_change'] = device_df['vibration'] - device_df['vibration_lag_1']

        # Cumulative features
        device_df['temp_cumsum'] = device_df['temperature'].cumsum()
        device_df['vibration_cumsum'] = device_df['vibration'].cumsum()

        # Time features
        device_df['hour'] = device_df['timestamp'].dt.hour
        device_df['day_of_week'] = device_df['timestamp'].dt.dayofweek

        features_df.append(device_df)

    df = pd.concat(features_df, ignore_index=True)

    # Drop NaN values from rolling windows
    df = df.dropna()

    print(f"Created {len(df.columns)} features")

    return df


def create_target_variable(df: pd.DataFrame) -> pd.DataFrame:
    """Create target variable (failure prediction)"""
    print("Creating target variable...")

    # For this example, we define "failure" as:
    # - Health status is critical OR
    # - Temperature > 80 AND vibration > 4

    df['will_fail'] = (
        (df['health_status'] == 'critical') |
        ((df['temperature'] > 80) & (df['vibration'] > 4))
    ).astype(int)

    # Create "will_fail_in_7_days" by looking ahead
    df = df.sort_values(['device_id', 'timestamp'])
    df['will_fail_in_7_days'] = 0

    for device_id in df['device_id'].unique():
        device_mask = df['device_id'] == device_id
        device_df = df[device_mask].copy()

        # Look ahead 7 days (2016 rows at 5-minute intervals)
        lookahead_window = 2016

        for idx in device_df.index:
            idx_pos = device_df.index.get_loc(idx)
            future_window = device_df.iloc[idx_pos:idx_pos + lookahead_window]

            if future_window['will_fail'].sum() > 0:
                df.at[idx, 'will_fail_in_7_days'] = 1

    failure_rate = df['will_fail_in_7_days'].mean()
    print(f"Failure rate: {failure_rate:.2%}")

    return df


def prepare_features(df: pd.DataFrame):
    """Prepare features and target for training"""
    # Feature columns
    feature_cols = [
        'temperature', 'vibration',
        'temp_rolling_mean', 'temp_rolling_std', 'temp_rolling_min', 'temp_rolling_max',
        'vibration_rolling_mean', 'vibration_rolling_std',
        'temp_lag_1', 'temp_lag_12', 'temp_lag_288',
        'vibration_lag_1',
        'temp_change', 'vibration_change',
        'hour', 'day_of_week'
    ]

    # Add pressure, rpm, etc. if available
    if 'pressure' in df.columns:
        feature_cols.extend([
            'pressure',
            'pressure_rolling_mean',
            'pressure_rolling_std'
        ])

    if 'power_consumption' in df.columns:
        feature_cols.append('power_consumption')

    # Filter to available columns
    feature_cols = [col for col in feature_cols if col in df.columns]

    X = df[feature_cols]
    y = df['will_fail_in_7_days']

    print(f"Features: {len(feature_cols)}")
    print(f"Feature names: {feature_cols}")
    print(f"Samples: {len(X)}")
    print(f"Positive class rate: {y.mean():.2%}")

    return X, y, feature_cols


def train_model(X_train, y_train, X_test, y_test, feature_cols, args):
    """Train Random Forest classifier"""
    print("\nTraining Random Forest model...")

    # MLflow tracking
    mlflow.start_run()

    # Log parameters
    mlflow.log_param("n_estimators", args.n_estimators)
    mlflow.log_param("max_depth", args.max_depth)
    mlflow.log_param("test_size", args.test_size)
    mlflow.log_param("random_state", args.random_state)
    mlflow.log_param("n_features", len(feature_cols))

    # Train model
    model = RandomForestClassifier(
        n_estimators=args.n_estimators,
        max_depth=args.max_depth,
        random_state=args.random_state,
        n_jobs=-1,
        class_weight='balanced'  # Handle imbalanced dataset
    )

    print("Fitting model...")
    model.fit(X_train, y_train)

    # Predictions
    y_pred = model.predict(X_test)
    y_pred_proba = model.predict_proba(X_test)[:, 1]

    # Metrics
    accuracy = accuracy_score(y_test, y_pred)
    precision = precision_score(y_test, y_pred)
    recall = recall_score(y_test, y_pred)
    f1 = f1_score(y_test, y_pred)
    auc = roc_auc_score(y_test, y_pred_proba)

    print(f"\nModel Performance:")
    print(f"  Accuracy:  {accuracy:.4f}")
    print(f"  Precision: {precision:.4f}")
    print(f"  Recall:    {recall:.4f}")
    print(f"  F1 Score:  {f1:.4f}")
    print(f"  AUC:       {auc:.4f}")

    # Log metrics
    mlflow.log_metric("accuracy", accuracy)
    mlflow.log_metric("precision", precision)
    mlflow.log_metric("recall", recall)
    mlflow.log_metric("f1_score", f1)
    mlflow.log_metric("auc", auc)

    # Confusion matrix
    cm = confusion_matrix(y_test, y_pred)
    print(f"\nConfusion Matrix:")
    print(cm)

    # Classification report
    print(f"\nClassification Report:")
    print(classification_report(y_test, y_pred))

    # Feature importance
    feature_importance = pd.DataFrame({
        'feature': feature_cols,
        'importance': model.feature_importances_
    }).sort_values('importance', ascending=False)

    print(f"\nTop 10 Important Features:")
    print(feature_importance.head(10))

    # Log feature importance as artifact
    feature_importance_path = os.path.join(args.model_output, "feature_importance.csv")
    os.makedirs(args.model_output, exist_ok=True)
    feature_importance.to_csv(feature_importance_path, index=False)
    mlflow.log_artifact(feature_importance_path)

    # Save model
    model_path = os.path.join(args.model_output, "model.pkl")
    joblib.dump(model, model_path)
    print(f"\nModel saved to {model_path}")

    # Log model to MLflow
    mlflow.sklearn.log_model(model, "model")

    # Save feature columns
    feature_cols_path = os.path.join(args.model_output, "feature_columns.json")
    with open(feature_cols_path, 'w') as f:
        json.dump(feature_cols, f)
    mlflow.log_artifact(feature_cols_path)

    mlflow.end_run()

    return model


def train_anomaly_detector(X_train):
    """Train anomaly detection model (unsupervised)"""
    print("\nTraining Isolation Forest for anomaly detection...")

    anomaly_model = IsolationForest(
        n_estimators=100,
        contamination=0.1,  # Expected proportion of outliers
        random_state=42
    )

    anomaly_model.fit(X_train)

    # Predict on training set
    anomaly_scores = anomaly_model.decision_function(X_train)
    anomalies = anomaly_model.predict(X_train)

    anomaly_rate = (anomalies == -1).mean()
    print(f"Detected anomaly rate: {anomaly_rate:.2%}")

    return anomaly_model


def main():
    """Main training function"""
    args = parse_args()

    print("="*60)
    print("Predictive Maintenance Model Training")
    print("="*60)

    # Get Azure ML run context (if running in Azure ML)
    try:
        run = Run.get_context()
        print("Running in Azure ML")
    except:
        run = None
        print("Running locally")

    # Load data
    df = load_data(args.data_path)

    # Engineer features
    df = engineer_features(df)

    # Create target variable
    df = create_target_variable(df)

    # Prepare features
    X, y, feature_cols = prepare_features(df)

    # Split data
    X_train, X_test, y_train, y_test = train_test_split(
        X, y,
        test_size=args.test_size,
        random_state=args.random_state,
        stratify=y
    )

    print(f"\nTrain set: {len(X_train)} samples")
    print(f"Test set:  {len(X_test)} samples")

    # Train classification model
    model = train_model(X_train, y_train, X_test, y_test, feature_cols, args)

    # Train anomaly detection model
    anomaly_model = train_anomaly_detector(X_train)

    # Save anomaly model
    anomaly_model_path = os.path.join(args.model_output, "anomaly_model.pkl")
    joblib.dump(anomaly_model, anomaly_model_path)
    print(f"Anomaly model saved to {anomaly_model_path}")

    print("\n" + "="*60)
    print("Training completed successfully!")
    print("="*60)


if __name__ == "__main__":
    main()
