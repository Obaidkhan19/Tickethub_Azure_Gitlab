variable "name" {
  description = "Storage account name (3-24 chars, lowercase letters and digits, globally unique)."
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

variable "container_name" {
  description = "Blob container for event images."
  type        = string
  default     = "event-images"
}
