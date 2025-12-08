# IoT Hub Terraform Module

This module creates an Azure IoT Hub with advanced features for device management, message routing, and monitoring.

## Features

- ✅ IoT Hub with customizable SKU
- ✅ Message routing to multiple endpoints (Storage, Event Hub)
- ✅ Device Provisioning Service (optional)
- ✅ Consumer groups for parallel processing
- ✅ Message enrichments
- ✅ File upload configuration
- ✅ Diagnostic settings and monitoring alerts
- ✅ Managed identity

## Usage

```hcl
module "iot_hub" {
  source = "../../modules/iot-hub"

  name                = "iot-hub-manufacturing-dev"
  resource_group_name = azurerm_resource_group.main.name
  location            = azurerm_resource_group.main.location
  environment         = "dev"

  # SKU Configuration
  sku_name     = "S1"
  sku_capacity = 1

  # Message Routing
  storage_endpoints = [
    {
      name               = "telemetry-storage"
      connection_string  = azurerm_storage_account.main.primary_connection_string
      container_name     = "telemetry"
      batch_frequency    = 60
      max_chunk_size     = 10485760  # 10 MB
      encoding           = "JSON"
      file_name_format   = "{iothub}/{partition}/{YYYY}/{MM}/{DD}/{HH}/{mm}"
    }
  ]

  eventhub_endpoints = [
    {
      name              = "telemetry-eventhub"
      connection_string = azurerm_eventhub_authorization_rule.sender.primary_connection_string
    }
  ]

  routes = [
    {
      name           = "TelemetryToStorage"
      source         = "DeviceMessages"
      condition      = "messageType = 'telemetry'"
      endpoint_names = ["telemetry-storage"]
      enabled        = true
    },
    {
      name           = "AlertsToEventHub"
      source         = "DeviceMessages"
      condition      = "alert = 'high_temperature' OR alert = 'high_vibration'"
      endpoint_names = ["telemetry-eventhub"]
      enabled        = true
    }
  ]

  # Enrichments (add metadata to all messages)
  enrichments = [
    {
      key            = "environment"
      value          = "dev"
      endpoint_names = ["telemetry-storage", "telemetry-eventhub"]
    },
    {
      key            = "iotHubName"
      value          = "$iothubname"
      endpoint_names = ["telemetry-storage"]
    }
  ]

  # Consumer Groups
  consumer_groups = [
    "stream-analytics",
    "data-factory",
    "monitoring",
    "ml-training"
  ]

  # Device Provisioning Service
  enable_dps = true

  # Monitoring
  log_analytics_workspace_id = azurerm_log_analytics_workspace.main.id
  enable_alerts              = true
  action_group_id            = azurerm_monitor_action_group.main.id
  min_connected_devices      = 100

  tags = {
    Project     = "Smart Manufacturing"
    CostCenter  = "Engineering"
    ManagedBy   = "Terraform"
  }
}
```

## Routing Query Examples

### Route by Message Type
```hcl
condition = "messageType = 'telemetry'"
```

### Route Critical Alerts
```hcl
condition = "alert = 'critical' OR temperature > 80"
```

### Route by Device ID Pattern
```hcl
condition = "deviceId LIKE 'pump%'"
```

### Route by Message Body (requires content type)
```hcl
condition = "$body.temperature > 70 AND $body.vibration > 5"
```

### Complex Conditions
```hcl
condition = "(deviceId IN ['device1', 'device2']) AND (messageType = 'telemetry' OR messageType = 'alert')"
```

## Consumer Groups Explained

**Consumer Groups** allow multiple applications to read from IoT Hub independently:

- `stream-analytics`: Real-time processing
- `data-factory`: Batch ETL jobs
- `monitoring`: Monitoring dashboards
- `ml-training`: ML model training

Each consumer group maintains its own offset (read position), so they don't interfere with each other.

## Message Enrichments

Enrichments add metadata to messages automatically:

