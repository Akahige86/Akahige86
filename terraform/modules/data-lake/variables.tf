variable "name" {
  description = "Storage account name (must be globally unique, 3-24 lowercase alphanumeric)"
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9]{3,24}$", var.name))
    error_message = "Name must be 3-24 lowercase alphanumeric characters."
  }
}

variable "resource_group_name" {
  description = "Resource group name"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "environment" {
  description = "Environment (dev, staging, prod)"
  type        = string
}

variable "account_tier" {
  description = "Storage account tier (Standard or Premium)"
  type        = string
  default     = "Standard"
}

variable "replication_type" {
  description = "Replication type (LRS, GRS, RAGRS, ZRS, GZRS, RAGZRS)"
  type        = string
  default     = "LRS"
}

variable "soft_delete_retention_days" {
  description = "Number of days to retain soft-deleted blobs"
  type        = number
  default     = 7
}

variable "enable_private_endpoint" {
  description = "Enable private endpoint for secure access"
  type        = bool
  default     = false
}

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for private endpoint"
  type        = string
  default     = ""
}

variable "private_dns_zone_id_blob" {
  description = "Private DNS zone ID for blob"
  type        = string
  default     = ""
}

variable "private_dns_zone_id_dfs" {
  description = "Private DNS zone ID for DFS"
  type        = string
  default     = ""
}

variable "allowed_ip_addresses" {
  description = "List of allowed IP addresses"
  type        = list(string)
  default     = []
}

variable "allowed_subnet_ids" {
  description = "List of allowed subnet IDs"
  type        = list(string)
  default     = []
}

variable "additional_containers" {
  description = "Additional containers to create"
  type        = list(string)
  default     = ["models", "logs", "temp"]
}

variable "data_contributor_principal_ids" {
  description = "List of principal IDs to grant Storage Blob Data Contributor role"
  type        = list(string)
  default     = []
}

variable "data_reader_principal_ids" {
  description = "List of principal IDs to grant Storage Blob Data Reader role"
  type        = list(string)
  default     = []
}

variable "log_analytics_workspace_id" {
  description = "Log Analytics workspace ID"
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

variable "egress_threshold_bytes" {
  description = "Threshold for egress alert (bytes)"
  type        = number
  default     = 107374182400  # 100 GB
}

variable "latency_threshold_ms" {
  description = "Threshold for latency alert (milliseconds)"
  type        = number
  default     = 1000
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
