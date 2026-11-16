variable "name_prefix" {
  description = "Prefix used for resource names, e.g. tickethub-dev."
  type        = string
}

variable "resource_group_name" {
  description = "Resource group that holds the network resources."
  type        = string
}

variable "location" {
  description = "Azure region."
  type        = string
}

variable "tags" {
  description = "Tags applied to every resource."
  type        = map(string)
}

variable "vnet_cidr" {
  description = "Address space of the virtual network."
  type        = string
  default     = "10.10.0.0/16"
}

variable "aks_subnet_cidr" {
  description = "CIDR of the AKS node subnet."
  type        = string
  default     = "10.10.0.0/22"
}

variable "data_subnet_cidr" {
  description = "CIDR of the data subnet (reserved for future private data services)."
  type        = string
  default     = "10.10.4.0/24"
}

variable "ingress_dns_label" {
  description = "Globally unique DNS label for the ingress public IP (<label>.<region>.cloudapp.azure.com)."
  type        = string
}
