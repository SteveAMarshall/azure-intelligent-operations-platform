# Incident simulations

Use this catalog when the related platform exists. Each drill ends with a short postmortem: customer impact, detection, evidence, owner and preventive action. P06 is the scored incident-review exercise. These drills can also support K05–K07, D05, W06 and A05.

Status for the related training exercise lives in the [training tracker](../TRAINING_TRACKER.md). Store sanitized notes in this folder. Keep credentials, kubeconfig files, and raw account identifiers out of Git.

| ID | Scenario | Typical signal | Related exercises |
| --- | --- | --- | --- |
| INC01 | HTTP 503 from routing or readiness | Service has endpoints, but probes fail or traffic points at the wrong backend | K03, K05 |
| INC02 | CrashLoopBackOff | Container starts and exits; restart count climbs | D05, K02 |
| INC03 | Bad deploy outage and rollback | New revision serves errors; previous revision is healthy | K06, W06, P03, P04 |
| INC04 | OOMKilled | Container exceeds its memory limit and is killed | K05 |
| INC05 | 500% traffic and HPA | Latency rises; replica count should scale within limits | K07, P05 |
| INC06 | Worker node failure | Pods on the lost node disappear; replacements schedule elsewhere | K01, K02 |
| INC07 | Database unavailable | Application errors after the data store stops accepting connections | D04, K04 |
| INC08 | Image pull authentication failure | Pods stay in `ErrImagePull` or `ImagePullBackOff` | K06, W05, Z03 |
| INC09 | Unexpected cost spike (FinOps) | Sandbox or personal account spend jumps because a cluster, NAT, or disk stayed up | W07, P01, P07 |
| INC10 | Terraform drift | Live configuration no longer matches the last approved plan | A05, Z02, P01 |

## Postmortem template

Copy this block into a dated note after each drill.

```markdown
## INC0X · YYYY-MM-DD · Mira or Grok

- Scenario:
- What failed:
- Customer or operator impact:
- How it was detected:
- Timeline (UTC):
- Recovery action and evidence:
- What a Director should ask the team:
- Control to add or tighten:
- Follow-up owner and date:
```

## Director lens

A useful postmortem answers:

1. Who noticed first, and how long until a human could act?
2. Was the blast radius limited to the lab, or could the same change reach production?
3. Did recovery restore configuration only, or also prove the user path worked?
4. Which signal was missing: logs, metrics, traces, a probe, or a cost alarm?
5. What decision should stay with an operator, and what should be automated?

The Azure drift detector in [observability/drift.md](../../observability/drift.md) is the completed example of a narrow, read-only check. Later drills should keep that habit: confirm the target, capture evidence, then change anything.
