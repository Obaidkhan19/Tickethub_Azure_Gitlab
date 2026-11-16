output "connection_string" {
  description = "Communication Services connection string (stored in Key Vault)."
  sensitive   = true
  value       = azurerm_communication_service.this.primary_connection_string
}

output "sender_address" {
  description = "From address on the Azure-managed domain."
  value       = null
}
