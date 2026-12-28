# Identity and access review for SaaS subscriptions

**Proposed Azure RBAC design.** The [offline Terraform exercise](../governance/README.md#test-environment-isolation) validates three declared names and produces a review record. No Entra objects, Azure roles, access policies or routes are created. Use the [onboarding checklist](../runbooks/subscription-onboarding.md) before provisioning.

## Permission matrix

For each assignment identify the principal (who), role (allowed actions) and scope (where). The last column specifies a test that should fail for the principal under review. The proposed custom permissions need separate role definitions and review.

| Principal | Proposed permission | Narrowest intended scope | Action that should fail |
| --- | --- | --- | --- |
| Operators | Read workload diagnostics and start only reviewed recovery jobs using scoped permissions | Workload monitoring resources and specific automation jobs in one environment | Edit the runbook, assign roles or delete evidence |
| Evidence readers | Storage Blob Data Reader for sanitized evidence in Blob Storage | Dedicated evidence container for that workload and stage | Write evidence or read customer payloads or Terraform state |
| Deployment identity | Custom deployment role limited to approved resource types and operations | Workload resource group in one environment | Grant access, modify evidence or deploy to another stage |
| Terraform state writer | Storage Blob Data Contributor for Terraform state operations | Dedicated state container for one deployment boundary | Read another environment's state |
| Access administrator | Eligible, time-limited Role Based Access Control Administrator with assignment conditions | Approved scope, assignable roles and principal set | Grant an unapproved role or self-elevate |
| Security responder | Security Reader with separately approved evidence access as needed | Subscriptions under investigation | Change workloads or suppress evidence |

The first three rows correspond to Terraform input fields. The remaining rows are design guidance. Each role row describes intended effective access. Azure grants can accumulate through group membership and parent scopes. A missing grant in one role does not prove an operation is blocked. Check all effective permissions. If a runbook runs under a managed identity, review what that identity can do and which parameters a caller can supply.

## Naming contract

Use lowercase names built from the workload code, the exact stage and a role suffix. A substring check would accept `nonprod` when searching for `prod`. [The Terraform logic](../governance/access.tf) compares complete strings.

| Request field | Nonproduction | Production |
| --- | --- | --- |
| operator_group | transfer-nonprod-operators | transfer-prod-operators |
| auditor_group | transfer-nonprod-evidence-readers | transfer-prod-evidence-readers |
| deployment_identity | transfer-nonprod-deployer | transfer-prod-deployer |

The earlier `transfer-evidence-readers` example is now rejected. Update local examples to use the stage-specific group. In a real tenant first confirm the intended group with Identity. Renaming a request field cannot change group membership or privileges.

## Before granting access

1. **Verify identity.** Resolve each principal to its tenant, immutable object ID and type. Reject ambiguous names, disabled principals and unowned groups. Review direct and nested group membership for conflicts between operators and independent auditors.
2. **Verify scope.** Inspect inherited assignments, conditions and any broader roles. Separate state containers or accounts across trust boundaries. Different blob keys alone do not isolate writers. Keep the lab's existing backend unchanged.
3. **Review automation.** Prefer a managed identity for Azure-hosted jobs. For external delivery pipelines, bind federated credentials to a reviewed repository and protected environment. Separate production and nonproduction identities. Restrict who can approve a production run and edit its workflow.
4. **Test before handover.** With synthetic data in an authorized test environment, exercise one required action and one prohibited action per principal. Preserve the scope, object ID, result, time and reviewer in a restricted evidence store. Stop on unexpected success. Remove unintended grants and repeat the test.
5. **Maintain access.** Assign an access-review owner and review date. Recheck after team changes, scope moves and incidents. Use time-bound elevation through Privileged Identity Management where available. Keep emergency access separate from daily operations, monitored and regularly tested.

## Decision example

An on-call engineer can start a reviewed recovery job for the transfer worker. The engineer should be unable to edit the recovery code or delete its audit record. If the job can replay customer files, require delivery reconciliation before replay and escalate uncertain cases. Record the outcome and verify customer delivery.

## References

- [Microsoft Azure RBAC best practices](https://learn.microsoft.com/en-us/azure/role-based-access-control/best-practices)
- [Azure storage role definitions](https://learn.microsoft.com/en-us/azure/role-based-access-control/built-in-roles/storage)
- [Emergency access accounts](https://learn.microsoft.com/en-us/entra/identity/role-based-access-control/security-emergency-access)
