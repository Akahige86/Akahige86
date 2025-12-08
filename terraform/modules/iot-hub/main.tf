# Azure IoT Hub Module
# This module creates an IoT Hub with device provisioning, message routing, and monitoring

terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.80"
    }
  }
}

# IoT Hub
resource "azurerm_iothub" "main" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku {
    name     = var.sku_name
    capacity = var.sku_capacity
  }

  # Endpoints for message routing
  dynamic "endpoint" {
    for_each = var.storage_endpoints
    content {
      type                       = "AzureIotHub.StorageContainer"
      connection_string          = endpoint.value.connection_string
      name                       = endpoint.value.name
      batch_frequency_in_seconds = endpoint.value.batch_frequency
      max_chunk_size_in_bytes    = endpoint.value.max_chunk_size
      container_name             = endpoint.value.container_name
      encoding                   = endpoint.value.encoding
      file_name_format           = endpoint.value.file_name_format
    }
  }

  dynamic "endpoint" {
    for_each = var.eventhub_endpoints
    content {
      type              = "AzureIotHub.EventHub"
      connection_string = endpoint.value.connection_string
      name              = endpoint.value.name
    }
  }

  # Message routes
  dynamic "route" {
    for_each = var.routes
    content {
      name           = route.value.name
      source         = route.value.source
      condition      = route.value.condition
      endpoint_names = route.value.endpoint_names
      enabled        = route.value.enabled
    }
  }

  # Fallback route (default route)
  fallback_route {
    source         = "DeviceMessages"
    condition      = "true"
    endpoint_names = ["events"]
    enabled        = var.fallback_route_enabled
  }

  # File upload settings (for device firmware updates, etc.)
  file_upload {
    connection_string  = var.file_upload_storage_connection_string
    container_name     = var.file_upload_container_name
    notifications      = true
    max_delivery_count = 10
    default_ttl        = "PT1H"
    lock_duration      = "PT1M"
  }

  # Enrichments (add metadata to messages)
  dynamic "enrichment" {
    for_each = var.enrichments
    content {
      key            = enrichment.value.key
      value          = enrichment.value.value
      endpoint_names = enrichment.value.endpoint_names
    }
  }

  # Cloud to device messaging
  cloud_to_device {
    max_delivery_count = 10
    default_ttl        = "PT1H"

    feedback {
      time_to_live       = "PT1H"
      max_delivery_count = 10
      lock_duration      = "PT60S"
    }
  }

  # Enable system-assigned managed identity
  identity {
    type = "SystemAssigned"
  }

  tags = merge(
    var.tags,
    {
      "terraform"   = "true"
      "module"      = "iot-hub"
      "environment" = var.environment
    }
  )
}

# Device Provisioning Service (DPS) - for zero-touch provisioning
resource "azurerm_iothub_dps" "main" {
  count               = var.enable_dps ? 1 : 0
  name                = "${var.name}-dps"
  resource_group_name = var.resource_group_name
  location            = var.location
  allocation_policy   = "Hashed"

  sku {
    name     = "S1"
    capacity = 1
  }

  linked_hub {
    connection_string = azurerm_iothub.main.shared_access_policy[0].primary_connection_string
    location          = var.location
  }

  tags = merge(
    var.tags,
    {
      "terraform"   = "true"
      "module"      = "iot-hub-dps"
      "environment" = var.environment
    }
  )
}

# Consumer groups (for parallel processing)
resource "azurerm_iothub_consumer_group" "groups" {
  for_each            = toset(var.consumer_groups)
  name                = each.value
  iothub_name         = azurerm_iothub.main.name
  eventhub_endpoint   = "events"
  resource_group_name = var.resource_group_name
}

# Diagnostic settings (for monitoring)
resource "azurerm_monitor_diagnostic_setting" "main" {
  name                       = "${var.name}-diagnostics"
  target_resource_id         = azurerm_iothub.main.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  # Logs
  enabled_log {
    category = "Connections"
  }

  enabled_log {
    category = "DeviceTelemetry"
  }

  enabled_log {
    category = "C2DCommands"
  }

  enabled_log {
    category = "DeviceIdentityOperations"
  }

  enabled_log {
    category = "FileUploadOperations"
  }

  enabled_log {
    category = "Routes"
  }

  # Metrics
  metric {
    category = "AllMetrics"
    enabled  = true
  }
}

# Alerts for critical metrics
resource "azurerm_monitor_metric_alert" "high_throttle" {
  count               = var.enable_alerts ? 1 : 0
  name                = "${var.name}-high-throttle-alert"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_iothub.main.id]
  description         = "Alert when IoT Hub throttling is high"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_namespace = "Microsoft.Devices/IotHubs"
    metric_name      = "d2c.telemetry.ingress.sendThrottle"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 10
  }

  action {
    action_group_id = var.action_group_id
  }

  tags = var.tags
}

resource "azurerm_monitor_metric_alert" "device_disconnect" {
  count               = var.enable_alerts ? 1 : 0
  name                = "${var.name}-device-disconnect-alert"
  resource_group_name = var.resource_group_name
  scopes              = [azurerm_iothub.main.id]
  description         = "Alert when devices disconnect"
  severity            = 3
  frequency           = "PT5M"
  window_size         = "PT15M"

  criteria {
    metric_namespace = "Microsoft.Devices/IotHubs"
    metric_name      = "devices.connectedDevices.allProtocol"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = var.min_connected_devices
  }

  action {
    action_group_id = var.action_group_id
  }

  tags = var.tags
}
