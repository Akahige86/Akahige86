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

variable "storage_account_id" {
  description = "Storage account ID for ML workspace"
  type        = string
}

variable "key_vault_id" {
  description = "Key Vault ID for ML workspace"
  type        = string
}

variable "application_insights_id" {
  description = "Application Insights ID for ML workspace"
  type        = string
}

variable "container_registry_id" {
  description = "Container Registry ID for ML workspace"
  type        = string
}

variable "ssh_public_key" {
  description = "SSH public key for compute instances"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABgQC..."
}

variable "tags" {
  description = "Tags to apply to resources"
  type        = map(string)
  default     = {}
}