| Key | Value | Description |
|-----|-------|-------------|
| `environment` | `dev` | Static value |
| `$iothubname` | `<hub-name>` | Dynamic value from IoT Hub |
| `$twin.tags.location` | `<location>` | Value from device twin |

## SKU Selection Guide

| SKU | Messages/Day | Cost/Month | Use Case |
|-----|--------------|------------|----------|
| **F1** | 8,000 | Free | Learning, testing |
| **S1** | 400,000 | $25 | Small deployments (<1k devices) |
| **S2** | 6,000,000 | $250 | Medium deployments (<10k devices) |
| **S3** | 300,000,000 | $2,500 | Large deployments (>10k devices) |

**Formula**: Messages/day = devices × messages/device/day

Example: 1000 devices × 1 msg/sec × 86400 sec/day = 86.4M msgs/day → **S3 tier**

## Monitoring Alerts

This module creates alerts for:

### High Throttling Alert
- **Metric**: `d2c.telemetry.ingress.sendThrottle`
- **Threshold**: > 10 throttled messages
- **Action**: Check if you need to scale up

### Device Disconnect Alert
- **Metric**: `devices.connectedDevices.allProtocol`
- **Threshold**: < `min_connected_devices`
- **Action**: Investigate connectivity issues

## Diagnostic Logs

The module enables these log categories:

- **Connections**: Device connect/disconnect events
- **DeviceTelemetry**: Telemetry messages
- **C2DCommands**: Cloud-to-device commands
- **DeviceIdentityOperations**: Device creation/deletion
- **FileUploadOperations**: File upload events
- **Routes**: Message routing logs

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|----------|
| `name` | IoT Hub name | `string` | - | yes |
| `resource_group_name` | Resource group name | `string` | - | yes |
| `location` | Azure region | `string` | - | yes |
| `environment` | Environment (dev/staging/prod) | `string` | - | yes |
| `sku_name` | IoT Hub SKU | `string` | `S1` | no |
| `sku_capacity` | Number of units | `number` | `1` | no |
| `enable_dps` | Enable Device Provisioning Service | `bool` | `false` | no |
| `consumer_groups` | List of consumer groups | `list(string)` | `["stream-analytics", "data-factory", "monitoring"]` | no |

See [variables.tf](./variables.tf) for complete list.

## Outputs

| Name | Description |
|------|-------------|
| `id` | IoT Hub ID |
| `name` | IoT Hub name |
| `hostname` | IoT Hub hostname |
| `event_hub_events_endpoint` | Event Hub-compatible endpoint |
| `shared_access_policy` | Connection strings and keys (sensitive) |
| `dps_id` | Device Provisioning Service ID |
| `identity` | Managed identity details |

## Interview Preparation

### Common Questions

**Q: When would you use IoT Hub vs Event Hub?**
A: IoT Hub for device management (per-device identity, twins, commands). Event Hub for application events (higher throughput, lower cost, no device management).

**Q: How does message routing work?**
A: Messages are evaluated against route conditions in order. First matching route wins. If no match, goes to fallback route (events endpoint).

**Q: What is a consumer group?**
A: Allows multiple applications to independently read from IoT Hub. Each maintains its own offset (read position).

**Q: How do you handle device authentication?**
A: SAS tokens (simple but less secure) or X.509 certificates (more secure, industry standard). Certificate thumbprints registered in IoT Hub.

**Q: How would you scale to 1 million devices?**
A:
1. Use S3 tier (300M msgs/day per unit)
2. Calculate: 1M devices × msgs/sec × 86400 = daily messages
3. Add IoT Hub units (capacity) as needed
4. Use partitions for parallelism (more partitions = higher throughput)
5. Consider IoT Hub DPS for zero-touch provisioning

## Related Modules

- [event-hub](../event-hub/) - For downstream event streaming
- [stream-analytics](../stream-analytics/) - For real-time processing
- [data-lake](../data-lake/) - For data storage

## License

MIT
