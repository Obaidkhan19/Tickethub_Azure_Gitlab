
# User-assigned identity for the control plane.
resource "azurerm_user_assigned_identity" "cluster" {
  name                = "id-aks-${var.name}"
  resource_group_name = var.resource_group_name
  location            = var.location
  tags                = var.tags
}

resource "azurerm_role_assignment" "cluster_subnet" {
  scope                = var.vnet_subnet_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.cluster.principal_id
}

resource "azurerm_role_assignment" "cluster_public_ip" {
  scope                = var.ingress_public_ip_id
  role_definition_name = "Network Contributor"
  principal_id         = azurerm_user_assigned_identity.cluster.principal_id
}

resource "azurerm_kubernetes_cluster" "this" {
  name                = var.name
  resource_group_name = var.resource_group_name
  location            = var.location
  dns_prefix          = var.dns_prefix
  kubernetes_version  = var.kubernetes_version

  sku_tier            = "Free"
  node_resource_group = "rg-${var.name}-nodes"

  # Workload identity: pods can obtain Entra tokens without stored secrets.
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Use Microsoft Entra ID and Azure RBAC instead of local accounts.
  role_based_access_control_enabled = true
  local_account_disabled            = true

  azure_active_directory_role_based_access_control {
    tenant_id          = var.tenant_id
    azure_rbac_enabled = true
  }

  # Automatically install Kubernetes secrets-store CSI driver
  # and enable secret rotation from Azure Key Vault.
  key_vault_secrets_provider {
    secret_rotation_enabled  = true
    secret_rotation_interval = "2m"
  }

  # Enable Azure Policy for Kubernetes.
  azure_policy_enabled = true

  # Automatically install Kubernetes patch updates.
  automatic_upgrade_channel = "patch"

  default_node_pool {
    name                        = "system"
    vm_size                     = var.vm_size
    node_count                  = var.node_count
    max_pods                    = 50
    os_disk_size_gb             = 64
    vnet_subnet_id              = var.vnet_subnet_id
    temporary_name_for_rotation = "tmpsystem"
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.cluster.id]
  }

  network_profile {
    network_plugin      = "azure"
    network_plugin_mode = "overlay"
    network_policy      = var.enable_network_policy ? "azure" : null
    pod_cidr            = "192.168.0.0/16"
    service_cidr        = "172.16.0.0/16"
    dns_service_ip      = "172.16.0.10"
    load_balancer_sku   = "standard"

    load_balancer_profile {
      outbound_ip_address_ids = [var.ingress_public_ip_id]
    }
  }

  # Monitoring uses Prometheus, Grafana and Loki instead of Container Insights.

  tags = var.tags

  depends_on = [
    azurerm_role_assignment.cluster_subnet,
    azurerm_role_assignment.cluster_public_ip,
  ]
}

# Allow the configured Entra identities to administer the AKS cluster.
resource "azurerm_role_assignment" "aks_cluster_admin" {
  for_each = var.admin_object_ids

  scope                = azurerm_kubernetes_cluster.this.id
  role_definition_name = "Azure Kubernetes Service RBAC Cluster Admin"
  principal_id         = each.value
}

# AKS nodes pull images from ACR using their kubelet managed identity.
resource "azurerm_role_assignment" "kubelet_acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}
