# Azure Intelligent Operations Platform

**[Start here · Build your first Azure network in a browser](runbooks/new-environment.md)**

This project explores how cloud teams can prevent configuration errors, detect drift and verify repairs. The two exercises are independent. New users can start with Lab 02.

| I want to… | Open |
| --- | --- |
| Set up Pluralsight, open Cloud Shell and deploy from scratch | [Beginner runbook](runbooks/new-environment.md) |
| Create storage first, migrate local state or connect another Mac | [Shared Terraform state](runbooks/shared-state.md) |
| Understand the five subnets and eight security rules | [Network design](architecture/network-design.md) |
| Look up a tag, naming convention or review requirement | [Operating standards](standards/operations.md) |
| Understand the Terraform files and automated tests | [Lab 02 guide](terraform/README.md) |
| Recover after a terminal disconnect or sandbox expiration | [Recovery guide](runbooks/new-environment.md#recovery) |

**Lab 02 results.** The Terraform run created 23 managed objects and a second plan found no differences. The Azure CLI network remained separate. A manual migration to Blob Storage preserved all 23 objects and a Mac plan found no changes. A fresh sandbox now starts with a separate storage deployment. The instructions below cover the earlier Bash exercise only.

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

## Scope

This is a manually triggered exercise. The network must already exist. The included rule creation helper is defined but never invoked. Continuous monitoring, application connectivity tests, policy enforcement, and AI-assisted diagnosis are future work.
