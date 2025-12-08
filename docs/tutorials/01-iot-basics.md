# Tutorial 1: IoT Basics - From Device to Cloud

## Learning Objectives

By the end of this tutorial, you'll understand:
- ✅ How IoT devices connect to Azure
- ✅ What protocols are used (MQTT, AMQP, HTTPS)
- ✅ Device authentication methods
- ✅ Message routing in IoT Hub
- ✅ Device twins for configuration

**Time**: 1-2 hours

---

## Prerequisites

- ✅ Azure subscription
- ✅ Azure CLI installed
- ✅ Python 3.10+
- ✅ Basic command line knowledge

---

## Part 1: Understanding IoT Concepts

### What is IoT?

**IoT (Internet of Things)** = Physical devices + Internet connectivity + Data exchange

**Components**:
```
┌─────────────┐      ┌─────────────┐      ┌─────────────┐
│   Device    │─────▶│   Gateway   │─────▶│    Cloud    │
│  (Sensor)   │      │ (IoT Hub)   │      │ (Backend)   │
└─────────────┘      └─────────────┘      └─────────────┘
     ▲                                            │
     └────────────── Commands ───────────────────┘
```

### Device Types in Manufacturing

| Device | Sensors | Frequency | Message Size |
|--------|---------|-----------|--------------|
| **Pump** | Temp, Pressure, Flow | 1/sec | 200 bytes |
| **Motor** | Temp, Vibration, RPM | 10/sec | 150 bytes |
| **Compressor** | Pressure, Power | 1/sec | 180 bytes |
| **Conveyor** | Speed, Load | 1/sec | 120 bytes |

### Communication Protocols

#### MQTT (Message Queuing Telemetry Transport)

**Best for**: Constrained devices, low bandwidth

**Characteristics**:
- Lightweight (2-byte header minimum)
- Publish/Subscribe model
- QoS levels (0, 1, 2)
- Last Will and Testament (LWT)

**Example**:
```python
# Device publishes to topic
device.publish("devices/pump001/telemetry", {
    "temperature": 65.5,
    "pressure": 120.0,
    "timestamp": "2024-01-15T10:30:00Z"
})

# Backend subscribes to topic
backend.subscribe("devices/+/telemetry")  # + is wildcard
```

**Use when**: Low power devices (battery), unreliable networks

---

#### AMQP (Advanced Message Queuing Protocol)

**Best for**: Reliable messaging, enterprise integration

**Characteristics**:
- Guaranteed delivery
- Transaction support
- Flow control
- Larger header (8 bytes)

**Example**:
```python
message = Message(data=telemetry_json)
message.properties.message_id = str(uuid4())
device.send_message(message)
```

**Use when**: Critical data, need reliability, enterprise systems

---

#### HTTPS

**Best for**: Simple integration, occasional updates

**Characteristics**:
- Request/Response model
- Familiar (REST API)
- Higher overhead
- No persistent connection

**Example**:
```python
requests.post(
    "https://myhub.azure-devices.net/devices/pump001/messages/events",
    headers={"Authorization": f"Bearer {token}"},
    data=telemetry_json
)
```

**Use when**: Infrequent updates, simple devices, RESTful integration

---

### Protocol Comparison

| Feature | MQTT | AMQP | HTTPS |
|---------|------|------|-------|
| **Overhead** | Lowest | Medium | Highest |
| **Battery** | Best | Good | Worst |
| **Reliability** | QoS 0-2 | Guaranteed | Retry required |
| **Bi-directional** | Yes | Yes | Poll required |
| **Complexity** | Low | High | Low |
| **Best Use** | Sensors | Enterprise | Simple devices |

**Recommendation**: Use MQTT for most IoT scenarios

---

## Part 2: Device Authentication

### Method 1: Shared Access Signature (SAS)

**How it works**:
```
Device Secret + Expiration → Hash → SAS Token
```

