# Steve Marshall | Cloud operations training

Shared record for Mira (ChatGPT) and Grok (Cloud & GitOps Trainer). Read this file and the latest [session log](SESSION_LOG.md) entry before teaching. Tutor rules live in [AGENTS.md](../AGENTS.md).

**Progress:** 5 of 35 exercises complete (14%). Azure foundation A01–A05 is done. D01 is active.

## CURRENT POSITION / NEXT STEP

Resume here.

- Revision 002 · Updated 2026-12-29 · Last editor Grok (Cloud & GitOps Trainer)
- Last verified A05 · Live subnet drift check matched all five expectations.
- Active D01 · Docker preflight on Steve's personal Mac. No Docker output recorded yet.
- Next action · In Mac Terminal run the read-only block below. Check the server section of docker version and the active context before running a container.
- Environment · No active sandbox assumed. No cloud account required for D01. No pending changes known from this handoff. Confirm current state before writes.
- Blockers · None known. Docker, kubectl and AWS CLI availability still need checking.
- Next after D01 · D02. If the Mac cannot run Docker, use a disposable Docker lab and record the substitution.

```bash
sw_vers
uname -m
sysctl -n hw.memsize
if command -v docker >/dev/null; then
  docker context show
  docker version
else
  echo "Docker CLI missing"
fi
command -v kubectl || echo "kubectl missing"
command -v aws || echo "AWS CLI missing"
```

