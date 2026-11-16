output "client_id" {
  description = "Application (client) ID."
  value       = azuread_application.this.client_id
}

output "tenant_id" {
  description = "Tenant ID."
  value       = data.azuread_client_config.current.tenant_id
}

output "client_secret" {
  description = "Client secret for the frontend (stored in Key Vault)."
  value       = azuread_application_password.this.value
  sensitive   = true
}

output "api_scope" {
  description = "Scope the frontend requests for the API."
  value       = "api://${azuread_application.this.client_id}/access_as_user"
}
