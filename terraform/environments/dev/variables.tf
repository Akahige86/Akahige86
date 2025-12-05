variable "location" {
  description = "Azure region for resources"
  type        = string
  default     = "eastus"
}

variable "owner_email" {
  description = "Email of the project owner"
  type        = string
  default     = "devops@example.com"
}

variable "aks_node_count" {
  description = "Initial number of nodes in AKS cluster"
  type        = number
  default     = 3
}

variable "aks_node_size" {
  description = "VM size for AKS nodes"
  type        = string
  default     = "Standard_D4s_v3"

  validation {
    condition     = can(regex("^Standard_", var.aks_node_size))
    error_message = "AKS node size must be a valid Azure VM size starting with 'Standard_'"
  }
}

variable "aks_min_nodes" {
  description = "Minimum number of nodes when auto-scaling"
  type        = number
  default     = 2
}

variable "aks_max_nodes" {
  description = "Maximum number of nodes when auto-scaling"
  type        = number
  default     = 10
}

variable "enable_azure_openai" {
  description = "Enable Azure OpenAI service deployment"
  type        = bool
  default     = true
}

variable "openai_deployments" {
  description = "Azure OpenAI model deployments"
  type = map(object({
    model_name = string
    model_version = string
    scale_type = string
    capacity = number
  }))
  default = {
    gpt4 = {
      model_name    = "gpt-4"
      model_version = "1106-Preview"
      scale_type    = "Standard"
      capacity      = 10
    }
    embeddings = {
      model_name    = "text-embedding-ada-002"
      model_version = "2"
      scale_type    = "Standard"
      capacity      = 10
    }
  }
}

variable "enable_private_cluster" {
  description = "Enable private AKS cluster"
  type        = bool
  default     = false # Set to true for production
}

variable "enable_azure_policy" {
  description = "Enable Azure Policy for AKS"
  type        = bool
  default     = true
}

variable "enable_oms_agent" {
  description = "Enable OMS agent for monitoring"
  type        = bool
  default     = true
}
