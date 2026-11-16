variable "display_name" {
  description = "Display name of the app registration."
  type        = string
}

variable "app_host" {
  description = "Public host name of the application (used for redirect URIs)."
  type        = string
}

variable "secret_validity_hours" {
  description = "Lifetime of the client secret in hours."
  type        = number
  default     = 4320 # 180 days
}
