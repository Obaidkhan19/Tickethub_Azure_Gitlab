output "connection_string" {
  description = "Communication Services connection string (stored in Key Vault)."
  sensitive   = true
  value       = azurerm_communication_service.this.primary_connection_string
}

output "sender_address" {
  description = "From address on the Azure-managed domain."
  value       = "DoNotReply@${azurerm_email_communication_service_domain.managed.mail_from_sender_domain}"
}
