# Controlled NSG recovery

[Operator runbook](../runbooks/nsg-recovery.md) · [Implementation](../observability/recovery.py)

This is an operator-started fault drill. It tests whether the standard Terraform lab can detect and correct one missing association. It has no schedule, AI decision maker or production mode.

```mermaid
flowchart TD
    A[Validate target and rules] --> B{Operator approval}
    B -->|Declined| C[Stop without writing]
    B -->|Approved| D[Recheck network and subnet]
    D --> E[Detach test NSG]
    E --> F{Only expected drift?}
    F -->|No| G[Escalate]
    F -->|Yes| H[Recheck empty subnet and NSG]
    H --> I[One restore request]
    I --> J{Subnet and all five checks match?}
    J -->|No| G
    J -->|Yes| K[Record verified recovery]
```

## Trust boundaries

The existing sandbox guard checks the subscription and playground group. The Python process pins both for subsequent CLI calls and detector subprocesses. The standard profile fixes the network, region and address space. Additional checks pin the test subnet ID and prefix, the NSG ID, lab tags and single custom inbound deny rule. Occupancy checks inspect Azure's subnet references, including IP configurations, private endpoints, delegations and service links.

The Azure CLI reads and updates are separate calls. There is no atomic compare-and-swap, Terraform state lock or protection against another writer racing the checks. Require exclusive access and independently confirm the subnet is unused. Missing or hidden references cannot establish absolute emptiness. The tool refuses to replace an observed association. It never creates an NSG, modifies a rule, or edits Terraform state.

The [drift detector](../observability/drift.md) must observe exactly one live SEV3 missing link before repair. A fresh subnet read must still show no attachment. Verification checks the subnet and NSG again, then re-reads the VNet. Failure after requesting detachment can leave the subnet exposed. There is no blind rollback after ambiguous results. A separately approved repair can only reattach the expected NSG.

## Measurement and evidence

Monotonic seconds measure detection from the detach request through confirmed drift, remediation from detection through verification, and total time from the detach request through verification. CLI latency is included. These are drill measurements, not customer downtime or fleet MTTR. A repair-only invocation has no original fault clock.

Private, local JSON Lines record UTC milestones and snapshots. A final JSON report records the outcome. Evidence is editable, is not a compliance archive and may be incomplete after process loss. The tool tracks verified repair-only invocations separately from automated restoration. It cannot count interventions made outside this tool.
