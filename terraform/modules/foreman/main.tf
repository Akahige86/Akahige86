# Foreman/Katello Server Terraform Module
# This module provisions a Foreman/Katello server on various cloud providers

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.5"
    }
  }
}

# Random suffix for unique resource names
resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

# Resource Group for Foreman/Katello infrastructure
resource "azurerm_resource_group" "foreman" {
  count    = var.cloud_provider == "azure" ? 1 : 0
  name     = "${var.resource_prefix}-foreman-rg-${random_string.suffix.result}"
  location = var.azure_location

  tags = merge(
    var.tags,
    {
      "ManagedBy"   = "Terraform"
      "Component"   = "Foreman-Katello"
      "Environment" = var.environment
    }
  )
}

# Virtual Network for Foreman server
resource "azurerm_virtual_network" "foreman" {
  count               = var.cloud_provider == "azure" ? 1 : 0
  name                = "${var.resource_prefix}-foreman-vnet"
  address_space       = [var.vnet_cidr]
  location            = azurerm_resource_group.foreman[0].location
  resource_group_name = azurerm_resource_group.foreman[0].name

  tags = var.tags
}

# Subnet for Foreman server
resource "azurerm_subnet" "foreman" {
  count                = var.cloud_provider == "azure" ? 1 : 0
  name                 = "${var.resource_prefix}-foreman-subnet"
  resource_group_name  = azurerm_resource_group.foreman[0].name
  virtual_network_name = azurerm_virtual_network.foreman[0].name
  address_prefixes     = [var.subnet_cidr]
}

# Network Security Group for Foreman
resource "azurerm_network_security_group" "foreman" {
  count               = var.cloud_provider == "azure" ? 1 : 0
  name                = "${var.resource_prefix}-foreman-nsg"
  location            = azurerm_resource_group.foreman[0].location
  resource_group_name = azurerm_resource_group.foreman[0].name

  tags = var.tags
}

# NSG Rules for Foreman/Katello
resource "azurerm_network_security_rule" "ssh" {
  count                       = var.cloud_provider == "azure" ? 1 : 0
  name                        = "AllowSSH"
  priority                    = 100
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "22"
  source_address_prefix       = var.admin_source_ip
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.foreman[0].name
  network_security_group_name = azurerm_network_security_group.foreman[0].name
}

resource "azurerm_network_security_rule" "https" {
  count                       = var.cloud_provider == "azure" ? 1 : 0
  name                        = "AllowHTTPS"
  priority                    = 110
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "443"
  source_address_prefix       = var.admin_source_ip
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.foreman[0].name
  network_security_group_name = azurerm_network_security_group.foreman[0].name
}

resource "azurerm_network_security_rule" "http" {
  count                       = var.cloud_provider == "azure" ? 1 : 0
  name                        = "AllowHTTP"
  priority                    = 120
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "80"
  source_address_prefix       = var.admin_source_ip
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.foreman[0].name
  network_security_group_name = azurerm_network_security_group.foreman[0].name
}

# Foreman API port (if different from HTTPS)
resource "azurerm_network_security_rule" "foreman_api" {
  count                       = var.cloud_provider == "azure" ? 1 : 0
  name                        = "AllowForemanAPI"
  priority                    = 130
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "8443"
  source_address_prefix       = var.admin_source_ip
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.foreman[0].name
  network_security_group_name = azurerm_network_security_group.foreman[0].name
}

# Puppet (if enabled)
resource "azurerm_network_security_rule" "puppet" {
  count                       = var.cloud_provider == "azure" && var.enable_puppet ? 1 : 0
  name                        = "AllowPuppet"
  priority                    = 140
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = "8140"
  source_address_prefix       = var.managed_hosts_cidr
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.foreman[0].name
  network_security_group_name = azurerm_network_security_group.foreman[0].name
}

# Public IP for Foreman server
resource "azurerm_public_ip" "foreman" {
  count               = var.cloud_provider == "azure" ? 1 : 0
  name                = "${var.resource_prefix}-foreman-pip"
  location            = azurerm_resource_group.foreman[0].location
  resource_group_name = azurerm_resource_group.foreman[0].name
  allocation_method   = "Static"
  sku                 = "Standard"

  tags = var.tags
}

# Network Interface for Foreman server
resource "azurerm_network_interface" "foreman" {
  count               = var.cloud_provider == "azure" ? 1 : 0
  name                = "${var.resource_prefix}-foreman-nic"
  location            = azurerm_resource_group.foreman[0].location
  resource_group_name = azurerm_resource_group.foreman[0].name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.foreman[0].id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.foreman[0].id
  }

  tags = var.tags
}

