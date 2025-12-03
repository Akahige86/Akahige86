terraform {
  required_version = ">= 1.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.0"
    }
  }
}

provider "azurerm" {
  features {
    resource_group {
      prevent_deletion_if_contains_resources = false
    }
  }
}

# Resource Groups
module "resource_groups" {
  source   = "./modules/resource-group"
  for_each = local.resource_groups

  name     = each.value.name
  location = each.value.location
  tags     = each.value.tags
}

# Virtual Networks
module "vnets" {
  source   = "./modules/vnet"
  for_each = local.vnets

  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  address_space       = each.value.address_space
  subnets             = each.value.subnets
  tags                = each.value.tags

  depends_on = [module.resource_groups]
}

# Virtual Machines
module "vms" {
  source   = "./modules/vm"
  for_each = local.vms

  name                         = each.value.name
  location                     = each.value.location
  resource_group_name          = each.value.resource_group_name
  subnet_id                    = module.vnets["main"].subnet_ids[each.value.subnet_key]
  vm_size                      = each.value.vm_size
  os_type                      = each.value.os_type
  admin_username               = each.value.admin_username
  ssh_public_key               = lookup(each.value, "ssh_public_key", null)
  admin_password               = lookup(each.value, "admin_password", null)
  image_publisher              = each.value.image_publisher
  image_offer                  = each.value.image_offer
  image_sku                    = each.value.image_sku
  image_version                = each.value.image_version
  tags                         = each.value.tags

  depends_on = [module.vnets]
}

# Load Balancers
module "load_balancers" {
  source   = "./modules/load-balancer"
  for_each = local.load_balancers

  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  type                = each.value.type
  subnet_id           = each.value.subnet_key != null ? module.vnets["main"].subnet_ids[each.value.subnet_key] : null
  health_probes       = each.value.health_probes
  lb_rules            = each.value.lb_rules
  tags                = each.value.tags

  depends_on = [module.vnets]
}

# Web Apps
module "webapps" {
  source   = "./modules/webapp"
  for_each = local.webapps

  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  os_type             = each.value.os_type
  sku_name            = each.value.sku_name
  always_on           = each.value.always_on
  application_stack   = lookup(each.value, "application_stack", null)
  app_settings        = lookup(each.value, "app_settings", {})
  tags                = each.value.tags

  depends_on = [module.resource_groups]
}

# Azure Container Instances
module "acis" {
  source   = "./modules/aci"
  for_each = local.acis

  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  os_type             = each.value.os_type
  dns_name_label      = lookup(each.value, "dns_name_label", null)
  ip_address_type     = each.value.ip_address_type
  containers          = each.value.containers
  tags                = each.value.tags

  depends_on = [module.resource_groups]
}

# Azure Container Registries
module "acrs" {
  source   = "./modules/acr"
  for_each = local.acrs

  name                = each.value.name
  location            = each.value.location
  resource_group_name = each.value.resource_group_name
  sku                 = each.value.sku
  admin_enabled       = each.value.admin_enabled
  tags                = each.value.tags

  depends_on = [module.resource_groups]
}

# Azure SQL Servers and Databases
module "sql_servers" {
  source   = "./modules/sql"
  for_each = local.sql_servers

  server_name                  = each.value.server_name
  location                     = each.value.location
  resource_group_name          = each.value.resource_group_name
  server_version               = each.value.server_version
  administrator_login          = each.value.administrator_login
  administrator_login_password = each.value.administrator_login_password
  minimum_tls_version          = each.value.minimum_tls_version
  databases                    = lookup(each.value, "databases", {})
  firewall_rules               = lookup(each.value, "firewall_rules", {})
  virtual_network_rules        = lookup(each.value, "virtual_network_rules", {})
  tags                         = each.value.tags

  depends_on = [module.resource_groups]
}
