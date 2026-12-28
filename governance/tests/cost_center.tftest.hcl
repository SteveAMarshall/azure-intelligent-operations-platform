variables {
  request = {
    stage               = "nonprod"
    owner               = "Operations"
    on_call             = "Pager"
    business_unit       = "Engineering"
    cost_center         = "CC-123"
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
}
