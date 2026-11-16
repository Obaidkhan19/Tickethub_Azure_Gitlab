variable "name" {
  description = "AKS cluster name."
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

variable "dns_prefix" {
  description = "DNS prefix of the cluster API server."
  type        = string
}

variable "vnet_subnet_id" {
  description = "Subnet for the nodes."
  type        = string
}

variable "ingress_public_ip_id" {
  description = "Public IP the ingress load balancer will use (cluster identity gets Network Contributor on it)."
  type        = string
}

variable "acr_id" {
  description = "Container registry the kubelet may pull from."
  type        = string
}

variable "vm_size" {
  description = "Node VM size. Standard_B2ms (2 vCPU / 8 GiB) is the smallest B-series size that runs the whole stack."
  type        = string
  default     = "Standard_B2ms"
}

variable "node_count" {
  description = "Number of nodes."
  type        = number
  default     = 1
}

variable "kubernetes_version" {
  description = "Kubernetes version. null = AKS default."
  type        = string
  default     = null
}

variable "enable_network_policy" {
  description = "Enable Azure network policy (adds memory use on the node). Needed only if the Helm NetworkPolicy is turned on."
  type        = bool
  default     = false
}


variable "tenant_id" {
  description = "Microsoft Entra tenant ID."
  type        = string
}

variable "admin_object_ids" {
  description = "Microsoft Entra object IDs with AKS cluster administrator access."
  type        = set(string)
}
