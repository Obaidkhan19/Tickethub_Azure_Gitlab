output "vnet_id" {
  description = "ID of the virtual network."
  value       = azurerm_virtual_network.this.id
}

output "aks_subnet_id" {
  description = "ID of the AKS subnet."
  value       = azurerm_subnet.aks.id
}

output "data_subnet_id" {
  description = "ID of the data subnet."
  value       = azurerm_subnet.data.id
}

output "ingress_public_ip_id" {
  description = "ID of the static public IP used by the ingress controller."
  value       = azurerm_public_ip.ingress.id
}

output "ingress_ip" {
  description = "Static public IP address of the ingress."
  value       = azurerm_public_ip.ingress.ip_address
}

output "ingress_fqdn" {
  description = "DNS name of the ingress public IP."
  value       = azurerm_public_ip.ingress.fqdn
}
