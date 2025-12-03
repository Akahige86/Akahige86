output "server_id" {
  description = "The ID of the SQL server"
  value       = azurerm_mssql_server.this.id
}

output "server_name" {
  description = "The name of the SQL server"
  value       = azurerm_mssql_server.this.name
}

output "server_fqdn" {
  description = "The FQDN of the SQL server"
  value       = azurerm_mssql_server.this.fully_qualified_domain_name
}

output "database_ids" {
  description = "Map of database names to IDs"
  value       = { for k, v in azurerm_mssql_database.this : k => v.id }
}

output "database_names" {
  description = "Map of database keys to names"
  value       = { for k, v in azurerm_mssql_database.this : k => v.name }
}
