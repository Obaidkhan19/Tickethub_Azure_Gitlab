variable "project" {
  description = "Project name, used in resource names and the project tag."
  type        = string
  default     = "tickethub"
}

variable "environment" {
  description = "Environment name (dev or prod)."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "environment must be dev or prod."
  }
}

variable "location" {
  description = "Azure region. Must support AKS, Flex Consumption and Azure Communication Services."
  type        = string
  default     = "westeurope"
}

variable "owner" {
  description = "Owner tag (your name or e-mail)."
  type        = string
}

variable "alert_email" {
  description = "E-mail address for alerts and the budget notification."
  type        = string
}

variable "aks_vm_size" {
  description = "AKS node VM size."
  type        = string
  default     = "Standard_B2ms"
}

variable "aks_node_count" {
  description = "AKS node count."
  type        = number
  default     = 1
}

variable "kubernetes_version" {
  description = "Kubernetes version (null = AKS default)."
  type        = string
  default     = null
}

variable "budget_amount" {
  description = "Monthly budget (subscription currency) that triggers the e-mail alerts."
  type        = number
  default     = 20
}

variable "manage_subscription_resources" {
  description = "Create the subscription-wide budget and Defender plan. true in ONE environment (dev), false in the others."
  type        = bool
  default     = true
}

variable "use_sql_free_offer" {
  description = "Use the Azure SQL free offer. Only one free database per subscription is typical, so dev = true, prod = false."
  type        = bool
  default     = true
}

variable "create_entra_app" {
  description = "Create the Entra ID app registration. Needs the Application.ReadWrite.OwnedBy Graph permission (see README)."
  type        = bool
  default     = true
}


variable "aks_admin_object_ids" {
  description = "Microsoft Entra object IDs allowed to administer the AKS cluster."
  type        = set(string)
  default = [
    "2c27bb18-05d3-4581-a143-e822f0faa7ac",
    "686aa8b4-4cc7-4c84-9a9d-e9d5ee659af2",
    "c95c3dc0-54d3-466a-ad3e-b76501aec5c4"
  ]
}
