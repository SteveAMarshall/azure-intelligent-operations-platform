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
    operator_group      = "ops"
    auditor_group       = "audit"
    deployment_identity = "deploy"
  }
}
run "review_partner" {
  command = plan
  assert {
    condition     = output.subscription_review.subscription == output.placement.subscriptions.nonprod && output.subscription_review.status == "Pending human review" && output.subscription_review.management_group_path == output.placement.management_group_path && output.subscription_review.proposed_access.audit.principal == "audit"
    error_message = "Review must match the proposed placement and remain pending."
  }
}
run "review_internal" {
  command = plan
  variables {
    corporate_connectivity = true
    request                = merge(var.request, { stage = "prod", data_classification = "restricted", compliance_scope = ["internal"], destination = "Internal server" })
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
    request = merge(var.request, { stage = "prod" })
  }
  expect_failures = [var.request]
}
run "reject_auditor_group" {
  command = plan
  variables {
    request = merge(var.request, { auditor_group = " OPS " })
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
