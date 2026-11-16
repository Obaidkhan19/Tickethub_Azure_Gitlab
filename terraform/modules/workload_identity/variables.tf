variable "name" {
  description = "Name of the user-assigned managed identity."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
}

variable "oidc_issuer_url" {
  description = "AKS OIDC issuer URL."
  type        = string
}

variable "namespace" {
  description = "Kubernetes namespace of the application."
  type        = string
  default     = "tickethub"
}

variable "service_accounts" {
  description = "Kubernetes service accounts allowed to use the identity."
  type        = list(string)
  default     = ["tickethub-api", "tickethub-frontend"]
}

variable "key_vault_id" {
  description = "Key Vault the identity may read secrets from."
  type        = string
}

variable "storage_account_id" {
  description = "Storage account holding the event images."
  type        = string
}

variable "servicebus_id" {
  description = "Service Bus namespace the API sends messages to."
  type        = string
}
