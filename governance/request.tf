# Omit request for the original placement-only exercise.
variable "request" {
  description = "Synthetic intake for one subscription. Never supply credentials or customer data."
  default     = null
  type = object({
    stage               = string
    owner               = string
    on_call             = string
    business_unit       = string
    cost_center         = string
    monthly_budget_usd  = number
    data_classification = string
    compliance_scope    = set(string)
    destination         = string
    operator_group      = string
    auditor_group       = string
    deployment_identity = string
  })
  validation {
    condition = var.request == null ? true : try(
      contains(["nonprod", "prod"], var.request.stage) &&
      alltrue([for s in [var.request.owner, var.request.on_call, var.request.business_unit, var.request.destination] : length(trimspace(s)) > 0]) &&
      can(regex("^CC-[0-9]{4}$", var.request.cost_center)) &&
      var.request.monthly_budget_usd > 0,
      false
    )
    error_message = "Provide prod or nonprod, owner, on-call team, business unit, destination, CC-#### cost center and a positive monthly budget."
  }
  validation {
    condition = var.request == null ? true : try(
      contains(["synthetic", "internal", "restricted"], var.request.data_classification) &&
      length(var.request.compliance_scope) > 0 &&
      alltrue([for s in var.request.compliance_scope : contains(["lab", "internal", "pci-dss", "hipaa", "soc2"], s)]) &&
      (!contains(var.request.compliance_scope, "lab") || (
        length(var.request.compliance_scope) == 1 &&
        var.request.stage == "nonprod" &&
        var.request.data_classification == "synthetic"
      )),
      false
    )
    error_message = "Declare data classification and review scope. Lab scope is reserved for synthetic nonproduction requests and cannot be combined with other scopes."
  }
  validation {
    condition = var.request == null ? true : try(
      length(distinct([
        for principal in [
          var.request.operator_group,
          var.request.auditor_group,
          var.request.deployment_identity
        ] : lower(trimspace(principal)) if trimspace(principal) != ""
      ])) == 3,
      false
    )
    error_message = "Provide separate, nonempty operator, auditor and deployment identity names."
  }
}

output "subscription_review" {
  value = var.request == null ? null : {
    status                = "Pending human review"
    subscription          = "sub-${var.workload}-${var.request.stage}"
    management_group_path = join(" / ", local.path)
    accountability = {
      owner         = var.request.owner
      on_call       = var.request.on_call
      business_unit = var.request.business_unit
    }
    finance = {
      cost_center        = var.request.cost_center
      monthly_budget_usd = var.request.monthly_budget_usd
    }
    data_classification = var.request.data_classification
    compliance_scope    = var.request.compliance_scope
    network = {
      destination     = var.request.destination
      corporate_route = var.corporate_connectivity
    }
    proposed_access = {
      operations = { principal = var.request.operator_group, scope = "Workload resource group", intent = "Read diagnostics and invoke approved recovery" }
      audit      = { principal = var.request.auditor_group, scope = "Evidence store", intent = "Read retained evidence" }
      deployment = { principal = var.request.deployment_identity, scope = "Workload resource group", intent = "Deploy approved resources without role administration" }
    }
    reviewers = concat(["Product", "Finance", "Networking", "Identity", "Security"], var.request.stage == "prod" ? ["Production change owner"] : [], var.request.data_classification == "restricted" ? ["Privacy"] : [])
  }
}
