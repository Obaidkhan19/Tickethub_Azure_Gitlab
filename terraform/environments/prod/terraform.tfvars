environment    = "prod"
location       = "germanywestcentral"
aks_vm_size    = "Standard_D2s_v7"
aks_node_count = 1

budget_amount                 = 20
manage_subscription_resources = false # already managed by the dev environment
use_sql_free_offer            = false # only one free SQL database per subscription is typical (prod bills normally)
create_entra_app              = true