# Associate NSG with NIC
resource "azurerm_network_interface_security_group_association" "foreman" {
  count                     = var.cloud_provider == "azure" ? 1 : 0
  network_interface_id      = azurerm_network_interface.foreman[0].id
  network_security_group_id = azurerm_network_security_group.foreman[0].id
}

# Managed Disk for Foreman data
resource "azurerm_managed_disk" "foreman_data" {
  count                = var.cloud_provider == "azure" ? 1 : 0
  name                 = "${var.resource_prefix}-foreman-data-disk"
  location             = azurerm_resource_group.foreman[0].location
  resource_group_name  = azurerm_resource_group.foreman[0].name
  storage_account_type = var.data_disk_type
  create_option        = "Empty"
  disk_size_gb         = var.data_disk_size_gb

  tags = var.tags
}

# Virtual Machine for Foreman/Katello
resource "azurerm_linux_virtual_machine" "foreman" {
  count               = var.cloud_provider == "azure" ? 1 : 0
  name                = "${var.resource_prefix}-foreman-vm"
  location            = azurerm_resource_group.foreman[0].location
  resource_group_name = azurerm_resource_group.foreman[0].name
  size                = var.vm_size
  admin_username      = var.admin_username

  # SSH key authentication
  admin_ssh_key {
    username   = var.admin_username
    public_key = var.ssh_public_key != "" ? var.ssh_public_key : file(var.ssh_public_key_path)
  }

  # Disable password authentication
  disable_password_authentication = true

  network_interface_ids = [
    azurerm_network_interface.foreman[0].id,
  ]

  # OS Disk configuration
  os_disk {
    name                 = "${var.resource_prefix}-foreman-os-disk"
    caching              = "ReadWrite"
    storage_account_type = var.os_disk_type
    disk_size_gb         = var.os_disk_size_gb
  }

  # RHEL 8 or 9 image (Foreman/Katello requirement)
  source_image_reference {
    publisher = "RedHat"
    offer     = "RHEL"
    sku       = var.rhel_version
    version   = "latest"
  }

  # Custom data for initial setup
  custom_data = base64encode(templatefile("${path.module}/templates/cloud-init.yaml", {
    foreman_version = var.foreman_version
    katello_version = var.katello_version
    fqdn            = var.foreman_fqdn
  }))

  # Boot diagnostics
  boot_diagnostics {
    storage_account_uri = null # Use managed storage account
  }

  tags = var.tags
}

# Attach data disk to VM
resource "azurerm_virtual_machine_data_disk_attachment" "foreman" {
  count              = var.cloud_provider == "azure" ? 1 : 0
  managed_disk_id    = azurerm_managed_disk.foreman_data[0].id
  virtual_machine_id = azurerm_linux_virtual_machine.foreman[0].id
  lun                = 0
  caching            = "ReadWrite"
}

# DNS Zone (optional, for custom domain)
resource "azurerm_dns_zone" "foreman" {
  count               = var.cloud_provider == "azure" && var.create_dns_zone ? 1 : 0
  name                = var.dns_zone_name
  resource_group_name = azurerm_resource_group.foreman[0].name

  tags = var.tags
}

# DNS A Record for Foreman
resource "azurerm_dns_a_record" "foreman" {
  count               = var.cloud_provider == "azure" && var.create_dns_zone ? 1 : 0
  name                = var.foreman_hostname
  zone_name           = azurerm_dns_zone.foreman[0].name
  resource_group_name = azurerm_resource_group.foreman[0].name
  ttl                 = 300
  records             = [azurerm_public_ip.foreman[0].ip_address]

  tags = var.tags
}

# Azure Key Vault for secrets (optional)
resource "azurerm_key_vault" "foreman" {
  count                       = var.cloud_provider == "azure" && var.create_key_vault ? 1 : 0
  name                        = "${var.resource_prefix}-kv-${random_string.suffix.result}"
  location                    = azurerm_resource_group.foreman[0].location
  resource_group_name         = azurerm_resource_group.foreman[0].name
  enabled_for_disk_encryption = true
  tenant_id                   = var.azure_tenant_id
  soft_delete_retention_days  = 7
  purge_protection_enabled    = false

  sku_name = "standard"

  tags = var.tags
}

# Store Foreman admin password in Key Vault
resource "azurerm_key_vault_secret" "foreman_admin_password" {
  count        = var.cloud_provider == "azure" && var.create_key_vault ? 1 : 0
  name         = "foreman-admin-password"
  value        = var.foreman_admin_password
  key_vault_id = azurerm_key_vault.foreman[0].id

  tags = var.tags
}
