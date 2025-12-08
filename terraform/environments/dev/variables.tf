# Variables for Development Environment

variable "azure_location" {
  description = "Azure region for deployment"
  type        = string
  default     = "East US"
}

variable "admin_source_ip" {
  description = "Source IP address for admin access"
  type        = string
  default     = "0.0.0.0/0" # CHANGE THIS! Use your actual IP in production
}

variable "admin_username" {
  description = "Admin username for the VM"
  type        = string
  default     = "foremanadmin"
}

variable "ssh_public_key" {
  description = "SSH public key for VM access"
  type        = string
  # Set this via environment variable: TF_VAR_ssh_public_key
  # Or via terraform.tfvars file
}

variable "foreman_version" {
  description = "Foreman version to install"
  type        = string
  default     = "3.9"
}

variable "katello_version" {
  description = "Katello version to install"
  type        = string
  default     = "4.11"
}

variable "foreman_fqdn" {
  description = "Fully qualified domain name for Foreman"
  type        = string
  # Set this via environment variable: TF_VAR_foreman_fqdn
  # Example: "foreman-dev.example.com"
}

variable "foreman_admin_password" {
  description = "Admin password for Foreman"
  type        = string
  sensitive   = true
  # Set this via environment variable: TF_VAR_foreman_admin_password
}

variable "owner_email" {
  description = "Email of the resource owner"
  type        = string
  default     = "devops@example.com"
}
