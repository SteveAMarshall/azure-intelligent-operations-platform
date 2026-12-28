variables {
  request = {
    stage               = "prod"
    owner               = "TransferOperations"
    on_call             = "TransferOnCall"
    business_unit       = "Engineering"
    cost_center         = "CC-1001"
    monthly_budget_usd  = 250
    data_classification = "restricted"
    compliance_scope    = ["internal"]
    destination         = "External delivery partner"
    operator_group      = "transfer-prod-operators"
    auditor_group       = "transfer-prod-evidence-readers"
    deployment_identity = "transfer-prod-deployer"
  }
}

run "production_requires_review" {
  command = plan
  assert {
    condition = (
      output.subscription_review.status == "Pending human review" &&
      output.subscription_review.subscription == "sub-transfer-prod" &&
      length(output.subscription_review.proposed_access) == 3 &&
      alltrue([for role, binding in output.subscription_review.proposed_access :
        binding.principal == binding.expected && strcontains(binding.scope, "sub-transfer-prod")
      ])
    )
    error_message = "Valid production requests still require human review and stage-specific scopes."
  }
}

run "reject_prod_identity_in_nonprod" {
  command = plan
  variables {
    request = merge(var.request, {
      stage          = "nonprod"
      operator_group = "transfer-nonprod-operators"
      auditor_group  = "transfer-nonprod-evidence-readers"
    })
  }
  expect_failures = [output.subscription_review]
}

run "another_workload" {
  command = plan
  variables {
    workload = "billing"
    request = merge(var.request, {
      operator_group      = "billing-prod-operators"
      auditor_group       = "billing-prod-evidence-readers"
      deployment_identity = "billing-prod-deployer"
    })
  }
  assert {
    condition     = output.subscription_review.proposed_access.operations.principal == "billing-prod-operators"
    error_message = "The workload code must drive identity names."
  }
}

run "reject_nonprod_operator" {
  command = plan
  variables {
    request = merge(var.request, { operator_group = "transfer-nonprod-operators" })
  }
  expect_failures = [output.subscription_review]
}

run "reject_nonprod_deployer" {
  command = plan
  variables {
    request = merge(var.request, { deployment_identity = "transfer-nonprod-deployer" })
  }
  expect_failures = [output.subscription_review]
}

run "reject_nonprod_auditor" {
  command = plan
  variables {
    request = merge(var.request, { auditor_group = "transfer-nonprod-evidence-readers" })
  }
  expect_failures = [output.subscription_review]
}

run "reject_unscoped_auditor" {
  command = plan
  variables {
    request = merge(var.request, { auditor_group = "transfer-evidence-readers" })
  }
  expect_failures = [output.subscription_review]
}

run "reject_wrong_workload" {
  command = plan
  variables {
    request = merge(var.request, { operator_group = "billing-prod-operators" })
  }
  expect_failures = [output.subscription_review]
}

run "reject_wrong_role" {
  command = plan
  variables {
    request = merge(var.request, { operator_group = "transfer-prod-admins" })
  }
  expect_failures = [output.subscription_review]
}

run "reject_partial_match" {
  command = plan
  variables {
    request = merge(var.request, { deployment_identity = "transfer-prod-deployer-extra" })
  }
  expect_failures = [output.subscription_review]
}
