# Azure Intelligent Operations Platform

An Azure cloud engineering portfolio focused on infrastructure automation, operational governance, observability, continuous compliance, AIOps, and self-healing infrastructure.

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
