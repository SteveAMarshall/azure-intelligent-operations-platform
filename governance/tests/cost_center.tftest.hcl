variables {
  request = {
    stage               = "nonprod"
    owner               = "Operations"
    on_call             = "Pager"
    business_unit       = "Engineering"
    cost_center         = "CC-0123"
    monthly_budget_usd  = 250
    data_classification = "synthetic"
    compliance_scope    = ["lab"]
    destination         = "Test partner"
    operator_group      = "transfer-nonprod-operators"
    auditor_group       = "transfer-nonprod-evidence-readers"
    deployment_identity = "transfer-nonprod-deployer"
  }
}

run "review_cost_center" {
  command = plan
  assert {
    condition     = output.subscription_review.finance.cost_center == "CC-0123"
    error_message = "The review must preserve a valid four-digit cost center including its leading zero."
  }
}

run "reject_short_cost_center" {
  command = plan
  variables {
    request = merge(var.request, { cost_center = "CC-123" })
  }
  expect_failures = [var.request]
}