**Example**:
```python
from azure.iot.device import IoTHubDeviceClient

# Connection string contains SAS token
connection_string = "HostName=myhub.azure-devices.net;DeviceId=pump001;SharedAccessKey=ABC123..."
device_client = IoTHubDeviceClient.create_from_connection_string(connection_string)
```

**Pros**:
- ✅ Simple to implement
- ✅ No certificate management

**Cons**:
- ❌ Secrets must be stored on device
- ❌ Compromise risk
- ❌ Manual rotation

**Use when**: Development, testing, low-risk scenarios

---

### Method 2: X.509 Certificates

**How it works**:
```
Device Certificate + Private Key → TLS Handshake → Authenticated
```

**Example**:
```python
from azure.iot.device import IoTHubDeviceClient, X509

x509 = X509(
    cert_file="/path/to/device-cert.pem",
    key_file="/path/to/device-key.pem"
)

device_client = IoTHubDeviceClient.create_from_x509_certificate(
    hostname="myhub.azure-devices.net",
    device_id="pump001",
    x509=x509
)
```

**Pros**:
- ✅ More secure (private key never transmitted)
- ✅ Industry standard
- ✅ Hardware security module (HSM) support

**Cons**:
- ❌ Complex setup
- ❌ Certificate lifecycle management

**Use when**: Production, high security requirements

---

### Method 3: Managed Identity (for Azure VMs/AKS)

**Use when**: Application running in Azure (not physical devices)

```python
from azure.identity import ManagedIdentityCredential

credential = ManagedIdentityCredential()
# Use with IoT Hub management APIs
```

---

## Part 3: Hands-On - Deploy IoT Hub

### Step 1: Create Resource Group

```bash
# Set variables
RESOURCE_GROUP="rg-iot-tutorial"
LOCATION="eastus"
IOT_HUB_NAME="iot-hub-tutorial-$RANDOM"

# Create resource group
az group create --name $RESOURCE_GROUP --location $LOCATION
```

**What is a Resource Group?**
- Logical container for Azure resources
- All resources must be in a resource group
- Used for access control, tagging, billing

---

### Step 2: Create IoT Hub

```bash
# Create IoT Hub (Free tier for learning)
az iot hub create \
  --name $IOT_HUB_NAME \
  --resource-group $RESOURCE_GROUP \
  --sku F1 \
  --partition-count 2

# Verify
az iot hub show --name $IOT_HUB_NAME --query "properties.state"
```

**Tiers**:
- **F1 (Free)**: 8k msgs/day, 1 hub per subscription
- **S1 (Standard)**: 400k msgs/day, $25/month
- **S2 (Standard)**: 6M msgs/day, $250/month
- **S3 (Standard)**: 300M msgs/day, $2500/month

**Partition Count**:
- More partitions = higher throughput
- Default: 4
- Can't change after creation

---

### Step 3: Create Device Identity

```bash
# Create device
DEVICE_ID="pump001"
az iot hub device-identity create \
  --hub-name $IOT_HUB_NAME \
  --device-id $DEVICE_ID

# Get connection string
CONNECTION_STRING=$(az iot hub device-identity connection-string show \
  --hub-name $IOT_HUB_NAME \
  --device-id $DEVICE_ID \
  --query connectionString -o tsv)

echo "Device Connection String:"
echo $CONNECTION_STRING
```

**Save this connection string** - you'll need it for the device simulator!

---

## Part 4: Send Telemetry from Device

### Step 1: Install Azure IoT SDK

```bash
pip install azure-iot-device
```

### Step 2: Create Device Simulator

Create `device_simulator.py`:

