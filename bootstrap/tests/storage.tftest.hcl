mock_provider "azurerm" {
  mock_data "azurerm_resource_group" {
    defaults = {
      id   = "/subscriptions/example/resourceGroups/example-playground-sandbox"
      tags = { Extra = "keep", ManagedBy = "AzureCLI" }
    }
  }
}
variables {
  resource_group_name = "example-playground-sandbox"
}
run "storage" {
  command = plan
  assert {
    condition = (
      can(regex("^staiopstf[0-9a-f]{14}$", azurerm_storage_account.state.name)) &&
      azurerm_storage_account.state.tags["Extra"] == "keep" &&
      azurerm_storage_account.state.tags["ManagedBy"] == "Terraform" &&
      azurerm_storage_account.state.https_traffic_only_enabled &&
      azurerm_storage_account.state.min_tls_version == "TLS1_2" &&
      !azurerm_storage_account.state.shared_access_key_enabled &&
      !azurerm_storage_account.state.allow_nested_items_to_be_public &&
      azurerm_storage_account.state.blob_properties[0].versioning_enabled &&
      azurerm_storage_account.state.blob_properties[0].delete_retention_policy[0].days == 7 &&
      azurerm_storage_account.state.blob_properties[0].container_delete_retention_policy[0].days == 7 &&
      azurerm_storage_container.state.name == "tfstate" &&
      azurerm_storage_container.state.container_access_type == "private"
    )
    error_message = "Unexpected storage identity, tags, access or recovery settings."
  }
}
run "reject_other_groups" {
  command = plan
  variables {
    resource_group_name = "production"
  }
  expect_failures = [var.resource_group_name]
}
