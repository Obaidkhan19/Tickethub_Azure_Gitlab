resource "azurerm_mssql_server" "this" {
  name                         = var.server_name
  resource_group_name          = var.resource_group_name
  location                     = var.location
  version                      = "12.0"
  administrator_login          = var.admin_login
  administrator_login_password = var.admin_password
  minimum_tls_version          = "1.2"
  tags                         = var.tags
}

# COST: serverless General Purpose, auto-pause after 15 minutes. With use_free_offer the database falls under the
# free monthly allowance and pauses itself when the allowance is used up (no surprise charges).
resource "azurerm_mssql_database" "this" {
  name                        = var.database_name
  server_id                   = azurerm_mssql_server.this.id
  sku_name                    = var.sku_name
  min_capacity                = 0.5
  auto_pause_delay_in_minutes = 15
  max_size_gb                 = 32
  zone_redundant              = false
  storage_account_type        = "Local"
  tags                        = var.tags

  # Free offer arguments (azurerm >= 4.30). If your provider version rejects them, set use_free_offer = false.
  use_free_limit                 = var.use_free_offer
  free_limit_exhaustion_behavior = var.use_free_offer ? "AutoPause" : null
}

# Firewall rule for AKS: only traffic that comes from the AKS subnet (service endpoint Microsoft.Sql).
resource "azurerm_mssql_virtual_network_rule" "aks" {
  name      = "allow-aks-subnet"
  server_id = azurerm_mssql_server.this.id
  subnet_id = var.aks_subnet_id
}

# Firewall rule for Azure services: the Function App (consumption/flex has no fixed IP) connects this way.
resource "azurerm_mssql_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}