If the Docker client exists but the server is unavailable, open Docker Desktop and retry. If missing, check About This Mac and OS compatibility before selecting the [Mac installer](https://docs.docker.com/desktop/setup/install/mac-install/). Use a local engine. Stop if the context points to a remote host.

Steve's Mac previously reported `x86_64`. If `uname -m` prints `x86_64`, use the Intel Mac installer.

## How to keep this handoff current

This repository is the one current copy. Mira and Grok both read and update these files. Chat histories do not sync. If revisions diverge, compare the logs, preserve both sets of evidence and resolve conflicting states before continuing.

1. Read Resume here and the last [session log](SESSION_LOG.md) entry. Check for newer evidence from Steve. Resume the unfinished step. Never repeat an apply, deletion or deployment just because the chat changed.
2. Each checkbox describes the observable result required. Use [x] for demonstrated work and [ ] for everything outstanding. Keep partial work or a blocker in Resume here. Record a simulation as a simulation. Course completion alone does not demonstrate the lab.
3. After each verified result, tick its box, update the status table, append a session log entry and replace Resume here. Increment the revision, including when handing off partial work. Save before starting another lab. Grok commits the update to this repository. If Mira cannot edit the repository, she returns the exact replacement Resume here section, changed checkbox line, status row and new log entry for Steve or Grok to save.
4. Record the current working directory, branch or commit when relevant, target, last safe command, sanitized result, unresolved errors, resources still running, cleanup and exact next action. Never include secrets, raw state, access links, kubeconfig or personal identifiers from cloud output.
5. On "handoff" or a session ending, checkpoint immediately. If interrupted without a save, recover from the last revision and any newer terminal output. Check actual state before retrying.

Allowed status values: `Complete`, `In progress`, `Next`, `Pending`. Only one exercise should be `In progress` or `Next`.

## Outcomes and pace

Aim for 30 sessions of 90–120 minutes after the Azure foundation. Split sessions as needed. Spend about 25 minutes studying, 65 minutes operating and 10 minutes explaining a decision as a director. Use one small test service throughout. Start with nginx, then build a mock equipment scorecard page with a version and health endpoint. Use synthetic data in an isolated lab. Leave the live Prepared Living Labs site and its repository untouched.

## Status summary

| Phase | IDs | Complete | Active | Outstanding |
| --- | --- | ---: | --- | ---: |
| Azure foundation | A01–A05 | 5 | — | 0 |
| Containers | D01–D05 | 0 | D01 | 5 |
| Kubernetes operations | K01–K07 | 0 | — | 7 |
| Azure operations extension | Z01–Z03 | 0 | — | 3 |
| AWS | W01–W07 | 0 | — | 7 |
| Automation, reliability and interviews | P01–P08 | 0 | — | 8 |
| **Total** | **35** | **5** | **D01** | **30** |

## Exercise register

| ID | Status | Completed | Evidence |
| --- | --- | --- | --- |
| A01 | Complete | Prior lab session | [Lab 01](../README.md#lab-01--repair-a-missing-network-security-group-association) · [Network design](../architecture/network-design.md) |
| A02 | Complete | 2026-12-27 | [Lab 02 Mac deployment](../README.md#december-27-2026--mac-deployment-and-recovery) · [Terraform guide](../terraform/README.md) |
| A03 | Complete | 2026-12-27 | [Shared state runbook](../runbooks/shared-state.md) |
| A04 | Complete | 2026-12-28 | [Fresh sandbox rebuild](../README.md#lab-02--fresh-sandbox-rebuild) · [Beginner runbook](../runbooks/new-environment.md) |
| A05 | Complete | 2026-12-28 | [Subnet drift exercise](../observability/drift.md) |
| D01 | In progress | — | No Docker output recorded yet |
| D02 | Pending | — | — |
| D03 | Pending | — | — |
| D04 | Pending | — | — |
| D05 | Pending | — | — |
| K01 | Pending | — | — |
| K02 | Pending | — | — |
| K03 | Pending | — | — |
| K04 | Pending | — | — |
| K05 | Pending | — | — |
| K06 | Pending | — | — |
| K07 | Pending | — | — |
| Z01 | Pending | — | — |
| Z02 | Pending | — | — |
| Z03 | Pending | — | — |
| W01 | Pending | — | — |
| W02 | Pending | — | — |
| W03 | Pending | — | — |
| W04 | Pending | — | — |
| W05 | Pending | — | — |
| W06 | Pending | — | — |
| W07 | Pending | — | — |
| P01 | Pending | — | — |
| P02 | Pending | — | — |
| P03 | Pending | — | — |
| P04 | Pending | — | — |
| P05 | Pending | — | — |
| P06 | Pending | — | — |
| P07 | Pending | — | — |
| P08 | Pending | — | — |

## Checklist

Each line is the observable result required.

### Prior work | Azure foundation

- [x] A01 · Built Azure networking and practiced repairing a missing subnet security group association. Prior lab session and Lab 01 cover this exercise.
- [x] A02 · Deployed the Terraform network on Mac. Verified five subnets, five NSGs, eight inbound rules and four associations.
- [x] A03 · Migrated network state to Azure Blob Storage and verified a second workstation produced a clean plan.
- [x] A04 · Rebuilt the standard 001 environment from a fresh Pluralsight sandbox in Cloud Shell through network verification.
- [x] A05 · Compared all five subnet associations in a live read-only drift check. The AKS subnet expected no NSG in this profile. This does not establish that an AKS cluster exists.

### Sessions 1–5 | Containers

Lab notes: [training/docker](docker/README.md)

- [ ] D01 · Confirm the local engine, run the official hello-world image with automatic cleanup and explain client, engine, image and container. Save the success line.
- [ ] D02 · Run nginx on 127.0.0.1:8080, fetch HTTP 200, locate the request in logs, stop it, confirm the request fails and remove the lab container.
- [ ] D03 · Build scorecard:v1 and v2 from a Dockerfile. Verify different responses and restore v1. Explain why a version tag and digest differ.
- [ ] D04 · Run a web service and a database with Compose. Verify internal DNS and that a synthetic row survives container recreation using a named volume. Keep database ports private.
- [ ] D05 · Diagnose a port conflict or bad startup command from logs and inspection. Rebuild from written instructions and document cleanup.

### Sessions 6–12 | Kubernetes operations

Lab notes: [training/kubernetes](kubernetes/README.md)

- [ ] K01 · Create a disposable local cluster or browser lab. Confirm context, nodes and a dedicated lab namespace. Explain control plane and worker responsibilities.
- [ ] K02 · Deploy three replicas from YAML. Delete one lab pod and observe a replacement with a new UID. Explain desired state.
- [ ] K03 · Expose a ClusterIP Service and test it from inside the cluster. Break and repair a selector. Verify endpoints and explain the external ingress path.
- [ ] K04 · Load a ConfigMap and a dummy Secret. Mount a persistent volume and demonstrate a test file surviving pod replacement. Keep sensitive values out of Git.
- [ ] K05 · Add readiness and liveness probes plus resource requests and limits. Cause a readiness failure, observe endpoint removal and restore service.
- [ ] K06 · Roll out a nonexistent image tag. Diagnose ImagePullBackOff using events, undo the rollout and verify all replicas and HTTP responses recover.
- [ ] K07 · Enable metrics if supported, generate bounded local load, observe horizontal scaling and recovery. If metrics are unavailable, document manual scaling separately and leave automated scaling open.

### Sessions 13–15 | Azure operations extension

Lab notes: [training/azure](azure/README.md)

- [ ] Z01 · Use the repo governance exercise to compare two subscription placements. Run an allowed and a denied access test in the provided test environment. Explain blast radius.
- [ ] Z02 · Run the offline drift exercise, triage a missing association and verify the repair. Correlate one activity event with actor, scope and time using sanitized output.
- [ ] Z03 · If permitted, deploy the same service to AKS in a temporary sandbox. Verify connectivity, identity, logs and cleanup. Record sandbox restrictions and keep live AKS open if unavailable.

### Sessions 16–22 | AWS

Lab notes: [training/aws](aws/README.md)

- [ ] W01 · Check Pluralsight AWS sandbox availability, region, expiry and restrictions. Verify caller identity privately. Explain temporary roles and least privilege. Record only a sanitized environment label.
- [ ] W02 · Sketch and create a VPC with two availability zones and public and private subnets. Verify routing and security groups. Explain which paths reach the internet and why.
- [ ] W03 · Launch a sandbox compute instance with a restricted role. Test one allowed and one denied action against lab storage. Verify the evidence and terminate the instance.
- [ ] W04 · Configure a lab load balancer and auto scaling group. Observe healthy targets, replace one instance and confirm recovery. Remove the resources.
- [ ] W05 · Push the test image to private ECR. Verify its digest and pull it back. Explain registry permissions and image retention.
- [ ] W06 · Run the image on ECS with Fargate. Check task status and CloudWatch logs. Recover from a bad task revision and verify service health.
- [ ] W07 · Deploy the same workload to sandbox EKS if supported. Verify nodes, rollout, service response and teardown. Compare ECS, EKS and AKS for ownership, cost and failure modes.

### Sessions 23–30 | Automation, reliability and interviews

Lab notes: [training/gitops](gitops/README.md) · [interview preparation](interview-preparation/README.md)

- [ ] P01 · Recreate the AWS network in Terraform using a reusable module and separate lab state. Review plan, apply in sandbox, verify a clean second plan and clean up.
- [ ] P02 · Build a GitHub Actions workflow in an isolated practice repo. Demonstrate failed and successful validation. Explain approval gates and short-lived cloud authentication.
- [ ] P03 · Package the service with Helm. Render and lint the chart, install two versions and roll back. Verify the response after each step.
- [ ] P04 · Sync a test namespace with Argo CD. Introduce harmless drift and observe reconciliation. Revert a bad Git change and verify recovery.
- [ ] P05 · Scrape application metrics with Prometheus and graph request rate, errors and latency in Grafana. Define a measurable availability SLO and calculate its error budget.
- [ ] P06 · Trigger an alert with controlled errors. Measure detection and recovery time. Write a short incident review covering customer impact, evidence, owner and preventive action.
- [ ] P07 · Restore synthetic data from backup into a separate target. Measure recovery time and data loss against stated objectives. Estimate monthly cost and identify the largest cost driver.
- [ ] P08 · Rebuild the service from the runbook. Present a five-minute architecture review and answer three interview questions about deployment risk, outage response and AWS platform choice. Record gaps and repeat weak sections.

## Operating rules and study links

Use Pluralsight and A Cloud Guru for guided practice. Prefer local labs and temporary sandboxes. Verify the target and remaining time each session. Save manifests and runbooks outside expiring environments. Recreate prerequisites from saved code when needed. Use a personal paid account only with Steve's explicit approval and a cleanup plan. Check dependencies before teardown and verify cleanup. Do not publish, push or modify shared infrastructure without authorization.

| Topic | Starting point |
| --- | --- |
| Azure evidence | [Project README](../README.md) · [Rebuild](../runbooks/new-environment.md) · [Drift](../observability/drift.md) |
| Docker | [Docker Deep Dive](https://www.pluralsight.com/courses/docker-deep-dive-update) · [Docker workshop](https://docs.docker.com/get-started/workshop/) |
| Kubernetes | [Kubectl lab](https://www.pluralsight.com/labs/aws/managing-kubernetes-with-kubectl) · [Kubernetes Basics](https://kubernetes.io/docs/tutorials/kubernetes-basics/) · [Browser playground](https://killercoda.com/playgrounds/scenario/kubernetes) |
| AWS | [Sandbox restrictions](https://help.pluralsight.com/hc/en-us/articles/24425443133076-AWS-cloud-sandbox) · [Fargate tutorial](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/getting-started-fargate.html) |
| Platform tools | Search Pluralsight for Terraform on AWS, GitHub Actions, Helm, Argo CD, Prometheus and Grafana. Use the module matching the current exercise. |

## Handoff

| Tutor | Role |
| --- | --- |
| Mira (ChatGPT) | Hands-on instructor and interview coach. Reads this repository. If she cannot commit, she returns the exact tracker and log updates for Steve or Grok to save. |
| Grok (Cloud & GitOps Trainer) | Hands-on instructor and interview coach. Reads this repository and can commit tracker, session log and lab-note updates directly. |

There is no third tutor. Earlier downloadable copies of `Cloud_Training_Tracker.md` are historical. After this migration, the files in this repository replace passing those downloads between chats.

Session history lives in [SESSION_LOG.md](SESSION_LOG.md). The original Mira revision 001 row is preserved there.
