variable "resource_group_name" {
  type        = string
  description = "Existing Pluralsight resource group. Terraform never manages the group itself."
  validation {
    condition     = endswith(var.resource_group_name, "-playground-sandbox")
    error_message = "Use the assigned playground sandbox resource group."
  }
}

locals {
  profile_dir = path.module
  selection   = "${local.profile_dir}/deployment.json"
}

module "settings" {
  source = "./settings"
  config = jsondecode(file(fileexists(local.selection) ? local.selection : "${local.profile_dir}/profiles/legacy.json"))
}

data "azurerm_resource_group" "sandbox" {
  name = var.resource_group_name
}

locals {
  tags = module.settings.tags
  # Separate from the CLI exercise in 10.10.0.0/16.
  network   = module.settings.address_space
  subnets   = module.settings.subnets
  protected = toset([for tier, attach in jsondecode(file("${path.module}/settings/associations.json")) : tier if attach])
  allowed = {
    Allow-Mgmt-SSH  = { src = "management", dst = "application", priority = 100, port = "22" }
    Allow-AKS-HTTPS = { src = "aks", dst = "application", priority = 110, port = "443" }
    Allow-App-SQL   = { src = "application", dst = "data", priority = 100, port = "1433" }
    Allow-AKS-SQL   = { src = "aks", dst = "data", priority = 110, port = "1433" }
  }
}

resource "azurerm_virtual_network" "lab" {
  name                = module.settings.vnet
  location            = module.settings.location
  resource_group_name = data.azurerm_resource_group.sandbox.name
  address_space       = [local.network]
  tags                = local.tags
}

resource "azurerm_subnet" "lab" {
  for_each             = local.subnets
  name                 = "snet-${each.key}"
  resource_group_name  = data.azurerm_resource_group.sandbox.name
  virtual_network_name = azurerm_virtual_network.lab.name
  address_prefixes     = [each.value]
}

resource "azurerm_network_security_group" "lab" {
  for_each            = local.subnets
  name                = module.settings.nsg_names[each.key]
  location            = azurerm_virtual_network.lab.location
  resource_group_name = data.azurerm_resource_group.sandbox.name
  tags                = local.tags
}

resource "azurerm_network_security_rule" "deny" {
  for_each                    = local.protected
  name                        = "Deny-All-Inbound"
  priority                    = 4000
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = data.azurerm_resource_group.sandbox.name
  network_security_group_name = azurerm_network_security_group.lab[each.key].name
}

resource "azurerm_network_security_rule" "allow" {
  for_each                    = local.allowed
  name                        = each.key
  priority                    = each.value.priority
  direction                   = "Inbound"
  access                      = "Allow"
  protocol                    = "Tcp"
  source_port_range           = "*"
  destination_port_range      = each.value.port
  source_address_prefix       = local.subnets[each.value.src]
  destination_address_prefix  = local.subnets[each.value.dst]
  resource_group_name         = data.azurerm_resource_group.sandbox.name
  network_security_group_name = azurerm_network_security_group.lab[each.value.dst].name
}

resource "azurerm_subnet_network_security_group_association" "lab" {
  for_each                  = local.protected
  subnet_id                 = azurerm_subnet.lab[each.key].id
  network_security_group_id = azurerm_network_security_group.lab[each.key].id
  depends_on                = [azurerm_network_security_rule.deny, azurerm_network_security_rule.allow]
}
