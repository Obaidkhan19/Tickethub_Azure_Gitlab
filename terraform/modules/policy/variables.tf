variable "resource_group_id" {
  description = "Resource group the policies are assigned to."
  type        = string
}

variable "allowed_locations" {
  description = "Regions resources may be created in."
  type        = list(string)
}

variable "required_tags" {
  description = "Tag names every resource must carry."
  type        = list(string)
  default     = ["project", "env", "owner"]
}

variable "enable_defender_free" {
  description = "Enable the free Defender for Cloud (foundational CSPM) plan on the subscription. Set true in one environment only."
  type        = bool
  default     = true
}

variable "excluded_resource_ids" {
  description = "Resource IDs excluded from required-tag policies."
  type        = list(string)
  default     = []
}
