variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
}

variable "environment" {
  description = "Environment name"
  type        = string
}

variable "project_name" {
  description = "Project name"
  type        = string
}

variable "sku" {
  description = "SKU for ACR"
  type        = string
  default     = "Premium" # Required for geo-replication and private endpoints
}

variable "retention_days" {
  description = "Number of days to retain images"
  type        = number
  default     = 30
}

variable "allowed_ips" {
  description = "List of allowed IP ranges"
  type        = list(string)
  default     = []
}

variable "georeplications" {
  description = "List of regions for geo-replication"
  type = list(object({
    location = string
  }))
  default = [
    { location = "westus2" },
    { location = "northeurope" }
  ]
}

variable "enable_private_endpoint" {
  description = "Enable private endpoint for ACR"
  type        = bool
  default     = false
}

variable "private_endpoint_subnet_id" {
  description = "Subnet ID for private endpoint"
  type        = string
  default     = null
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
