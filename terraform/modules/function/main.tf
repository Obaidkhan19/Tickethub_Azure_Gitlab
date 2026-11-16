# Storage account required by Functions (runtime state + deployment package container).
resource "azurerm_storage_account" "fn" {
  name                            = var.storage_name
  resource_group_name             = var.resource_group_name
  location                        = var.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS" # COST: cheapest
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false

  blob_properties {
    delete_retention_policy {
      days = 7
    }

    container_delete_retention_policy {
      days = 7
    }
  }

  sas_policy {
    expiration_period = "7.00:00:00"
    expiration_action = "Log"
  }

  tags = var.tags
}

resource "azurerm_storage_container" "deploy" {
  name                  = "app-package"
  storage_account_id    = azurerm_storage_account.fn.id
  container_access_type = "private"
}

# COST: Flex Consumption (FC1) is pay-per-execution and scales to zero. It replaces the classic Consumption plan.
resource "azurerm_service_plan" "fn" {
  name                = "asp-${var.name_prefix}-fn"
  resource_group_name = var.resource_group_name
  location            = var.location
  os_type             = "Linux"
  sku_name            = "FC1"
  tags                = var.tags
}

resource "azurerm_function_app_flex_consumption" "this" {
  name                = "func-${var.name_prefix}"
  resource_group_name = var.resource_group_name
  location            = var.location
  service_plan_id     = azurerm_service_plan.fn.id

  storage_container_type      = "blobContainer"
  storage_container_endpoint  = "${azurerm_storage_account.fn.primary_blob_endpoint}${azurerm_storage_container.deploy.name}"
  storage_authentication_type = "StorageAccountConnectionString"
  storage_access_key          = azurerm_storage_account.fn.primary_access_key

  runtime_name           = "dotnet-isolated"
  runtime_version        = "8.0"
  instance_memory_in_mb  = 512 # COST: smallest instance size
  maximum_instance_count = 2

  https_only = true

  identity {
    type = "SystemAssigned"
  }

  site_config {}

  app_settings = {
    APPLICATIONINSIGHTS_CONNECTION_STRING = var.app_insights_connection_string
    # Identity-based Service Bus trigger: no connection string, the function's managed identity is used.
    "ServiceBusConnection__fullyQualifiedNamespace" = var.servicebus_fqdn
    # Secrets are Key Vault references resolved by the platform with the function's managed identity.
    SqlConnection       = "@Microsoft.KeyVault(SecretUri=${var.sql_secret_uri})"
    AcsConnectionString = "@Microsoft.KeyVault(SecretUri=${var.acs_secret_uri})"
    EmailSender         = var.email_sender
  }

  tags = var.tags
}

resource "azurerm_role_assignment" "kv_secrets_user" {
  scope                = var.key_vault_id
  role_definition_name = "Key Vault Secrets User"
  principal_id         = azurerm_function_app_flex_consumption.this.identity[0].principal_id
}

resource "azurerm_role_assignment" "sb_receiver" {
  scope                = var.servicebus_id
  role_definition_name = "Azure Service Bus Data Receiver"
  principal_id         = azurerm_function_app_flex_consumption.this.identity[0].principal_id
}
