# Variables for Foreman/Katello Terraform Module

variable "cloud_provider" {
  description = "Cloud provider to use (azure, aws, gcp, or local)"
  type        = string
  default     = "azure"

  validation {
    condition     = contains(["azure", "aws", "gcp", "local"], var.cloud_provider)
    error_message = "Cloud provider must be azure, aws, gcp, or local."
  }
}

variable "environment" {
  description = "Environment name (dev, staging, prod)"
  type        = string

  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "Environment must be dev, staging, or prod."
  }
}

variable "resource_prefix" {
  description = "Prefix for all resource names"
  type        = string
  default     = "foreman"
}

# Azure-specific variables
variable "azure_location" {
  description = "Azure region for resources"
  type        = string
  default     = "East US"
}

variable "azure_tenant_id" {
  description = "Azure tenant ID for Key Vault"
  type        = string
  default     = ""
}

# Network variables
variable "vnet_cidr" {
  description = "CIDR block for VNet"
  type        = string
  default     = "10.0.0.0/16"
}

variable "subnet_cidr" {
  description = "CIDR block for subnet"
  type        = string
  default     = "10.0.1.0/24"
}

variable "admin_source_ip" {
  description = "Source IP address for admin access (use 0.0.0.0/0 for testing only)"
  type        = string
  default     = "0.0.0.0/0" # CHANGE THIS IN PRODUCTION!
}

variable "managed_hosts_cidr" {
  description = "CIDR block for managed hosts to communicate with Foreman"
  type        = string
  default     = "10.0.0.0/8"
}

# VM Configuration
variable "vm_size" {
  description = "Azure VM size for Foreman server"
  type        = string
  default     = "Standard_D4s_v3" # 4 vCPUs, 16 GB RAM - minimum recommended

  # Foreman/Katello requirements:
  # Minimum: 4 cores, 16GB RAM
  # Recommended: 8 cores, 32GB RAM
  # Production: 16+ cores, 64GB+ RAM
}

variable "admin_username" {
  description = "Admin username for VM"
  type        = string
  default     = "foremanadmin"
}

variable "ssh_public_key" {
  description = "SSH public key content (if not using ssh_public_key_path)"
  type        = string
  default     = ""
}

variable "ssh_public_key_path" {
  description = "Path to SSH public key file"
  type        = string
  default     = "~/.ssh/id_rsa.pub"
}

# Disk Configuration
variable "os_disk_type" {
  description = "OS disk type (Standard_LRS, Premium_LRS, StandardSSD_LRS)"
  type        = string
  default     = "Premium_LRS"
}

variable "os_disk_size_gb" {
  description = "OS disk size in GB"
  type        = number
  default     = 128
}

variable "data_disk_type" {
  description = "Data disk type for Foreman data"
  type        = string
  default     = "Premium_LRS"
}

variable "data_disk_size_gb" {
  description = "Data disk size in GB (for /var/lib/pulp and other Katello data)"
  type        = number
  default     = 500

  validation {
    condition     = var.data_disk_size_gb >= 200
    error_message = "Data disk must be at least 200 GB for Katello content."
  }
}

# RHEL Configuration
variable "rhel_version" {
  description = "RHEL version SKU (8-lvm-gen2, 9-lvm-gen2)"
  type        = string
  default     = "9-lvm-gen2"

  validation {
    condition     = contains(["8-lvm-gen2", "9-lvm-gen2"], var.rhel_version)
    error_message = "RHEL version must be 8-lvm-gen2 or 9-lvm-gen2."
  }
}

# Foreman/Katello Configuration
variable "foreman_version" {
  description = "Foreman version to install"
  type        = string
  default     = "3.9" # Latest stable as of 2024
}

variable "katello_version" {
  description = "Katello version to install"
  type        = string
  default     = "4.11" # Compatible with Foreman 3.9
}

variable "foreman_fqdn" {
  description = "Fully qualified domain name for Foreman server"
  type        = string
}

variable "foreman_hostname" {
  description = "Hostname portion of FQDN"
  type        = string
  default     = "foreman"
}

variable "foreman_admin_password" {
  description = "Admin password for Foreman (store in Azure Key Vault)"
  type        = string
  sensitive   = true
}

# DNS Configuration
variable "create_dns_zone" {
  description = "Whether to create Azure DNS zone"
  type        = bool
  default     = false
}

variable "dns_zone_name" {
  description = "DNS zone name (if create_dns_zone is true)"
  type        = string
  default     = ""
}

# Optional Features
variable "enable_puppet" {
  description = "Enable Puppet integration"
  type        = bool
  default     = false
}

variable "enable_ansible" {
  description = "Enable Ansible integration"
  type        = bool
  default     = true
}

variable "enable_remote_execution" {
  description = "Enable remote execution plugin"
  type        = bool
  default     = true
}

variable "enable_openscap" {
  description = "Enable OpenSCAP plugin for compliance"
  type        = bool
  default     = true
}

# Key Vault Configuration
variable "create_key_vault" {
  description = "Whether to create Azure Key Vault for secrets"
  type        = bool
  default     = true
}

# Backup Configuration
variable "enable_backup" {
  description = "Enable Azure Backup for VM"
  type        = bool
  default     = true
}

variable "backup_retention_days" {
  description = "Backup retention in days"
  type        = number
  default     = 30
}

# Monitoring Configuration
variable "enable_monitoring" {
  description = "Enable Azure Monitor"
  type        = bool
  default     = true
}

# Tags
variable "tags" {
  description = "Tags to apply to all resources"
  type        = map(string)
  default = {
    "Project"     = "Foreman-Katello"
    "ManagedBy"   = "Terraform"
    "CostCenter"  = "Infrastructure"
    "Automation"  = "Ansible"
  }
}

# High Availability Configuration (for future expansion)
variable "enable_ha" {
  description = "Enable high availability configuration (multiple nodes)"
  type        = bool
  default     = false
}

variable "ha_node_count" {
  description = "Number of nodes in HA cluster"
  type        = number
  default     = 2

  validation {
    condition     = var.ha_node_count >= 2 || !var.enable_ha
    error_message = "HA requires at least 2 nodes."
  }
}

# Database Configuration
variable "use_external_database" {
  description = "Use external PostgreSQL database (Azure Database for PostgreSQL)"
  type        = bool
  default     = false
}

variable "database_sku" {
  description = "Azure Database for PostgreSQL SKU"
  type        = string
  default     = "GP_Gen5_4" # General Purpose, Gen5, 4 cores
}

# Content Proxy Configuration
variable "deploy_content_proxies" {
  description = "Deploy Foreman Smart Proxies for content distribution"
  type        = bool
  default     = false
}

variable "content_proxy_count" {
  description = "Number of content proxies to deploy"
  type        = number
  default     = 0
}
