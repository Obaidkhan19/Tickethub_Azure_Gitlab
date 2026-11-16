# resource_group_name and storage_account_name are supplied by the pipeline (-backend-config) or by hand.
container_name   = "tfstate"
key              = "dev.tfstate"
use_azuread_auth = true
