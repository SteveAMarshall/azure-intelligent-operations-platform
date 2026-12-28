run "partner_delivery" {
  command = plan
  assert {
    condition     = output.placement.management_group_path == "enterprise / workloads / online"
    error_message = "Partner-only delivery should use Online in this design."
  }
}
run "corporate_destination" {
  command = plan
  variables {
    corporate_connectivity = true
    requested_group        = "corp"
  }
  assert {
    condition     = output.placement.management_group_path == "enterprise / workloads / corp"
    error_message = "The internal destination requires Corp."
  }
}
run "separate_environments" {
  command = plan
  variables {
    workload = "billing"
  }
  assert {
    condition     = output.placement.subscriptions.prod == "sub-billing-prod" && output.placement.subscriptions.nonprod == "sub-billing-nonprod"
    error_message = "Generate distinct production and nonproduction subscriptions."
  }
}
run "reject_online_with_corporate_route" {
  command = plan
  variables {
    corporate_connectivity = true
    requested_group        = "online"
  }
  expect_failures = [output.placement]
}
run "reject_platform_for_workload" {
  command = plan
  variables {
    requested_group = "platform"
  }
  expect_failures = [var.requested_group]
}
run "reject_sandbox_for_workload" {
  command = plan
  variables {
    requested_group = "sandbox"
  }
  expect_failures = [var.requested_group]
}
