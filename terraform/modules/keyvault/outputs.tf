output "id" {
  description = "Key Vault resource ID."
  value       = azurerm_key_vault.this.id
}

output "uri" {
  description = "Key Vault URI."
  value       = azurerm_key_vault.this.vault_uri
}

output "terraform_role_assignment_id" {
  description = "Role assignment that lets Terraform write secrets (use in depends_on)."
  value       = azurerm_role_assignment.terraform_secrets_officer.id
}
