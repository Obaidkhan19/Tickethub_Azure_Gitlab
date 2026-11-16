variable "name_prefix" {
  description = "Prefix for names, e.g. tickethub-dev."
  type        = string
}

variable "storage_name" {
  description = "Globally unique storage account name for the function (3-24 chars, lowercase/digits)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name."
  type        = string
}

variable "location" {
  description = "Azure region (must support Flex Consumption)."
  type        = string
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
}

variable "app_insights_connection_string" {
  description = "Application Insights connection string."
  type        = string
  sensitive   = true
}

variable "servicebus_id" {
  description = "Service Bus namespace ID (Data Receiver role is granted on it)."
  type        = string
}

variable "servicebus_fqdn" {
  description = "Service Bus fully qualified namespace for the identity-based trigger."
  type        = string
}

variable "key_vault_id" {
  description = "Key Vault ID (Secrets User role is granted on it)."
  type        = string
}

variable "sql_secret_uri" {
  description = "Versionless Key Vault secret URI of the SQL connection string."
  type        = string
}

variable "acs_secret_uri" {
  description = "Versionless Key Vault secret URI of the Communication Services connection string."
  type        = string
}

variable "email_sender" {
  description = "Sender address on the Azure-managed e-mail domain."
  type        = string
}
