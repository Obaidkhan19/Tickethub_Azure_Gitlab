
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

# Azure SQL Database using the Microsoft-documented AzAPI free-tier configuration.
resource "azapi_resource" "this" {
  type      = "Microsoft.Sql/servers/databases@2023-08-01"
  name      = var.database_name
  parent_id = azurerm_mssql_server.this.id
  location  = var.location
  tags      = var.tags

  body = {
    sku = {
      name     = "GP_S_Gen5"
      tier     = "GeneralPurpose"
      family   = "Gen5"
      capacity = 2
    }

    properties = merge(
      {
        createMode                       = "Default"
        maxSizeBytes                     = 34359738368
        requestedBackupStorageRedundancy = "Local"
      },
      var.use_free_offer ? {
        useFreeLimit                = true
        freeLimitExhaustionBehavior = "AutoPause"
      } : {}
    )
  }

  schema_validation_enabled = true
}

# Firewall rule for AKS.
resource "azurerm_mssql_virtual_network_rule" "aks" {
  name      = "allow-aks-subnet"
  server_id = azurerm_mssql_server.this.id
  subnet_id = var.aks_subnet_id
}

# Allow Azure services to connect to the SQL server.
resource "azurerm_mssql_firewall_rule" "azure_services" {
  name             = "AllowAzureServices"
  server_id        = azurerm_mssql_server.this.id
  start_ip_address = "0.0.0.0"
  end_ip_address   = "0.0.0.0"
}
