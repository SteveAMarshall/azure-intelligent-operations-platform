variables {
  request = {
    stage               = "nonprod"
    owner               = "Operations"
    on_call             = "Pager"
    business_unit       = "Engineering"
    cost_center         = "CC-1001"
    monthly_budget_usd  = 250
    data_classification = "synthetic"
    compliance_scope    = ["lab"]
    destination         = "Test partner"
    operator_group      = "transfer-nonprod-operators"
    auditor_group       = "transfer-nonprod-evidence-readers"
    deployment_identity = "transfer-nonprod-deployer"
  }
}
run "review_partner" {
  command = plan
  assert {
    condition     = output.subscription_review.subscription == output.placement.subscriptions.nonprod && output.subscription_review.status == "Pending human review" && output.subscription_review.management_group_path == output.placement.management_group_path && output.subscription_review.proposed_access.audit.principal == "transfer-nonprod-evidence-readers"
    error_message = "Review must match the proposed placement and remain pending."
  }
}
run "review_internal" {
  command = plan
  variables {
    corporate_connectivity = true
    request                = merge(var.request, { stage = "prod", operator_group = "transfer-prod-operators", auditor_group = "transfer-prod-evidence-readers", deployment_identity = "transfer-prod-deployer", data_classification = "restricted", compliance_scope = ["internal"], destination = "Internal server" })
  }
  assert {
    condition     = output.subscription_review.subscription == output.placement.subscriptions.prod && output.subscription_review.management_group_path == "enterprise / workloads / corp" && contains(output.subscription_review.reviewers, "Privacy") && contains(output.subscription_review.reviewers, "Production change owner")
    error_message = "Check production, privacy and corporate route review."
  }
}
run "reject_owner" {
  command = plan
  variables {
    request = merge(var.request, { owner = " " })
  }
  expect_failures = [var.request]
}
run "reject_cost_center" {
  command = plan
  variables {
    request = merge(var.request, { cost_center = "invalid" })
  }
  expect_failures = [var.request]
}
run "reject_monthly_budget_usd" {
  command = plan
  variables {
    request = merge(var.request, { monthly_budget_usd = 0 })
  }
  expect_failures = [var.request]
}
run "reject_stage" {
  command = plan
  variables {
    request = merge(var.request, { stage = "prod", operator_group = "transfer-prod-operators", auditor_group = "transfer-prod-evidence-readers", deployment_identity = "transfer-prod-deployer" })
  }
  expect_failures = [var.request]
}
run "reject_auditor_group" {
  command = plan
  variables {
    request = merge(var.request, { auditor_group = " TRANSFER-NONPROD-OPERATORS " })
  }
  expect_failures = [var.request]
}
run "reject_compliance_scope" {
  command = plan
  variables {
    request = merge(var.request, { compliance_scope = [] })
  }
  expect_failures = [var.request]
}
run "reject_data_classification" {
  command = plan
  variables {
    request = merge(var.request, { data_classification = "restricted" })
  }
  expect_failures = [var.request]
}

run "review_internal_scope" {
  command = plan
  variables {
    request = merge(var.request, { compliance_scope = ["internal"] })
  }
  assert {
    condition     = one(output.subscription_review.compliance_scope) == "internal" && output.subscription_review.status == "Pending human review"
    error_message = "The review must retain the internal scope and require human review."
  }
}

run "reject_mixed_lab_scope" {
  command = plan
  variables {
    request = merge(var.request, { compliance_scope = ["lab", "internal"] })
  }
  expect_failures = [var.request]
}
