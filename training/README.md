# Cloud engineering training

This folder is the shared training area for Steve Marshall. The tutors are Mira (ChatGPT) and Grok (Cloud & GitOps Trainer). Both use these files as the source of truth.

| Open | Purpose |
| --- | --- |
| [Training tracker](TRAINING_TRACKER.md) | Resume here, checklist, status, and evidence |
| [Session log](SESSION_LOG.md) | Append-only handoff between Mira and Grok |
| [Tutor instructions](../AGENTS.md) | How both tutors must run a session |
| [Docker labs](docker/README.md) | D01–D05, D01 active |
| [Kubernetes labs](kubernetes/README.md) | K01–K07 |
| [Azure operations extension](azure/README.md) | Z01–Z03 |
| [AWS labs](aws/README.md) | W01–W07 |
| [GitOps and operations](gitops/README.md) | P01–P08 |
| [Incident simulations](incident-simulations/README.md) | Failure catalog and Director-lens postmortems |
| [Interview preparation](interview-preparation/README.md) | P08 practice notes |

Completed Azure work stays in the existing project folders. Do not move or rewrite those labs to make room for this training area.

| Completed exercise | Evidence in this repository |
| --- | --- |
| A01 Azure networking and NSG repair | [Lab 01](../README.md#lab-01--repair-a-missing-network-security-group-association) · [Network design](../architecture/network-design.md) |
| A02 Terraform network on Mac | [Lab 02 guide](../terraform/README.md) · [Mac deployment](../README.md#december-27-2026--mac-deployment-and-recovery) |
| A03 Remote state management | [Shared state runbook](../runbooks/shared-state.md) |
| A04 Environment rebuild | [Fresh sandbox rebuild](../README.md#lab-02--fresh-sandbox-rebuild) · [v0.2.0 notes](../docs/release-v0.2.0.md) |
| A05 Live drift detection | [Subnet drift exercise](../observability/drift.md) |

The active exercise is **D01**. Resume with the read-only Docker preflight in the [tracker](TRAINING_TRACKER.md#current-position--next-step).
