# These outputs are read by the CI/CD pipeline (scripts/tf-outputs.sh) and by the README.

output "resource_group_name" {
  description = "Main resource group."
  value       = azurerm_resource_group.main.name
}

output "tenant_id" {
  description = "Entra tenant ID."
  value       = data.azurerm_client_config.current.tenant_id
}

output "acr_name" {
  description = "Container registry name."
  value       = module.acr.name
}

output "acr_login_server" {
  description = "Container registry login server."
  value       = module.acr.login_server
}

output "aks_name" {
  description = "AKS cluster name."
  value       = module.aks.name
}

output "ingress_ip" {
  description = "Static public IP of the ingress."
  value       = module.network.ingress_ip
}

output "ingress_host" {
  description = "Public DNS name of the application."
  value       = module.network.ingress_fqdn
}

output "key_vault_uri" {
  description = "Key Vault URI."
  value       = module.keyvault.uri
}

output "workload_identity_client_id" {
  description = "Client ID of the identity used by the application pods."
  value       = module.workload_identity.client_id
}

output "service_bus_fqdn" {
  description = "Service Bus namespace host name."
  value       = module.servicebus.fqdn
}

output "blob_endpoint" {
  description = "Blob endpoint holding event images."
  value       = module.storage.blob_endpoint
}

output "entra_client_id" {
  description = "Client ID of the Entra app registration (empty if create_entra_app = false)."
  value       = var.create_entra_app ? module.entra[0].client_id : ""
}

output "entra_api_scope" {
  description = "API scope requested by the frontend."
  value       = var.create_entra_app ? module.entra[0].api_scope : ""
}

output "function_app_name" {
  description = "Function App that runs the booking worker."
  value       = module.function.name
}
