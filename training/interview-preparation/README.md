# Interview preparation

Steve is preparing for Director and Senior Director conversations. The training path closes the gap between operational leadership and hands-on implementation. Certification can support that path. It does not delay the job search.

The scored architecture review is **P08** in the [training tracker](../TRAINING_TRACKER.md): rebuild the service from the runbook, present a five-minute architecture review, and answer three interview questions about deployment risk, outage response and AWS platform choice. Record gaps and repeat weak sections.

Tutors follow [AGENTS.md](../../AGENTS.md). At each milestone, ask Steve to explain one operational tradeoff or predict what will fail. Tie it to reliability, security, cost or release risk. Distinguish practice from production experience.

## Practice notes

Use these after the related labs. Prefer answers that connect implementation detail to operational outcomes.

### Containers

- When is a container the wrong isolation boundary compared with a virtual machine?
- How do you prove `scorecard:v1` is the artifact that reached the lab, using a tag versus a digest?
- What happens to data when a container is replaced and no named volume was attached?

### Kubernetes

- Walk through what happens when a pod is deleted, from desired state to a replacement with a new UID.
- How do readiness and liveness probes change user-visible failure?
- What is the difference between a stuck rollout and a cluster that is out of capacity?

### Azure

- Why does this lab reserve an AKS subnet and leave its NSG unattached? See [network design](../../architecture/network-design.md).
- How do you explain blast radius after comparing two subscription placements in Z01?
- What must be true before promoting a sandbox pattern into a landing zone? See [enterprise landing zone](../../architecture/enterprise-landing-zone.md).

### AWS

- How do temporary roles differ from long-lived access keys for a lab or pipeline?
- Why place workloads in private subnets, and which paths still reach the internet?
- When would you choose ECS on Fargate versus EKS versus AKS for ownership, cost and failure modes?

### Terraform, GitOps, and reliability

- What does remote state protect, and what does it not protect?
- How do you distinguish Terraform drift from an approved emergency change?
- Why should a production change flow through Git rather than a laptop apply?
- Which SLO would you put on the scorecard service, and which alert would page a human?

### Leadership

- How do you decide whether an incident needs a war room or a ticket?
- How do you report recovery: configuration restored, or customer path verified?
- What do you stop funding when a platform team is carrying unpaid reliability work?

## P08 record

Store dated notes in this folder. Do not include employer confidential information.

```markdown
## Architecture review · YYYY-MM-DD · Mira or Grok

- Service rebuilt from runbook: yes/no
- Five-minute review notes:
- Deployment risk answer:
- Outage response answer:
- AWS platform choice answer:
- Gaps to restudy:
- Next practice step:
```
