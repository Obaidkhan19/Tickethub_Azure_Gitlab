variable "name_prefix" {
  description = "Prefix for resource names (includes the unique suffix)."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group name."
  type        = string
}

variable "tags" {
  description = "Resource tags."
  type        = map(string)
}

variable "data_location" {
  description = "Data residency of the communication resources (Europe, Germany, United States, ...)."
  type        = string
  default     = "Europe"
}
