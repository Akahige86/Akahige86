variable "server_name" {
  description = "Name of the SQL server"
  type        = string
}

variable "location" {
  description = "Azure region for the SQL server"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "server_version" {
  description = "Version of the SQL server"
  type        = string
  default     = "12.0"
}

variable "administrator_login" {
  description = "Administrator login for the SQL server"
  type        = string
}

variable "administrator_login_password" {
  description = "Administrator password for the SQL server"
  type        = string
  sensitive   = true
}

variable "minimum_tls_version" {
  description = "Minimum TLS version"
  type        = string
  default     = "1.2"
}

variable "azuread_administrator" {
  description = "Azure AD administrator configuration"
  type = object({
    login_username = string
    object_id      = string
  })
  default = null
}

variable "databases" {
  description = "Map of databases to create"
  type = map(object({
    name           = string
    collation      = optional(string)
    license_type   = optional(string)
    max_size_gb    = optional(number)
    read_scale     = optional(bool)
    sku_name       = optional(string)
    zone_redundant = optional(bool)
    tags           = optional(map(string))
  }))
  default = {}
}

variable "firewall_rules" {
  description = "Map of firewall rules"
  type = map(object({
    name             = string
    start_ip_address = string
    end_ip_address   = string
  }))
  default = {}
}

variable "virtual_network_rules" {
  description = "Map of virtual network rules"
  type = map(object({
    name      = string
    subnet_id = string
  }))
  default = {}
}

variable "tags" {
  description = "Tags to apply to the SQL server"
  type        = map(string)
  default     = {}
}
