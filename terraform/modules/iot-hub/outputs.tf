# Outputs for IoT Hub Module

output "id" {
  description = "IoT Hub ID"
  value       = azurerm_iothub.main.id
}

output "name" {
  description = "IoT Hub name"
  value       = azurerm_iothub.main.name
}

output "hostname" {
  description = "IoT Hub hostname"
  value       = azurerm_iothub.main.hostname
}

output "event_hub_events_endpoint" {
  description = "Event Hub-compatible endpoint for device telemetry"
  value       = azurerm_iothub.main.event_hub_events_endpoint
}

output "event_hub_events_path" {
  description = "Event Hub-compatible path for device telemetry"
  value       = azurerm_iothub.main.event_hub_events_path
}

output "event_hub_operations_endpoint" {
  description = "Event Hub-compatible endpoint for operations monitoring"
  value       = azurerm_iothub.main.event_hub_operations_endpoint
}

output "shared_access_policy" {
  description = "Shared access policy details"
  value = {
    key_name               = azurerm_iothub.main.shared_access_policy[0].key_name
    primary_key            = azurerm_iothub.main.shared_access_policy[0].primary_key
    secondary_key          = azurerm_iothub.main.shared_access_policy[0].secondary_key
    primary_connection_string   = azurerm_iothub.main.shared_access_policy[0].primary_connection_string
    secondary_connection_string = azurerm_iothub.main.shared_access_policy[0].secondary_connection_string
  }
  sensitive = true
}

output "dps_id" {
  description = "Device Provisioning Service ID"
  value       = var.enable_dps ? azurerm_iothub_dps.main[0].id : null
}

output "dps_name" {
  description = "Device Provisioning Service name"
  value       = var.enable_dps ? azurerm_iothub_dps.main[0].name : null
}

output "identity" {
  description = "Managed identity details"
  value = {
    principal_id = azurerm_iothub.main.identity[0].principal_id
    tenant_id    = azurerm_iothub.main.identity[0].tenant_id
  }
}

output "consumer_groups" {
  description = "Created consumer groups"
  value       = [for cg in azurerm_iothub_consumer_group.groups : cg.name]
}
