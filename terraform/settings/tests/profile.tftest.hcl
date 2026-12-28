run "legacy" {
  command = plan
  variables {
    config = jsondecode(file("../profiles/legacy.json"))
  }
  assert {
    condition     = output.vnet == "vnet-aiops-dev-eus-002" && alltrue([for tier, name in output.nsg_names : name == "nsg-${tier}-dev-eus-002"]) && length(output.nsg_names) == 5 && output.address_space == "10.20.0.0/16" && output.tags == tomap(jsondecode(file("../tags.json")))
    error_message = "Existing lab identity changed."
  }
}
run "standard" {
  command = plan
  variables {
    config = jsondecode(file("../profiles/standard.json"))
  }
  assert {
    condition     = output.vnet == "vnet-aiops-dev-eus-001" && output.nsg_names.application == "nsg-application-dev-eus-001"
    error_message = "Fresh labs must start at 001."
  }
}
run "qa" {
  command = plan
  variables {
    config = jsondecode(file("../profiles/qa.json"))
  }
  assert {
    condition     = output.vnet == "vnet-transfer-qa-eus2-001" && output.location == "eastus2" && output.nsg_names.data == "nsg-data-qa-eus2-001" && output.subnets.aks == "10.30.16.0/20" && output.subnets.data == "10.30.3.0/24" && output.address_space == "10.30.0.0/16" && output.tags.Environment == "QualityAssurance" && output.tags.Application == "TransferService" && output.tags.ManagedBy == "Terraform"
    error_message = "QA values do not agree."
  }
}
run "reject_instance_number_000" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { instance_number = "000" })
  }
  expect_failures = [var.config]
}
run "reject_instance_number_1" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { instance_number = "1" })
  }
  expect_failures = [var.config]
}
run "reject_region_invalid" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { region = "invalid" })
  }
  expect_failures = [var.config]
}
run "reject_application_BAD" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { application = "BAD" })
  }
  expect_failures = [var.config]
}
run "reject_environment_unknown" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { environment = "unknown" })
  }
  expect_failures = [var.config]
}
run "reject_address_space_10_10_0_0_16" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { address_space = "10.10.0.0/16" })
  }
  expect_failures = [var.config]
}
run "reject_address_space_10_0_0_0_24" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { address_space = "10.0.0.0/24" })
  }
  expect_failures = [var.config]
}
run "reject_address_space_10_999_0_0_16" {
  command = plan
  variables {
    config = merge(jsondecode(file("../profiles/standard.json")), { address_space = "10.999.0.0/16" })
  }
  expect_failures = [var.config]
}
