variable "name_prefix" {
  description = "Prefix for names."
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

variable "alert_email" {
  description = "E-mail address for alerts and the budget notification."
  type        = string
}

variable "aks_id" {
  description = "AKS cluster ID for the node CPU alert."
  type        = string
}

variable "sql_database_id" {
  description = "SQL database ID for the free-offer remaining alert."
  type        = string
}

variable "create_budget" {
  description = "Create the subscription budget (do this in one environment only)."
  type        = bool
  default     = true
}

variable "budget_amount" {
  description = "Monthly budget in the subscription currency."
  type        = number
  default     = 20
}

variable "budget_start_date" {
  description = "First day of a month, RFC3339 (budgets need a fixed start date)."
  type        = string
  default     = "2026-11-01T00:00:00Z"
}

variable "subscription_id" {
  description = "Subscription ID for the budget scope."
  type        = string
}

variable "enable_sql_free_alert" {
  description = "Alert when the SQL free allowance is nearly used (only valid when the free offer is on)."
  type        = bool
  default     = true
}
