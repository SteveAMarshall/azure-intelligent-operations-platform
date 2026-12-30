# Azure operations extension

Phase status lives in the [training tracker](../TRAINING_TRACKER.md). Tutors follow [AGENTS.md](../../AGENTS.md).

A01–A05 are already complete in the existing Azure project. Z01–Z03 reuse that repository. Do not rewrite the Azure labs to fit this folder. Add only sanitized notes and evidence links here.

## Exercises

| ID | Observable result | Existing starting point |
| --- | --- | --- |
| Z01 | Use the repo governance exercise to compare two subscription placements. Run an allowed and a denied access test in the provided test environment. Explain blast radius. | [Lab 03 · Management groups](../../governance/README.md) · [Permission matrix](../../architecture/identity-and-access.md) |
| Z02 | Run the offline drift exercise, triage a missing association and verify the repair. Correlate one activity event with actor, scope and time using sanitized output. | [Subnet drift exercise](../../observability/drift.md) · [Activity Log exercise](../../observability/README.md) |
| Z03 | If permitted, deploy the same service to AKS in a temporary sandbox. Verify connectivity, identity, logs and cleanup. Record sandbox restrictions and keep live AKS open if unavailable. | [Network design](../../architecture/network-design.md) reserves `snet-aks`. A05 did not prove that a cluster exists. |

Prefer a Pluralsight Azure sandbox. Sandboxes expire after about four hours. Keep credentials and raw identifiers out of Git.
