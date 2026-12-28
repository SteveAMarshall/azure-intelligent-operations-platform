terraform {
  required_version = ">= 1.7, < 2.0"
}

# Offline design exercise. Only workload subscriptions are in scope.
variable "workload" {
  type    = string
  default = "transfer"
  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,28}[a-z0-9]$", var.workload))
    error_message = "Choose a lowercase workload code of 3 to 30 characters."
  }
}

variable "corporate_connectivity" {
  type        = bool
  default     = false
  nullable    = false
  description = "Does this service require a route to the corporate network?"
}

variable "requested_group" {
  type        = string
  default     = "auto"
  description = "Use auto for a recommendation or submit a proposed placement for review."
  validation {
    condition     = contains(["auto", "corp", "online"], var.requested_group)
    error_message = "Workload subscriptions must use corp or online, or request auto placement."
  }
}

locals {
  recommended = var.corporate_connectivity ? "corp" : "online"
  path        = ["enterprise", "workloads", local.recommended]
}

output "placement" {
  value = {
    management_group_path = join(" / ", local.path)
    subscriptions = {
      for stage in ["nonprod", "prod"] : stage => "sub-${var.workload}-${stage}"
    }
  }
  precondition {
    condition     = var.requested_group == "auto" || var.requested_group == local.recommended
    error_message = "The requested group conflicts with the connectivity requirement. Review routing before approval."
  }
}
