"""
IoT Device Simulator for Manufacturing Equipment
Simulates pumps, motors, and compressors with realistic sensor data
"""

import asyncio
import json
import random
import argparse
import logging
from datetime import datetime, timedelta
from typing import Dict, List, Optional
from dataclasses import dataclass, asdict
from enum import Enum

from azure.iot.device.aio import IoTHubDeviceClient
from azure.iot.device import Message, MethodResponse

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


class EquipmentType(Enum):
    """Types of manufacturing equipment"""
    PUMP = "pump"
    MOTOR = "motor"
    COMPRESSOR = "compressor"
    CONVEYOR = "conveyor"


class HealthStatus(Enum):
    """Equipment health status"""
    HEALTHY = "healthy"
    WARNING = "warning"
    DEGRADED = "degraded"
    CRITICAL = "critical"
    FAILED = "failed"


@dataclass
class TelemetryReading:
    """Telemetry data structure"""
    device_id: str
    equipment_type: str
    timestamp: str
    temperature: float
    vibration: float
    pressure: Optional[float] = None
    rpm: Optional[int] = None
    power_consumption: Optional[float] = None
    flow_rate: Optional[float] = None
    load: Optional[float] = None
    health_status: str = "healthy"
    anomaly_score: float = 0.0


class EquipmentSimulator:
    """Simulates a single piece of equipment"""

    def __init__(
        self,
        device_id: str,
        equipment_type: EquipmentType,
        connection_string: str,
        failure_mode: bool = False
    ):
        self.device_id = device_id
        self.equipment_type = equipment_type
        self.connection_string = connection_string
        self.failure_mode = failure_mode
        self.client: Optional[IoTHubDeviceClient] = None

        # Equipment state
        self.is_running = True
        self.health_status = HealthStatus.HEALTHY
        self.telemetry_interval = 5  # seconds
        self.temperature_threshold = 75.0

        # Baseline values (normal operation)
        self.baseline = self._get_baseline_values()

        # Degradation parameters (for simulating failure)
        self.degradation_started = False
        self.degradation_start_time = None
        self.degradation_factor = 0.0

    def _get_baseline_values(self) -> Dict:
        """Get baseline values based on equipment type"""
        baselines = {
            EquipmentType.PUMP: {
                "temperature": 65.0,
                "vibration": 2.0,
                "pressure": 120.0,
                "flow_rate": 500.0,
                "power_consumption": 15.0
            },
            EquipmentType.MOTOR: {
                "temperature": 70.0,
                "vibration": 1.5,
                "rpm": 1500,
                "power_consumption": 20.0
            },
            EquipmentType.COMPRESSOR: {
                "temperature": 75.0,
                "vibration": 3.0,
                "pressure": 150.0,
                "power_consumption": 30.0
            },
            EquipmentType.CONVEYOR: {
                "temperature": 60.0,
                "vibration": 1.0,
                "load": 80.0,
                "power_consumption": 10.0
            }
        }
        return baselines[self.equipment_type]

    async def connect(self):
        """Connect to IoT Hub"""
        try:
            logger.info(f"[{self.device_id}] Connecting to IoT Hub...")
            self.client = IoTHubDeviceClient.create_from_connection_string(
                self.connection_string
            )

            # Set method handlers
            self.client.on_method_request_received = self.method_request_handler

            # Set twin patch handler
            self.client.on_twin_desired_properties_patch_received = (
                self.twin_patch_handler
            )

            await self.client.connect()
            logger.info(f"[{self.device_id}] Connected successfully")

            # Get initial twin
            twin = await self.client.get_twin()
            logger.info(f"[{self.device_id}] Initial twin: {twin}")

            # Report initial properties
            await self.report_properties()

        except Exception as e:
            logger.error(f"[{self.device_id}] Connection failed: {e}")
            raise

    async def disconnect(self):
        """Disconnect from IoT Hub"""
        if self.client:
            await self.client.disconnect()
            logger.info(f"[{self.device_id}] Disconnected")

    async def twin_patch_handler(self, patch):
        """Handle desired property changes from cloud"""
        logger.info(f"[{self.device_id}] Twin patch received: {patch}")

        if "telemetryInterval" in patch:
            self.telemetry_interval = patch["telemetryInterval"]
            logger.info(f"[{self.device_id}] Updated telemetry interval to {self.telemetry_interval}s")

        if "temperatureThreshold" in patch:
            self.temperature_threshold = patch["temperatureThreshold"]
            logger.info(f"[{self.device_id}] Updated temperature threshold to {self.temperature_threshold}°C")

        # Report updated properties
        await self.report_properties()

    async def method_request_handler(self, method_request):
        """Handle direct methods from cloud"""
        logger.info(f"[{self.device_id}] Method '{method_request.name}' received")

        if method_request.name == "reboot":
            logger.info(f"[{self.device_id}] 🔄 REBOOTING...")
            await asyncio.sleep(2)  # Simulate reboot
            payload = {
                "result": "Reboot successful",
                "restartTime": datetime.utcnow().isoformat()
            }
            status = 200

        elif method_request.name == "shutdown":
            logger.info(f"[{self.device_id}] 🛑 SHUTTING DOWN...")
            self.is_running = False
            payload = {"result": "Shutdown initiated"}
            status = 200

        elif method_request.name == "startFailureSimulation":
            logger.info(f"[{self.device_id}] ⚠️ Starting failure simulation...")
            self.degradation_started = True
            self.degradation_start_time = datetime.utcnow()
            payload = {"result": "Failure simulation started"}
            status = 200

        elif method_request.name == "getDiagnostics":
            payload = {
                "health_status": self.health_status.value,
                "is_running": self.is_running,
                "telemetry_interval": self.telemetry_interval,
                "degradation_active": self.degradation_started
            }
            status = 200

        else:
            payload = {"result": f"Method '{method_request.name}' not implemented"}
            status = 404

        method_response = MethodResponse.create_from_method_request(
            method_request,
            status,
            payload
        )
        await self.client.send_method_response(method_response)

    async def report_properties(self):
        """Report properties to device twin"""
        reported_patch = {
            "firmwareVersion": "1.2.3",
            "equipmentType": self.equipment_type.value,
            "lastRestart": datetime.utcnow().isoformat(),
            "currentConfig": {
                "telemetryInterval": self.telemetry_interval,
                "temperatureThreshold": self.temperature_threshold
            },
            "health": {
                "status": self.health_status.value,
                "lastHealthCheck": datetime.utcnow().isoformat()
            }
        }
        await self.client.patch_twin_reported_properties(reported_patch)

    def generate_telemetry(self) -> TelemetryReading:
        """Generate realistic telemetry data"""

        # Base values with normal variation
        telemetry = {
            "device_id": self.device_id,
            "equipment_type": self.equipment_type.value,
            "timestamp": datetime.utcnow().isoformat(),
        }

        # Apply degradation if in failure mode
        if self.failure_mode and self.degradation_started:
            # Increase degradation over time (simulates gradual failure)
            time_since_start = (datetime.utcnow() - self.degradation_start_time).total_seconds()
            self.degradation_factor = min(time_since_start / 3600, 1.0)  # Ramp up over 1 hour

        # Generate sensor readings with degradation
        for key, baseline in self.baseline.items():
            if isinstance(baseline, float):
                # Normal random variation (±5%)
                normal_variation = baseline * random.uniform(-0.05, 0.05)

                # Add degradation (increases temperature, vibration; decreases pressure, flow)
                if key in ["temperature", "vibration"]:
                    degradation_effect = baseline * 0.3 * self.degradation_factor
                else:
                    degradation_effect = -baseline * 0.2 * self.degradation_factor

                value = baseline + normal_variation + degradation_effect

                # Add occasional spikes (simulates transient issues)
                if random.random() < 0.05:  # 5% chance
                    value += baseline * random.uniform(0.1, 0.2)

                telemetry[key] = round(value, 2)

            elif isinstance(baseline, int):
                # For integer values (RPM)
                variation = int(baseline * random.uniform(-0.05, 0.05))
                degradation = int(-baseline * 0.2 * self.degradation_factor)
                telemetry[key] = baseline + variation + degradation

        # Calculate anomaly score (0-1)
        anomaly_score = 0.0
        if telemetry.get("temperature", 0) > self.baseline["temperature"] * 1.1:
            anomaly_score += 0.3
        if telemetry.get("vibration", 0) > self.baseline["vibration"] * 1.2:
            anomaly_score += 0.3
        if self.degradation_factor > 0.5:
            anomaly_score += 0.4

        telemetry["anomaly_score"] = round(min(anomaly_score, 1.0), 2)

        # Determine health status
        if anomaly_score > 0.7:
            self.health_status = HealthStatus.CRITICAL
        elif anomaly_score > 0.5:
            self.health_status = HealthStatus.DEGRADED
        elif anomaly_score > 0.3:
            self.health_status = HealthStatus.WARNING
        else:
            self.health_status = HealthStatus.HEALTHY

        telemetry["health_status"] = self.health_status.value

        return TelemetryReading(**telemetry)

    async def send_telemetry(self):
        """Send telemetry to IoT Hub"""
        telemetry = self.generate_telemetry()
        message_json = json.dumps(asdict(telemetry))

        message = Message(message_json)
        message.content_type = "application/json"
        message.content_encoding = "utf-8"

        # Add custom properties (for message routing)
        message.custom_properties["messageType"] = "telemetry"
        message.custom_properties["equipmentType"] = self.equipment_type.value

        # Add alert properties for routing
        if telemetry.temperature > self.temperature_threshold:
            message.custom_properties["alert"] = "high_temperature"

        if telemetry.vibration > self.baseline["vibration"] * 1.5:
            message.custom_properties["alert"] = "high_vibration"

        if self.health_status in [HealthStatus.CRITICAL, HealthStatus.DEGRADED]:
            message.custom_properties["priority"] = "high"

        # Send message
        await self.client.send_message(message)

        # Log with color based on health status
        status_emoji = {
            HealthStatus.HEALTHY: "✅",
            HealthStatus.WARNING: "⚠️",
            HealthStatus.DEGRADED: "🟠",
            HealthStatus.CRITICAL: "🔴",
            HealthStatus.FAILED: "💀"
        }
        emoji = status_emoji.get(self.health_status, "")

        logger.info(
            f"{emoji} [{self.device_id}] Sent: "
            f"T={telemetry.temperature:.1f}°C, "
            f"V={telemetry.vibration:.1f}, "
            f"Health={self.health_status.value}"
        )

    async def run(self):
        """Main simulation loop"""
        await self.connect()

        try:
            while self.is_running:
                await self.send_telemetry()
                await asyncio.sleep(self.telemetry_interval)
        except KeyboardInterrupt:
            logger.info(f"[{self.device_id}] Interrupted by user")
        except Exception as e:
            logger.error(f"[{self.device_id}] Error: {e}")
        finally:
            await self.disconnect()


