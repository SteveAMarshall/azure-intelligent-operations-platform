mock_provider "azurerm" {}

variables {
  resource_group_name = "example-playground-sandbox"
}

run "network_baseline" {
  command = plan
  assert {
    condition     = toset(keys(jsondecode(file("${path.module}/settings/associations.json")))) == toset(keys(local.subnets))
    error_message = "Declare the expected NSG association for every Terraform subnet."
  }
  assert {
    condition     = azurerm_virtual_network.lab.name == module.settings.vnet && alltrue([for tier, nsg in azurerm_network_security_group.lab : nsg.name == "nsg-${tier}-${module.settings.suffix}"])
    error_message = "The network and NSGs must follow the selected profile."
  }
  assert {
    condition     = length(azurerm_subnet.lab) == 5 && azurerm_subnet.lab["aks"].address_prefixes[0] == cidrsubnet(local.network, 4, 1) && azurerm_subnet.lab["remediation-test"].address_prefixes[0] == cidrsubnet(local.network, 8, 4)
    error_message = "Expected five subnets and dedicated AKS and test ranges."
  }
  assert {
    condition     = length(azurerm_network_security_group.lab) == 5 && length(azurerm_virtual_network.lab.tags) == 10 && azurerm_virtual_network.lab.tags.ManagedBy == "Terraform" && alltrue([for nsg in azurerm_network_security_group.lab : nsg.tags == azurerm_virtual_network.lab.tags])
    error_message = "Each NSG and the VNet must have the same ten tags."
  }
  assert {
    condition     = length(azurerm_subnet_network_security_group_association.lab) == 4 && !contains(keys(azurerm_subnet_network_security_group_association.lab), "aks") && length(azurerm_network_security_rule.deny) == 4 && alltrue([for r in azurerm_network_security_rule.deny : r.access == "Deny" && r.direction == "Inbound" && r.priority == 4000])
    error_message = "Only AKS should be excluded from inbound policy."
  }
  assert {
    condition = toset([for r in azurerm_network_security_rule.allow : join(" ", [r.source_address_prefix, r.destination_address_prefix, r.protocol, r.destination_port_range, r.access, r.direction])]) == toset([
      "${cidrsubnet(local.network, 8, 1)} ${cidrsubnet(local.network, 8, 2)} Tcp 22 Allow Inbound",
      "${cidrsubnet(local.network, 4, 1)} ${cidrsubnet(local.network, 8, 2)} Tcp 443 Allow Inbound",
      "${cidrsubnet(local.network, 8, 2)} ${cidrsubnet(local.network, 8, 3)} Tcp 1433 Allow Inbound",
      "${cidrsubnet(local.network, 4, 1)} ${cidrsubnet(local.network, 8, 3)} Tcp 1433 Allow Inbound"
    ])
    error_message = "The four allowed paths must match the lab."
  }
}

run "reject_other_groups" {
  command = plan
  variables {
    resource_group_name = "production"
  }
  expect_failures = [var.resource_group_name]
}
