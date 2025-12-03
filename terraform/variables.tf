# This file can be used to override default values from data.tf
# Currently, all configuration is driven by data.tf (data-as-code approach)
# You can add variables here if you need to parameterize certain values

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string
  default     = "dev"
}

variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}
