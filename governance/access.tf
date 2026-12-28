# Validate the declared identities only. Azure permissions require a separate review.
locals {
  access_prefix = var.request == null ? null : "${var.workload}-${var.request.stage}"
  access_matrix = var.request == null ? {} : {
    operations = {
      principal = var.request.operator_group
      expected  = "${local.access_prefix}-operators"
      kind      = "Entra security group"
      scope     = "sub-${local.access_prefix} / workload diagnostics and approved runbooks"
      intent    = "Read diagnostics and invoke approved recovery"
      boundary  = "No role assignments, runbook edits or evidence deletion"
    }
    audit = {
      principal = var.request.auditor_group
      expected  = "${local.access_prefix}-evidence-readers"
      kind      = "Entra security group"
      scope     = "Evidence container for sub-${local.access_prefix}"
      intent    = "Read retained evidence"
      boundary  = "No write, delete, customer payload or Terraform state access"
    }
    deployment = {
      principal = var.request.deployment_identity
      expected  = "${local.access_prefix}-deployer"
      kind      = "Workload identity"
      scope     = "sub-${local.access_prefix} / workload resource group"
      intent    = "Deploy approved resources without role administration"
      boundary  = "No role grants, evidence modification or cross-environment access"
    }
  }

  mismatches = [for role, binding in local.access_matrix :
    "${role} requires ${binding.expected}" if binding.principal != binding.expected
  ]
}
