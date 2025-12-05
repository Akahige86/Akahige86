"""
Data Ingestion Pipeline

Fetches agricultural data from multiple sources and stores in Azure Data Lake.

Design Patterns:
- ETL (Extract, Transform, Load)
- Batch Processing
- Data Versioning with DVC
"""

import os
import requests
import pandas as pd
from datetime import datetime, timedelta
from azure.storage.blob import BlobServiceClient
from azure.identity import DefaultAzureCredential
import json
import logging

logging.basicConfig(level=logging.INFO)
logger = logging.getLogger(__name__)

class AgriculturalDataIngestion:
    """
    Ingests data from multiple agricultural data sources.

    Sources:
    - OpenWeather API for weather data
    - NASA POWER for solar radiation
    - USDA for soil data
    - Synthetic data for demonstration
    """

    def __init__(self):
        self.storage_account_name = os.getenv("AZURE_STORAGE_ACCOUNT")
        self.container_name = "raw-data"

        # Initialize Azure Blob Storage client
        try:
            credential = DefaultAzureCredential()
            account_url = f"https://{self.storage_account_name}.blob.core.windows.net"
            self.blob_service_client = BlobServiceClient(
                account_url=account_url,
                credential=credential
            )
        except Exception as e:
            logger.warning(f"Azure auth failed, using connection string: {e}")
            connection_string = os.getenv("AZURE_STORAGE_CONNECTION_STRING")
            self.blob_service_client = BlobServiceClient.from_connection_string(
                connection_string
            )

    def fetch_weather_data(self, location, start_date, end_date):
        """
        Fetch weather data for a location.

        In production, this would call OpenWeather API.
        For demo, generates synthetic data.
        """
        logger.info(f"Fetching weather data for {location}")

        # Generate synthetic weather data
        date_range = pd.date_range(start=start_date, end=end_date, freq='D')

        data = {
            'date': date_range,
            'location': location,
            'temp_min': 10 + 5 * pd.Series(range(len(date_range))).apply(
                lambda x: np.sin(x / 365 * 2 * np.pi) + np.random.normal(0, 2)
            ),
            'temp_max': 25 + 8 * pd.Series(range(len(date_range))).apply(
                lambda x: np.sin(x / 365 * 2 * np.pi) + np.random.normal(0, 2)
            ),
            'rainfall': pd.Series(range(len(date_range))).apply(
                lambda x: max(0, 50 + 30 * np.sin(x / 365 * 2 * np.pi) + np.random.normal(0, 20))
            ),
            'humidity': pd.Series(range(len(date_range))).apply(
                lambda x: 60 + 20 * np.sin(x / 365 * 2 * np.pi) + np.random.normal(0, 5)
            ),
            'wind_speed': pd.Series(range(len(date_range))).apply(
                lambda x: abs(np.random.normal(10, 3))
            )
        }

        df = pd.DataFrame(data)
        df['temp_avg'] = (df['temp_min'] + df['temp_max']) / 2

        return df

    def fetch_soil_data(self, location):
        """
        Fetch soil data for a location.

        Design Pattern: Repository Pattern for data access
        """
        logger.info(f"Fetching soil data for {location}")

        # Synthetic soil data
        import numpy as np

        data = {
            'location': [location] * 100,
            'sample_id': range(100),
            'soil_ph': np.random.uniform(5.5, 7.5, 100),
            'nitrogen': np.random.uniform(20, 80, 100),
            'phosphorus': np.random.uniform(10, 50, 100),
            'potassium': np.random.uniform(15, 60, 100),
            'organic_matter': np.random.uniform(2, 6, 100),
            'soil_moisture': np.random.uniform(20, 40, 100),
            'ec': np.random.uniform(0.5, 2.0, 100),  # Electrical conductivity
        }

        return pd.DataFrame(data)

    def fetch_crop_data(self, location, crop_type):
        """Fetch historical crop yield data."""
        logger.info(f"Fetching crop data for {crop_type} in {location}")

        import numpy as np

        # Synthetic crop data
        years = range(2018, 2024)
        data = {
            'year': years,
            'location': location,
            'crop_type': crop_type,
            'yield_kg_per_ha': [3000 + i * 100 + np.random.normal(0, 200) for i in range(len(years))],
            'area_ha': [100 + np.random.normal(0, 10) for _ in years],
            'quality_grade': np.random.choice(['A', 'B', 'C'], size=len(years), p=[0.5, 0.3, 0.2])
        }

        return pd.DataFrame(data)

    def upload_to_blob(self, df, blob_name):
        """
        Upload DataFrame to Azure Blob Storage.

        Design Pattern: Cloud Storage Pattern
        """
        try:
            # Convert DataFrame to CSV
            csv_data = df.to_csv(index=False)

            # Get blob client
            blob_client = self.blob_service_client.get_blob_client(
                container=self.container_name,
                blob=blob_name
            )

            # Upload
            blob_client.upload_blob(csv_data, overwrite=True)

            logger.info(f"Uploaded {blob_name} to {self.container_name}")

            # Add metadata
            metadata = {
                'rows': str(len(df)),
                'columns': str(len(df.columns)),
                'upload_date': datetime.utcnow().isoformat()
            }
            blob_client.set_blob_metadata(metadata)

            return True
        except Exception as e:
            logger.error(f"Failed to upload {blob_name}: {e}")
            return False

    def run_ingestion_pipeline(self, location="Iowa", crop_type="corn"):
        """
        Run the complete data ingestion pipeline.

        Design Pattern: Pipeline Pattern
        - Sequential data processing steps
        - Each step can be monitored independently
        """
        logger.info("Starting data ingestion pipeline")

        # Set date range
        end_date = datetime.now()
        start_date = end_date - timedelta(days=365)

        # Fetch data from all sources
        weather_df = self.fetch_weather_data(location, start_date, end_date)
        soil_df = self.fetch_soil_data(location)
        crop_df = self.fetch_crop_data(location, crop_type)

        # Generate timestamps for blob names
        timestamp = datetime.now().strftime("%Y%m%d_%H%M%S")

        # Upload to blob storage
        self.upload_to_blob(
            weather_df,
            f"weather/{location}/weather_{timestamp}.csv"
        )
        self.upload_to_blob(
            soil_df,
            f"soil/{location}/soil_{timestamp}.csv"
        )
        self.upload_to_blob(
            crop_df,
            f"crops/{location}/{crop_type}/yield_{timestamp}.csv"
        )

        # Create a combined dataset for ML training
        # In production, this would involve more complex feature engineering
        logger.info("Creating combined dataset")

        # For simplicity, we'll create a training dataset
        # Merge weather and soil data
        combined_data = self._create_training_dataset(weather_df, soil_df, crop_df)

        self.upload_to_blob(
            combined_data,
            f"training/combined_data_{timestamp}.csv"
        )

        logger.info("Data ingestion pipeline completed successfully")

        return {
            'status': 'success',
            'timestamp': timestamp,
            'records': {
                'weather': len(weather_df),
                'soil': len(soil_df),
                'crop': len(crop_df),
                'combined': len(combined_data)
            }
        }

    def _create_training_dataset(self, weather_df, soil_df, crop_df):
        """Create a combined dataset for ML training."""
        import numpy as np

        # Aggregate weather data by month
        weather_df['month'] = pd.to_datetime(weather_df['date']).dt.month
        weather_agg = weather_df.groupby('month').agg({
            'temp_min': 'mean',
            'temp_max': 'mean',
            'temp_avg': 'mean',
            'rainfall': 'sum',
            'humidity': 'mean'
        }).reset_index()

        # Get average soil metrics
        soil_agg = soil_df.agg({
            'soil_ph': 'mean',
            'nitrogen': 'mean',
            'phosphorus': 'mean',
            'potassium': 'mean',
            'soil_moisture': 'mean'
        })

        # Create training samples
        samples = []
        for _ in range(1000):
            month = np.random.randint(1, 13)
            weather_sample = weather_agg[weather_agg['month'] == month].iloc[0]

            sample = {
                'temp_min': weather_sample['temp_min'] + np.random.normal(0, 1),
                'temp_max': weather_sample['temp_max'] + np.random.normal(0, 1),
                'temp_avg': weather_sample['temp_avg'] + np.random.normal(0, 1),
                'rainfall': weather_sample['rainfall'] + np.random.normal(0, 10),
                'soil_moisture': soil_agg['soil_moisture'] + np.random.normal(0, 2),
                'soil_ph': soil_agg['soil_ph'] + np.random.normal(0, 0.2),
                'nitrogen': soil_agg['nitrogen'] + np.random.normal(0, 5),
                'phosphorus': soil_agg['phosphorus'] + np.random.normal(0, 3),
                'potassium': soil_agg['potassium'] + np.random.normal(0, 4),
                'previous_yield': np.random.uniform(2000, 5000),
                'crop_age_days': np.random.randint(60, 120),
            }

            # Calculate yield based on features
            sample['yield'] = (
                sample['temp_avg'] * 50 +
                sample['rainfall'] * 10 +
                sample['soil_moisture'] * 20 +
                sample['nitrogen'] * 15 +
                sample['phosphorus'] * 10 +
                sample['potassium'] * 12 +
                sample['previous_yield'] * 0.3 +
                np.random.normal(0, 200)
            )

            samples.append(sample)

        return pd.DataFrame(samples)


if __name__ == "__main__":
    import numpy as np

    # Run ingestion pipeline
    ingestion = AgriculturalDataIngestion()
    result = ingestion.run_ingestion_pipeline()

    print(f"Data ingestion completed: {json.dumps(result, indent=2)}")
