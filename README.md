# Azure Intelligent Operations Platform

**[Start here · Build your first Azure network in a browser](runbooks/new-environment.md)**

This project explores how cloud teams can prevent configuration errors, detect drift and verify repairs. The exercises can be run independently. New users can start with Lab 02.

| I want to… | Open |
| --- | --- |
| Prioritize findings and compare sandbox and production scenarios | [Severity and response guide](observability/README.md#prioritize-the-findings) |
| Detect a missing subnet security group and practice recovery without Azure writes | [Subnet drift exercise](observability/drift.md) |
| Rehearse approved NSG recovery in a disposable sandbox | [Recovery runbook](runbooks/nsg-recovery.md) · [Safety design](architecture/nsg-recovery.md) |
| Read a short Azure activity summary, inspect timelines or export JSON | [Activity Log exercise](observability/README.md) |
| Review environment-specific access and negative tests | [Permission matrix](architecture/identity-and-access.md) · [Terraform exercise](governance/README.md#test-environment-isolation) |
| Compare two subscription placements without Azure | [Lab 03 · Management groups](governance/README.md) |
| Review the proposed multi-product Azure architecture | [Enterprise landing zone](architecture/enterprise-landing-zone.md) |
| Assess a new SaaS environment before provisioning | [Subscription onboarding](runbooks/subscription-onboarding.md) |
| Set up Pluralsight, open Cloud Shell and deploy from scratch | [Beginner runbook](runbooks/new-environment.md) |
| Create storage first, migrate local state or connect another Mac | [Shared Terraform state](runbooks/shared-state.md) |
| Choose names, region, tags and network range, or preserve an existing 002 deployment | [Deployment profiles](runbooks/deployment-profiles.md) |
| Understand the five subnets and eight security rules | [Network design](architecture/network-design.md) |
| Look up a tag, naming convention or review requirement | [Operating standards](standards/operations.md) |
| Understand the Terraform files and automated tests | [Lab 02 guide](terraform/README.md) |
| Recover after a terminal disconnect or sandbox expiration | [Recovery guide](runbooks/new-environment.md#recovery) |

[Release notes for v0.2.0](docs/release-v0.2.0.md) · [Walk through GitHub Actions](runbooks/github-actions.md) · [Automated validation](.github/workflows/validate.yml)

## Lab 02 · Fresh sandbox rebuild

### December 28, 2026 · Fresh install passed

The lab operator completed [steps 1–7](runbooks/new-environment.md) in Azure Cloud Shell (Bash) from a fresh Pluralsight sandbox using the standard 001 profile. The operator confirmed that the documented commands were sufficient, including storage setup, shared backend initialization and network deployment. The final network verification reported **no changes**.

This result covers one live run through verification. The timings below belong to the earlier Mac run.

### December 27, 2026 · Mac deployment and recovery

On December 27, 2026, Terraform created **25 managed objects** in a replacement Pluralsight sandbox from an Intel Mac. Two storage objects use separate bootstrap state. Azure Blob Storage holds the shared state for the 23 network objects. Both storage tests and both network tests passed.

| Recorded command | Elapsed | Observed result |
| --- | ---: | --- |
| `bash start-sandbox.sh` | 5m 22.10s | Created the account and private container, initialized AzureRM and stopped at the initial state check |
| `bash plan.sh` after [the state check fix](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/commit/2545d159ac6e9e9fda8d74f07e4adb424cf385f406dce3c0367d04c860168ff1) | 33.611s | Saved a plan for 23 additions with no changes or deletions |
| `terraform apply lab.tfplan` | 1m 07s | Created one VNet, five subnets, five NSGs, eight inbound rules and four associations |
| `bash shared-state.sh verify` | 32.655s | Read the 41,836-byte state blob and found no network changes |

The four commands totaled **7m 35.366s**, including time at the storage approval prompt. This excludes setup, troubleshooting and pauses between commands. The [recovery procedure](runbooks/shared-state.md#recovery) resumed at planning without recreating storage.

Terraform acquired and released the state lock during apply and verification. The final plan checked network configuration. Storage drift, simultaneous writers and application connectivity were outside this check.

In an earlier sandbox, a manual migration to Blob Storage preserved all 23 network objects and a second workstation reported no changes. The original CLI network remained separate.

### Profile compatibility check

At [ccba4e8](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/commit/ccba4e8c526dc9bdb2c945a0610543dfcd546638c0378b235724b9a537eb0172), the Mac passed 11 profile tests, the simulated backend suite, Terraform validation and two network tests. The live network plan refreshed all 23 managed objects using the existing `vnet-aiops-dev-eus-002` and `dev/network/terraform.tfstate`. Terraform reported no changes and released the lock. No apply was needed. This check covered the existing network. The December 28 Cloud Shell run covered the fresh 001 deployment.

## Lab 01 · Repair a missing network security group association

A subnet can exist without the network security group (NSG) its owner expects. This Bash script checks one lab subnet, applies the intended NSG only when the association is missing, and reads the configuration back from Azure.

| Observed state | Decision |
| --- | --- |
| Expected NSG already attached | Exit successfully without a write |
| No NSG attached | Attach the expected NSG once and verify its full resource ID |
| Another NSG attached | Stop for review and keep the existing association |
| Read, write, or verification failure | Return a nonzero exit code |

**Lab result.** In one Azure sandbox run, the function took 7 seconds from invocation through verified repair. The next invocation reported no action required. This measures configuration repair time. It does not establish average recovery time or prove that application traffic works.

## Reproduce the tests offline

From the repository root, use Linux or Azure Cloud Shell with Bash 4 or newer.

```bash
bash -n scripts/network-remediation.sh
bash tests/test-remediation.sh
```

The test harness substitutes a local Azure CLI stub. It needs no Azure account. See [recorded results](docs/offline-results.txt) and [release notes](docs/release-v0.1.0.md).

## Run in an isolated Azure lab

**The script modifies resources in the active subscription.** Check the selected account and use only a dedicated, empty test subnet. The script expects an existing virtual network, a subnet named `snet-remediation-test`, and an NSG named `nsg-remediation-test` in the same resource group. Confirm the NSG has the intended inbound deny rule before running. The script checks association identity only.

```bash
az account show --query '{Subscription:name,ID:id}' -o table
```

After confirming the subscription, set the two placeholders in Bash.

```bash
export RG='your-lab-resource-group'
export VNET='your-lab-virtual-network'
az network nsg rule list -g "$RG" --nsg-name nsg-remediation-test -o table
az network vnet subnet show -g "$RG" --vnet-name "$VNET" -n snet-remediation-test -o json
```

Review the subnet and rules before proceeding. Run only while no other process is modifying the subnet.

```bash
bash scripts/network-remediation.sh
```

Repeat once to check that the second run performs no update. An existing association with the expected NSG will yield two no-op runs. Keep the verified association in place until the lab is retired.

## Lab 01 scope

This is a manually triggered exercise. The network must already exist. The included rule creation helper is defined but never invoked. Continuous monitoring, application connectivity tests, policy enforcement, and AI-assisted diagnosis are future work.
