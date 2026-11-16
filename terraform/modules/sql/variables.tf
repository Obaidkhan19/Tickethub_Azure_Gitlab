variable "server_name" {
  description = "SQL logical server name (globally unique)."
  type        = string
}

variable "database_name" {
  description = "Database name."
  type        = string
  default     = "tickethub"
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

variable "admin_login" {
  description = "SQL administrator login."
  type        = string
  default     = "tickethubadmin"
}

variable "admin_password" {
  description = "SQL administrator password (generated in the root module, stored in Key Vault)."
  type        = string
  sensitive   = true
}

variable "sku_name" {
  description = "Serverless General Purpose SKU used by the free offer."
  type        = string
  default     = "GP_S_Gen5_2"
}

variable "use_free_offer" {
  description = "Use the Azure SQL Database free offer (100,000 vCore seconds + 32 GB per month, one per subscription is typical)."
  type        = bool
  default     = true
}

variable "aks_subnet_id" {
  description = "AKS subnet that may reach the server through a VNet rule."
  type        = string
}
