# Resource Group Outputs
output "resource_group_ids" {
  description = "Map of resource group names to IDs"
  value       = { for k, v in module.resource_groups : k => v.id }
}

# VNet Outputs
output "vnet_ids" {
  description = "Map of VNet names to IDs"
  value       = { for k, v in module.vnets : k => v.id }
}

output "subnet_ids" {
  description = "Map of VNet names to subnet IDs"
  value       = { for k, v in module.vnets : k => v.subnet_ids }
}

# VM Outputs
output "vm_ids" {
  description = "Map of VM names to IDs"
  value       = { for k, v in module.vms : k => v.id }
}

output "vm_private_ips" {
  description = "Map of VM names to private IP addresses"
  value       = { for k, v in module.vms : k => v.private_ip_address }
}

# Load Balancer Outputs
output "load_balancer_ids" {
  description = "Map of load balancer names to IDs"
  value       = { for k, v in module.load_balancers : k => v.id }
}

output "load_balancer_public_ips" {
  description = "Map of load balancer names to public IPs"
  value       = { for k, v in module.load_balancers : k => v.public_ip_address }
}

# Web App Outputs
output "webapp_ids" {
  description = "Map of web app names to IDs"
  value       = { for k, v in module.webapps : k => v.id }
}

output "webapp_urls" {
  description = "Map of web app names to default hostnames"
  value       = { for k, v in module.webapps : k => v.default_hostname }
}

# ACI Outputs
output "aci_ids" {
  description = "Map of ACI names to IDs"
  value       = { for k, v in module.acis : k => v.id }
}

output "aci_ips" {
  description = "Map of ACI names to IP addresses"
  value       = { for k, v in module.acis : k => v.ip_address }
}

output "aci_fqdns" {
  description = "Map of ACI names to FQDNs"
  value       = { for k, v in module.acis : k => v.fqdn }
}

# ACR Outputs
output "acr_ids" {
  description = "Map of ACR names to IDs"
  value       = { for k, v in module.acrs : k => v.id }
}

output "acr_login_servers" {
  description = "Map of ACR names to login servers"
  value       = { for k, v in module.acrs : k => v.login_server }
}

# SQL Server Outputs
output "sql_server_ids" {
  description = "Map of SQL server names to IDs"
  value       = { for k, v in module.sql_servers : k => v.server_id }
}

output "sql_server_fqdns" {
  description = "Map of SQL server names to FQDNs"
  value       = { for k, v in module.sql_servers : k => v.server_fqdn }
}

output "sql_database_ids" {
  description = "Map of SQL server names to database IDs"
  value       = { for k, v in module.sql_servers : k => v.database_ids }
}
