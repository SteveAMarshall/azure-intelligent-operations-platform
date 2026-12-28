# Review a new SaaS subscription request

**Proposed operating procedure.** Use this checklist before provisioning an enterprise workload. For the temporary Pluralsight exercise use the [sandbox runbook](new-environment.md). Keep the existing lab scripts scoped to training.

## 1. Record the request

Copy this table into the approved change system. The worked example is a design exercise. Replace every proposed or pending value with a reviewed decision. Keep credentials, tokens, state and sensitive customer details out of Git.

| Decision | Example for the first pilot | Reviewer |
| --- | --- | --- |
| Product and environment | Managed file transfer, nonproduction | Product owner |
| Accountable team and on-call route | Transfer operations, escalation contact pending | Service owner |
| Tenant, billing and budget | Existing corporate tenant proposed, billing owner and budget pending | Finance and platform |
| Management group | Online, external partner only, no corporate routes | Network engineering |
| Data and location | Synthetic files only, approved region and retention pending | Security and privacy |
| Connectivity | Approved HTTPS ingress and partner egress, address allocation and DNS pending | Network engineering |
| Access | Separate operator, auditor and deployment identities. Named groups pending | Identity owner |
| Recovery | Delivery deadline, recovery time and tolerated data loss pending | Product owner |
| Lifecycle | Pilot end date, evidence retention and deletion owner pending | Service owner |

**Example decision — hold.** Resolve the pending items before requesting a subscription. If a corporate route is required, revisit [workload placement](../architecture/enterprise-landing-zone.md#proposed-hierarchy).

## 2. Review access before deployment

Map each responsibility to a named group or workload identity. Record exact scopes, approved actions and test results. The table describes intended access. It grants no permissions.

| Principal | Intended scope | Verify a boundary |
| --- | --- | --- |
| Workload deployment identity | Approved resources in one environment | Cannot grant roles or deploy to another environment |
| Network state writer | Storage Blob Data Contributor on its own state container | Cannot read the production state container |
| On-call group | Read diagnostics and invoke reviewed recovery actions | Cannot change access policy or delete audit evidence |
| Auditor group | Read approved configuration and retained evidence | Cannot deploy resources or read customer file contents |

Use time-limited elevation for exceptional administration. Document the approver, expiry, emergency access procedure and audit review. Never use the same unrestricted identity to deploy platform and application resources.

## 3. Provision and verify a nonproduction pilot

The platform owner uses the organization's approved subscription provisioning process after sign-off. Review inherited policies before placing the subscription. Save sanitized results for each check in the change record.

- **Platform** confirms the subscription, parent group, billing owner and budget notification destination. Confirm delivery of a test notification.
- **Identity** tests both permitted and denied actions with representative identities on disposable resources. Inspect inherited permissions if a denial unexpectedly succeeds.
- **Networking** checks address overlap, DNS resolution, approved destinations and blocked cross-environment traffic.
- **Governance** checks actual tag values against the approved product inventory. Review [lab tag meanings](../standards/operations.md#ten-required-tags) before replacing training values. Record policy findings and expiring exceptions.
- **Operations** confirms logs arrive centrally, a test incident pages the right team and state recovery works in isolation. Run the [delayed delivery exercise](../architecture/enterprise-landing-zone.md#managed-file-transfer-example) with synthetic data.

## 4. Decide whether to hand over

Record the reviewer, date, deployment revision, evidence links and decision. Hold handover on missing ownership, unapproved access, lost telemetry or failed recovery. Restrict new changes, preserve evidence and correct the failed control before retesting. Production requires a separately reviewed subscription and its own evidence.

When the service retires, inventory dependencies, review retention obligations, revoke workload access and preserve required evidence before closure. Review inherited policy changes before moving the subscription to Decommissioned. Record final cost and deletion approval.
