resource "azurerm_container_registry" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  sku                 = "Basic" # COST: cheapest SKU (~4.5 EUR/month). No geo-replication, no private link.
  admin_enabled       = false   # pull access is granted to AKS through its managed identity
  tags                = var.tags
}
