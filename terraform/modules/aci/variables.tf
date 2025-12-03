variable "name" {
  description = "Name of the container group"
  type        = string
}

variable "location" {
  description = "Azure region for the container group"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "os_type" {
  description = "Operating system type (Linux or Windows)"
  type        = string
  default     = "Linux"
  validation {
    condition     = contains(["Linux", "Windows"], var.os_type)
    error_message = "OS type must be either Linux or Windows."
  }
}

variable "dns_name_label" {
  description = "DNS name label for the container group"
  type        = string
  default     = null
}

variable "ip_address_type" {
  description = "IP address type (Public or Private)"
  type        = string
  default     = "Public"
}

variable "subnet_ids" {
  description = "List of subnet IDs for private IP"
  type        = list(string)
  default     = null
}

variable "containers" {
  description = "Map of containers to create"
  type = map(object({
    name                         = string
    image                        = string
    cpu                          = number
    memory                       = number
    ports                        = optional(list(object({
      port     = number
      protocol = optional(string)
    })))
    environment_variables        = optional(map(string))
    secure_environment_variables = optional(map(string))
  }))
}

variable "image_registry_credential" {
  description = "Image registry credentials"
  type = object({
    server   = string
    username = string
    password = string
  })
  default   = null
  sensitive = true
}

variable "tags" {
  description = "Tags to apply to the container group"
  type        = map(string)
  default     = {}
}
