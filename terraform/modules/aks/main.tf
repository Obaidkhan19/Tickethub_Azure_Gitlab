# User-assigned identity for the control plane: created first so roles exist before the cluster needs them.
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
  sku_tier            = "Free" # COST: free control plane (no uptime SLA)
  node_resource_group = "rg-${var.name}-nodes"

  # Needed for workload identity (pods get Entra tokens without secrets).
  oidc_issuer_enabled       = true
  workload_identity_enabled = true

  # Kept enabled so the CI service principal can fetch admin credentials. See docs/decisions.md.
  local_account_disabled = false

  default_node_pool {
    name                        = "system"
    vm_size                     = var.vm_size # COST: one small burstable B-series node
    node_count                  = var.node_count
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
  }

  # No oms_agent block on purpose: Container Insights is not used, monitoring is Prometheus + Grafana + Loki.

  tags = var.tags

  depends_on = [
    azurerm_role_assignment.cluster_subnet,
    azurerm_role_assignment.cluster_public_ip,
  ]
}

# Nodes pull images from ACR with the kubelet managed identity (no image pull secrets).
resource "azurerm_role_assignment" "kubelet_acr_pull" {
  scope                = var.acr_id
  role_definition_name = "AcrPull"
  principal_id         = azurerm_kubernetes_cluster.this.kubelet_identity[0].object_id
}
