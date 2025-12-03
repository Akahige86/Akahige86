variable "name" {
  description = "Name of the container registry (must be globally unique)"
  type        = string
}

variable "location" {
  description = "Azure region for the container registry"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "sku" {
  description = "SKU for the container registry"
  type        = string
  default     = "Standard"
  validation {
    condition     = contains(["Basic", "Standard", "Premium"], var.sku)
    error_message = "SKU must be Basic, Standard, or Premium."
  }
}

variable "admin_enabled" {
  description = "Enable admin user"
  type        = bool
  default     = false
}

variable "georeplications" {
  description = "List of georeplication configurations"
  type = list(object({
    location                = string
    zone_redundancy_enabled = optional(bool)
    tags                    = optional(map(string))
  }))
  default = []
}

variable "network_rule_set" {
  description = "Network rule set configuration"
  type = object({
    default_action             = string
    ip_rules                   = optional(list(string))
    virtual_network_subnet_ids = optional(list(string))
  })
  default = null
}

variable "tags" {
  description = "Tags to apply to the container registry"
  type        = map(string)
  default     = {}
}
