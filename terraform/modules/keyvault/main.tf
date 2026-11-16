resource "azurerm_key_vault" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  tenant_id           = var.tenant_id
  sku_name            = "standard"

  enable_rbac_authorization  = true # access via Azure RBAC roles, no access policies
  soft_delete_retention_days = 7
  # COST/DEMO: purge protection off so "terraform destroy" followed by "apply" works. Turn on for real production.
  purge_protection_enabled = false

  tags = var.tags
}

resource "azurerm_role_assignment" "terraform_secrets_officer" {
  scope                = azurerm_key_vault.this.id
  role_definition_name = "Key Vault Secrets Officer"
  principal_id         = var.admin_object_id
}
