variable "name" {
  description = "Key Vault name (3-24 chars, globally unique)."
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

variable "tenant_id" {
  description = "Entra tenant ID."
  type        = string
}

variable "admin_object_id" {
  description = "Object ID of the principal running Terraform (gets Key Vault Secrets Officer to write secrets)."
  type        = string
}

variable "user_object_id" {
  description = "Object ID of the user running Terraform."
  type        = string
}


variable "ci_object_id" {
  description = "Object ID of the GitLab CI service principal."
  type        = string
}
