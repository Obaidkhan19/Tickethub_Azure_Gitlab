variable "name" {
  description = "Service Bus namespace name (globally unique)."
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

variable "queue_name" {
  description = "Queue that carries booking messages."
  type        = string
  default     = "bookings"
}
