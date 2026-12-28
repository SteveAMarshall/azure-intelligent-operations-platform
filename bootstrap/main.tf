# Isolated local state keeps the network from owning its own backend.
variable "resource_group_name" {
  type = string
  validation {
    condition     = endswith(var.resource_group_name, "-playground-sandbox")
    error_message = "Use the assigned playground sandbox resource group."
  }
}

locals {
  profile_dir = "${path.module}/../terraform"
  selection   = "${local.profile_dir}/deployment.json"
}

module "settings" {
  source = "../terraform/settings"
  config = jsondecode(file(fileexists(local.selection) ? local.selection : "${local.profile_dir}/profiles/legacy.json"))
}

data "azurerm_resource_group" "sandbox" {
  name = var.resource_group_name
}

resource "azurerm_storage_account" "state" {
  name                            = "staiopstf${substr(sha256(lower(data.azurerm_resource_group.sandbox.id)), 0, 14)}"
  resource_group_name             = data.azurerm_resource_group.sandbox.name
  location                        = module.settings.location
  account_tier                    = "Standard"
  account_replication_type        = "LRS"
  account_kind                    = "StorageV2"
  https_traffic_only_enabled      = true
  min_tls_version                 = "TLS1_2"
  allow_nested_items_to_be_public = false
  shared_access_key_enabled       = false
  tags                            = merge(data.azurerm_resource_group.sandbox.tags, module.settings.tags)

  blob_properties {
    versioning_enabled = true
    delete_retention_policy {
      days = 7
    }
    container_delete_retention_policy {
      days = 7
    }
  }

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "state" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"
  lifecycle {
    prevent_destroy = true
  }
}

output "storage_account_name" {
  value = azurerm_storage_account.state.name
}