```python
import time
import json
import random
from datetime import datetime
from azure.iot.device import IoTHubDeviceClient, Message

# Replace with your connection string
CONNECTION_STRING = "HostName=..."

def create_telemetry():
    """Simulate sensor readings"""
    return {
        "deviceId": "pump001",
        "temperature": round(random.uniform(60, 75), 2),
        "pressure": round(random.uniform(100, 130), 2),
        "vibration": round(random.uniform(0, 5), 2),
        "rpm": random.randint(1000, 1500),
        "timestamp": datetime.utcnow().isoformat()
    }

def main():
    # Create client
    print("Connecting to IoT Hub...")
    client = IoTHubDeviceClient.create_from_connection_string(CONNECTION_STRING)
    client.connect()
    print("Connected!")

    try:
        while True:
            # Create telemetry
            telemetry = create_telemetry()
            message = Message(json.dumps(telemetry))

            # Add properties (metadata)
            message.content_type = "application/json"
            message.content_encoding = "utf-8"
            message.custom_properties["messageType"] = "telemetry"

            # Check for anomalies
            if telemetry["temperature"] > 70:
                message.custom_properties["alert"] = "high_temperature"

            # Send message
            print(f"Sending: {telemetry}")
            client.send_message(message)
            print("Message sent!")

            time.sleep(5)  # Send every 5 seconds

    except KeyboardInterrupt:
        print("\nStopping...")
    finally:
        client.disconnect()
        print("Disconnected")

if __name__ == "__main__":
    main()
```

### Step 3: Run Simulator

```bash
python device_simulator.py
```

**Expected Output**:
```
Connecting to IoT Hub...
Connected!
Sending: {'deviceId': 'pump001', 'temperature': 65.34, 'pressure': 115.67, ...}
Message sent!
Sending: {'deviceId': 'pump001', 'temperature': 68.12, 'pressure': 120.45, ...}
Message sent!
...
```

---

## Part 5: Monitor Messages in Cloud

### Method 1: Azure CLI

Open another terminal:

```bash
az iot hub monitor-events --hub-name $IOT_HUB_NAME --device-id pump001
```

**Output**:
```json
{
  "event": {
    "origin": "pump001",
    "module": "",
    "interface": "",
    "component": "",
    "payload": {
      "deviceId": "pump001",
      "temperature": 65.34,
      "pressure": 115.67,
      "vibration": 2.1,
      "rpm": 1250,
      "timestamp": "2024-01-15T10:30:00.000Z"
    },
    "properties": {
      "messageType": "telemetry"
    }
  }
}
```

---

### Method 2: Azure Portal

