output "connection_string" {
  description = "Communication Services connection string (stored in Key Vault)."
  sensitive   = true
  value       = azurerm_communication_service.this.primary_connection_string
}

output "sender_address" {
  description = "From address on the Azure-managed domain."
  value       = "DoNotReply@f291dd98-8db4-4169-9128-1ba81d30f577.azurecomm.net"
}
