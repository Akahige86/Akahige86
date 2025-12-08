# Variables for IoT Hub Module

variable "name" {
  description = "Name of the IoT Hub"
  type        = string
  validation {
    condition     = length(var.name) >= 3 && length(var.name) <= 50
    error_message = "IoT Hub name must be between 3 and 50 characters."
  }
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "sku_name" {
  description = "IoT Hub SKU (F1, S1, S2, S3)"
  type        = string
  default     = "S1"
  validation {
    condition     = contains(["F1", "S1", "S2", "S3"], var.sku_name)
    error_message = "SKU must be F1, S1, S2, or S3."
  }
}

variable "sku_capacity" {
  description = "Number of IoT Hub units (1 for F1, 1-200 for S1/S2/S3)"
  type        = number
  default     = 1
  validation {
    condition     = var.sku_capacity >= 1 && var.sku_capacity <= 200
    error_message = "Capacity must be between 1 and 200."
  }
}

variable "storage_endpoints" {
  description = "Storage container endpoints for message routing"
  type = list(object({
    name               = string
    connection_string  = string
    container_name     = string
    batch_frequency    = number
    max_chunk_size     = number
    encoding           = string
    file_name_format   = string
  }))
  default = []
}

variable "eventhub_endpoints" {
  description = "Event Hub endpoints for message routing"
  type = list(object({
    name              = string
    connection_string = string
  }))
  default = []
}

variable "routes" {
  description = "Message routes"
  type = list(object({
    name           = string
    source         = string
    condition      = string
    endpoint_names = list(string)
    enabled        = bool
  }))
  default = []
}

variable "fallback_route_enabled" {
  description = "Enable fallback route (sends unrouted messages to events endpoint)"
  type        = bool
  default     = true
}

variable "file_upload_storage_connection_string" {
  description = "Storage account connection string for file uploads"
  type        = string
  default     = ""
  sensitive   = true
}

variable "file_upload_container_name" {
  description = "Container name for file uploads"
  type        = string
  default     = "device-uploads"
}

variable "enrichments" {
  description = "Message enrichments (add metadata to messages)"
  type = list(object({
    key            = string
    value          = string
    endpoint_names = list(string)
  }))
  default = []
}

variable "consumer_groups" {
  description = "List of consumer group names"
  type        = list(string)
  default = [
    "stream-analytics",
    "data-factory",
    "monitoring"
  ]
}

variable "enable_dps" {
  description = "Enable Device Provisioning Service"
  type        = bool
  default     = false
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID for diagnostics"
  type        = string
}

variable "enable_alerts" {
  description = "Enable monitoring alerts"
  type        = bool
  default     = true
}

variable "action_group_id" {
  description = "Action group ID for alerts"
  type        = string
  default     = ""
}

variable "min_connected_devices" {
  description = "Minimum number of connected devices before alerting"
  type        = number
  default     = 10
}

variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default     = {}
}
