# Shared by network and storage. No provider, credentials or state required.
variable "config" {
  type = object({
    application     = string
    environment     = string
    region          = string
    instance_number = string
    address_space   = string
    tags            = map(string)
  })
  nullable = false
  validation {
    condition = (
      can(regex("^[a-z][a-z0-9]{1,19}$", var.config.application)) &&
      can(regex("^[0-9]{3}$", var.config.instance_number)) &&
      var.config.instance_number != "000" &&
      contains(keys(jsondecode(file("${path.module}/catalog.json")).regions), var.config.region) &&
      contains(keys(jsondecode(file("${path.module}/catalog.json")).environments), var.config.environment)
    )
    error_message = "Use a 2-20 character lowercase application code starting with a letter, a catalog region and environment, and instance 001-999."
  }
  validation {
    condition = (
      can(regex("^10[.][0-9]{1,3}[.]0[.]0/16$", var.config.address_space)) &&
      try(cidrsubnet(var.config.address_space, 0, 0) == var.config.address_space, false) &&
      var.config.address_space != "10.10.0.0/16"
    )
    error_message = "Choose a canonical 10.x.0.0/16 outside the original CLI network."
  }
  validation {
    condition = (
      toset(keys(var.config.tags)) == toset(["Application", "Owner", "CostCenter", "BusinessUnit"]) &&
      alltrue([for v in values(var.config.tags) : try(length(trimspace(v)) > 0 && length(v) <= 256, false)])
    )
    error_message = "Supply nonempty Application, Owner, CostCenter and BusinessUnit tags only."
  }
}

locals {
  cidr = var.config.address_space
  subnets = {
    management       = cidrsubnet(local.cidr, 8, 1)
    application      = cidrsubnet(local.cidr, 8, 2)
    data             = cidrsubnet(local.cidr, 8, 3)
    aks              = cidrsubnet(local.cidr, 4, 1)
    remediation-test = cidrsubnet(local.cidr, 8, 4)
  }
  catalog = jsondecode(file("${path.module}/catalog.json"))
  suffix = join("-", [
    var.config.environment,
    lookup(local.catalog.regions, var.config.region, "invalid"),
    var.config.instance_number
  ])
}

output "suffix" {
  value = local.suffix
}
output "vnet" {
  value = "vnet-${var.config.application}-${local.suffix}"
}
output "location" {
  value = var.config.region
}
output "address_space" {
  value = var.config.address_space
}
output "tags" {
  value = tomap(merge(jsondecode(file("${path.module}/../tags.json")), var.config.tags, {
    Environment = lookup(local.catalog.environments, var.config.environment, "invalid")
  }))
}

output "subnets" {
  value = local.subnets
}
output "nsg_names" {
  value = { for tier in keys(local.subnets) : tier => "nsg-${tier}-${local.suffix}" }
}
