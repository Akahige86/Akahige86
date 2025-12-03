output "id" {
  description = "The ID of the load balancer"
  value       = azurerm_lb.this.id
}

output "name" {
  description = "The name of the load balancer"
  value       = azurerm_lb.this.name
}

output "backend_address_pool_id" {
  description = "The ID of the backend address pool"
  value       = azurerm_lb_backend_address_pool.this.id
}

output "public_ip_address" {
  description = "The public IP address of the load balancer"
  value       = var.type == "public" ? azurerm_public_ip.this[0].ip_address : null
}

output "private_ip_address" {
  description = "The private IP address of the load balancer"
  value       = var.type == "private" ? azurerm_lb.this.private_ip_address : null
}
