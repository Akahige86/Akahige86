variable "name" {
  description = "Name of the load balancer"
  type        = string
}

variable "location" {
  description = "Azure region for the load balancer"
  type        = string
}

variable "resource_group_name" {
  description = "Name of the resource group"
  type        = string
}

variable "type" {
  description = "Type of load balancer (public or private)"
  type        = string
  validation {
    condition     = contains(["public", "private"], var.type)
    error_message = "Type must be either public or private."
  }
}

variable "subnet_id" {
  description = "Subnet ID for private load balancer"
  type        = string
  default     = null
}

variable "health_probes" {
  description = "Map of health probes"
  type = map(object({
    name         = string
    protocol     = string
    port         = number
    request_path = optional(string)
  }))
  default = {}
}

variable "lb_rules" {
  description = "Map of load balancer rules"
  type = map(object({
    name          = string
    protocol      = string
    frontend_port = number
    backend_port  = number
    probe_key     = string
  }))
  default = {}
}

variable "tags" {
  description = "Tags to apply to the load balancer"
  type        = map(string)
  default     = {}
}
