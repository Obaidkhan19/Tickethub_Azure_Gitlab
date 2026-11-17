data "azurerm_client_config" "current" {}
data "azurerm_subscription" "current" {}

resource "random_string" "suffix" {
  length  = 5
  upper   = false
  special = false
}

resource "random_password" "sql_admin" {
  length      = 28
  special     = false
  min_lower   = 4
  min_upper   = 4
  min_numeric = 4
}

locals {
  # Preserve the existing dev resource group in West Europe.
  # New resources use var.location.
  resource_group_location = var.environment == "dev" ? "westeurope" : var.location

  prefix = "${var.project}-${var.environment}"
  # Globally unique, letters and digits only (ACR, storage, Key Vault have strict naming rules).
  compact = "${var.project}${var.environment}${random_string.suffix.result}"

  tags = {
    project = var.project
    env     = var.environment
    owner   = var.owner
  }
}

resource "azurerm_resource_group" "main" {
  name     = "rg-${local.prefix}"
  location = local.resource_group_location
  tags     = local.tags
}

module "network" {
  source = "./modules/network"

  name_prefix         = local.prefix
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
  ingress_dns_label   = "${local.prefix}-${random_string.suffix.result}"
}

module "acr" {
  source = "./modules/acr"

  name                = "acr${local.compact}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
}

module "aks" {
  source = "./modules/aks"

  name                 = "aks-${local.prefix}"
  dns_prefix           = local.prefix
  resource_group_name  = azurerm_resource_group.main.name
  location             = var.location
  tags                 = local.tags
  vnet_subnet_id       = module.network.aks_subnet_id
  ingress_public_ip_id = module.network.ingress_public_ip_id
  acr_id               = module.acr.id
  vm_size              = var.aks_vm_size
  node_count           = var.aks_node_count
  kubernetes_version   = var.kubernetes_version
  tenant_id            = data.azurerm_client_config.current.tenant_id
  admin_object_ids     = var.aks_admin_object_ids
}

module "sql" {
  source = "./modules/sql"

  server_name         = "sql-${local.compact}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
  admin_password      = random_password.sql_admin.result
  use_free_offer      = var.use_sql_free_offer
  aks_subnet_id       = module.network.aks_subnet_id
}

module "servicebus" {
  source = "./modules/servicebus"

  name                = "sb-${local.compact}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
}

module "storage" {
  source = "./modules/storage"

  name                = "st${local.compact}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
}

module "communication" {
  source = "./modules/communication"

  name_prefix         = "${local.prefix}-${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.main.name
  tags                = local.tags
}

module "monitoring" {
  source = "./modules/monitoring"

  name_prefix           = local.prefix
  resource_group_name   = azurerm_resource_group.main.name
  location              = var.location
  tags                  = local.tags
  alert_email           = var.alert_email
  aks_id                = module.aks.id
  sql_database_id       = module.sql.database_id
  subscription_id       = data.azurerm_subscription.current.subscription_id
  create_budget         = var.manage_subscription_resources
  budget_amount         = var.budget_amount
  enable_sql_free_alert = var.use_sql_free_offer
}

module "keyvault" {
  source = "./modules/keyvault"

  name                = "kv-${local.compact}"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
  tenant_id           = data.azurerm_client_config.current.tenant_id
  admin_object_id     = "686aa8b4-4cc7-4c84-9a9d-e9d5ee659af2"
  user_object_id      = "2c27bb18-05d3-4581-a143-e822f0faa7ac"
  ci_object_id        = data.azurerm_client_config.current.object_id
}

module "entra" {
  count  = var.create_entra_app ? 1 : 0
  source = "./modules/entra"

  display_name   = "TicketHub ${var.environment}"
  app_host       = module.network.ingress_fqdn
  user_object_id = "2c27bb18-05d3-4581-a143-e822f0faa7ac"
}

# ---- Secrets (the only ones in the project) -------------------------------------------------------------------
# Names use "--" so ASP.NET Core maps them to "ConnectionStrings:Default" and "AzureAd:ClientSecret".
resource "azurerm_key_vault_secret" "sql_connection" {
  name            = "ConnectionStrings--Default"
  value           = module.sql.connection_string
  key_vault_id    = module.keyvault.id
  content_type    = "ADO.NET SQL connection string"
  expiration_date = "2027-11-16T00:00:00Z"
  depends_on      = [module.keyvault]
}

resource "azurerm_key_vault_secret" "acs_connection" {
  name            = "acs-connection-string"
  value           = module.communication.connection_string
  key_vault_id    = module.keyvault.id
  content_type    = "Azure Communication Services connection string"
  expiration_date = "2027-11-16T00:00:00Z"
  depends_on      = [module.keyvault]
}

resource "azurerm_key_vault_secret" "app_insights" {
  name            = "ApplicationInsights--ConnectionString"
  value           = module.monitoring.app_insights_connection_string
  key_vault_id    = module.keyvault.id
  content_type    = "Application Insights connection string"
  expiration_date = "2027-11-16T00:00:00Z"
  depends_on      = [module.keyvault]
}

resource "azurerm_key_vault_secret" "web_client_secret" {
  count = var.create_entra_app ? 1 : 0

  name            = "AzureAd--ClientSecret"
  value           = module.entra[0].client_secret
  key_vault_id    = module.keyvault.id
  content_type    = "Entra ID application client secret"
  expiration_date = "2027-11-16T00:00:00Z"
  depends_on      = [module.keyvault]
}

module "workload_identity" {
  source = "./modules/workload_identity"

  name                = "id-${local.prefix}-workload"
  resource_group_name = azurerm_resource_group.main.name
  location            = var.location
  tags                = local.tags
  oidc_issuer_url     = module.aks.oidc_issuer_url
  key_vault_id        = module.keyvault.id
  storage_account_id  = module.storage.id
  servicebus_id       = module.servicebus.id
}

module "function" {
  source = "./modules/function"

  name_prefix                    = local.prefix
  storage_name                   = "stfn${local.compact}"
  resource_group_name            = azurerm_resource_group.main.name
  location                       = var.location
  tags                           = local.tags
  app_insights_connection_string = module.monitoring.app_insights_connection_string
  servicebus_id                  = module.servicebus.id
  servicebus_fqdn                = module.servicebus.fqdn
  key_vault_id                   = module.keyvault.id
  sql_secret_uri                 = azurerm_key_vault_secret.sql_connection.versionless_id
  acs_secret_uri                 = azurerm_key_vault_secret.acs_connection.versionless_id
  email_sender                   = module.communication.sender_address
}

module "policy" {
  source = "./modules/policy"

  resource_group_id    = azurerm_resource_group.main.id
  allowed_locations    = [var.location]
  enable_defender_free = var.manage_subscription_resources
  excluded_resource_ids = [
    "${azurerm_resource_group.main.id}/providers/Microsoft.Communication/emailServices/acse-${local.prefix}-${random_string.suffix.result}/domains/AzureManagedDomain"
  ]
}