async def main(args):
    """Main entry point"""
    logger.info(f"Starting simulation with {args.devices} devices")

    # Create simulators
    tasks = []
    for i in range(args.devices):
        device_id = f"{args.device_prefix}{i+1:03d}"

        # Randomly assign equipment type
        equipment_type = random.choice(list(EquipmentType))

        # Randomly enable failure mode for some devices (10%)
        failure_mode = random.random() < 0.1

        # Build connection string (you'll need to get these from IoT Hub)
        # For demo, we'll use environment variable or argument
        connection_string = args.connection_string.replace("{device_id}", device_id)

        simulator = EquipmentSimulator(
            device_id=device_id,
            equipment_type=equipment_type,
            connection_string=connection_string,
            failure_mode=failure_mode
        )

        tasks.append(simulator.run())

    # Run all simulators concurrently
    await asyncio.gather(*tasks)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="IoT Device Simulator")
    parser.add_argument(
        "--devices",
        type=int,
        default=10,
        help="Number of devices to simulate"
    )
    parser.add_argument(
        "--device-prefix",
        type=str,
        default="device",
        help="Prefix for device IDs"
    )
    parser.add_argument(
        "--connection-string",
        type=str,
        default="",
        help="IoT Hub connection string template (use {device_id} as placeholder)"
    )

    args = parser.parse_args()

    if not args.connection_string:
        logger.error("Please provide --connection-string")
        exit(1)

    asyncio.run(main(args))