1. Go to [Azure Portal](https://portal.azure.com)
2. Navigate to your IoT Hub
3. Click "Overview" → "Device telemetry" tile
4. View real-time message count

---

## Part 6: Message Routing

### Why Route Messages?

Without routing, all messages go to default built-in endpoint.
With routing, send messages to different endpoints based on content.

**Use cases**:
- Critical alerts → Queue (for immediate processing)
- Telemetry → Event Hub (for analytics)
- Diagnostics → Blob Storage (for archival)

---

### Step 1: Create Storage Account

```bash
STORAGE_ACCOUNT="iotstorage$RANDOM"
az storage account create \
  --name $STORAGE_ACCOUNT \
  --resource-group $RESOURCE_GROUP \
  --sku Standard_LRS

# Create container
az storage container create \
  --name telemetry \
  --account-name $STORAGE_ACCOUNT
```

---

### Step 2: Create Route

```bash
# Get storage connection string
STORAGE_CONN=$(az storage account show-connection-string \
  --name $STORAGE_ACCOUNT \
  --query connectionString -o tsv)

# Create custom endpoint (storage)
az iot hub routing-endpoint create \
  --hub-name $IOT_HUB_NAME \
  --endpoint-name StorageEndpoint \
  --endpoint-type azurestoragecontainer \
  --endpoint-resource-group $RESOURCE_GROUP \
  --endpoint-subscription-id $(az account show --query id -o tsv) \
  --connection-string "$STORAGE_CONN" \
  --container-name telemetry

# Create route
az iot hub route create \
  --hub-name $IOT_HUB_NAME \
  --route-name TelemetryRoute \
  --source DeviceMessages \
  --endpoint-name StorageEndpoint \
  --condition "messageType = 'telemetry'"
```

**Routing Query Syntax**:
```sql
-- Simple condition
messageType = 'telemetry'

-- Multiple conditions
temperature > 70 AND deviceId = 'pump001'

-- Wildcards
deviceId LIKE 'pump%'

-- Body queries (requires content type)
$body.temperature > 70
```

---

### Step 3: Verify Routing

Run simulator again, then check storage:

```bash
az storage blob list \
  --account-name $STORAGE_ACCOUNT \
  --container-name telemetry \
  --output table
```

**You should see blobs like**:
```
Name                                                Size
--------------------------------------------------  ------
pump001/2024/01/15/10/30/01.json                   245
pump001/2024/01/15/10/30/02.json                   248
```

---

## Part 7: Device Twins

### What is a Device Twin?

**Device Twin** = JSON document that stores device state information

**Structure**:
```json
{
  "deviceId": "pump001",
  "etag": "AAAAAAAAAAE=",
  "status": "enabled",
  "tags": {
    "location": "Building A, Floor 2",
    "equipmentType": "Centrifugal Pump",
    "manufacturer": "Acme Corp"
  },
  "properties": {
    "desired": {
      "telemetryInterval": 5,
      "temperatureThreshold": 70
    },
    "reported": {
      "telemetryInterval": 5,
      "firmwareVersion": "1.2.3",
      "lastRestart": "2024-01-15T08:00:00Z"
    }
  }
}
```

**Use cases**:
- **Tags**: Metadata for querying (backend only)
- **Desired Properties**: Configuration from backend → device
- **Reported Properties**: State from device → backend

---

### Step 1: Set Desired Properties

```bash
az iot hub device-twin update \
  --hub-name $IOT_HUB_NAME \
  --device-id pump001 \
  --set properties.desired='{"telemetryInterval": 10, "temperatureThreshold": 75}'
```

---

### Step 2: Device Receives Desired Properties

Update `device_simulator.py`:

```python
def twin_patch_handler(patch):
    """Handle desired property changes"""
    print(f"\nReceived twin patch: {patch}")

    if "telemetryInterval" in patch:
        global TELEMETRY_INTERVAL
        TELEMETRY_INTERVAL = patch["telemetryInterval"]
        print(f"Updated telemetry interval to {TELEMETRY_INTERVAL} seconds")

    if "temperatureThreshold" in patch:
        global TEMP_THRESHOLD
        TEMP_THRESHOLD = patch["temperatureThreshold"]
        print(f"Updated temperature threshold to {TEMP_THRESHOLD}°C")

def main():
    client = IoTHubDeviceClient.create_from_connection_string(CONNECTION_STRING)
    client.connect()

    # Register twin patch handler
    client.on_twin_desired_properties_patch_received = twin_patch_handler

    # Get initial twin
    twin = client.get_twin()
    print(f"Initial twin: {twin}")

    # ... rest of code
```

**When backend updates desired properties, device automatically receives them!**

---

### Step 3: Device Reports Properties

```python
# Update reported properties
reported_patch = {
    "firmwareVersion": "1.2.3",
    "lastRestart": datetime.utcnow().isoformat(),
    "currentConfig": {
        "telemetryInterval": TELEMETRY_INTERVAL,
        "temperatureThreshold": TEMP_THRESHOLD
    }
}
client.patch_twin_reported_properties(reported_patch)
```

---

## Part 8: Direct Methods (Commands)

### What are Direct Methods?

**Direct Method** = Synchronous RPC from backend → device

**Use cases**:
- Restart device
- Update firmware
- Change operating mode
- Run diagnostics

---

### Step 1: Implement Method Handler on Device

```python
def reboot_method_handler(method_request):
    """Handle reboot command"""
    print("\n🔄 REBOOT COMMAND RECEIVED!")

    # In real device: os.system("reboot")
    print("Simulating reboot...")
    time.sleep(2)

    # Send response
    method_response = MethodResponse.create_from_method_request(
        method_request,
        status=200,
        payload={"result": "Reboot successful", "restartTime": datetime.utcnow().isoformat()}
    )
    return method_response

def main():
    client = IoTHubDeviceClient.create_from_connection_string(CONNECTION_STRING)
    client.connect()

    # Register method handler
    client.on_method_request_received = reboot_method_handler

    # ... rest of code
```

---

### Step 2: Invoke Method from Backend

```bash
az iot hub invoke-device-method \
  --hub-name $IOT_HUB_NAME \
  --device-id pump001 \
  --method-name reboot \
  --method-payload '{"reason": "Firmware update"}'
```

**Response**:
```json
{
  "payload": {
    "result": "Reboot successful",
    "restartTime": "2024-01-15T10:35:00.000Z"
  },
  "status": 200
}
```

---

## Part 9: Best Practices

### 1. Error Handling

```python
from azure.iot.device.exceptions import ConnectionFailedError, CredentialError

try:
    client.connect()
except ConnectionFailedError:
    print("Connection failed - check network")
except CredentialError:
    print("Authentication failed - check credentials")
```

### 2. Retry Logic

```python
from tenacity import retry, stop_after_attempt, wait_exponential

@retry(stop=stop_after_attempt(3), wait=wait_exponential(multiplier=1, min=4, max=10))
def send_message(client, message):
    client.send_message(message)
```

### 3. Message Batching

```python
# Instead of sending 100 individual messages
# Send 1 message with array of 100 readings
batch = [create_telemetry() for _ in range(100)]
message = Message(json.dumps({"readings": batch}))
client.send_message(message)
```

**Savings**: 99 fewer IoT Hub messages!

### 4. Compression

```python
import gzip
import base64

telemetry_json = json.dumps(telemetry)
compressed = gzip.compress(telemetry_json.encode())
encoded = base64.b64encode(compressed).decode()

message = Message(encoded)
message.custom_properties["encoding"] = "gzip"
```

**Savings**: 70-80% bandwidth reduction

---

## Part 10: Cleanup

```bash
# Delete resource group (deletes everything)
az group delete --name $RESOURCE_GROUP --yes --no-wait
```

---

## Summary

You learned:
- ✅ IoT Hub basics and device connectivity
- ✅ MQTT, AMQP, HTTPS protocols
- ✅ Device authentication (SAS, X.509)
- ✅ Sending telemetry from devices
- ✅ Message routing to storage
- ✅ Device twins for configuration
- ✅ Direct methods for commands
- ✅ Best practices for production

---

## Next Steps

- ✅ Tutorial 2: Stream Processing with Stream Analytics
- ✅ Tutorial 3: ML Training for Predictive Maintenance
- ✅ Tutorial 4: MLOps Pipeline Setup

---

## Common Issues & Solutions

### Issue: "Device not found"
**Solution**: Check device ID spelling, verify device was created

### Issue: "Unauthorized"
**Solution**: Verify connection string, check SAS token expiration

### Issue: "Message too large"
**Solution**: IoT Hub limit is 256 KB, use compression or split messages

### Issue: "Throttling"
**Solution**: Reduce message frequency or upgrade IoT Hub tier

---

## Interview Questions to Prepare

1. **Explain MQTT vs AMQP. When would you use each?**
2. **How does device authentication work in IoT Hub?**
3. **What is a device twin and why is it useful?**
4. **How would you handle offline devices?**
5. **Explain message routing and give examples.**
6. **How would you scale to 1 million devices?**
7. **What security measures would you implement?**

**Prepare answers using knowledge from this tutorial!**

---

**Questions?** Create an issue or discussion in the repo!
