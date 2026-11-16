output "server_id" {
  description = "SQL server resource ID."
  value       = azurerm_mssql_server.this.id
}

output "database_id" {
  description = "Database resource ID."
  value       = azurerm_mssql_database.this.id
}

output "fqdn" {
  description = "Fully qualified server name."
  value       = azurerm_mssql_server.this.fully_qualified_domain_name
}

output "connection_string" {
  description = "ADO.NET connection string with SQL authentication."
  sensitive   = true
  value       = "Server=tcp:${azurerm_mssql_server.this.fully_qualified_domain_name},1433;Initial Catalog=${azurerm_mssql_database.this.name};User ID=${var.admin_login};Password=${var.admin_password};Encrypt=True;TrustServerCertificate=False;Connection Timeout=90;"
}
