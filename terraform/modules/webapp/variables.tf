variable "name" {
  description = "Name of the web app"
  type        = string
}

variable "location" {
  description = "Azure region for the web app"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "os_type" {
  description = "Operating system type (Linux or Windows)"
  type        = string
  validation {
    condition     = contains(["Linux", "Windows"], var.os_type)
    error_message = "OS type must be either Linux or Windows."
  }
}

variable "sku_name" {
  description = "SKU name for the app service plan"
  type        = string
  default     = "B1"
}

variable "always_on" {
  description = "Should the app be loaded at all times"
  type        = bool
  default     = false
}

variable "application_stack" {
  description = "Application stack configuration"
  type        = map(string)
  default     = null
}

variable "app_settings" {
  description = "Map of app settings"
  type        = map(string)
  default     = {}
}

variable "tags" {
  description = "Tags to apply to the web app"
  type        = map(string)
  default     = {}
}
