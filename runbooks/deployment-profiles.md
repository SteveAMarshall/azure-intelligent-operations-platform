# Choose a Terraform deployment profile

A profile describes one network in one training resource group. Its three-digit instance number is a stable identifier. It never increments on a retry. Use a separate worktree for each sandbox. Do not edit a deployed network's identity in place.

| Deployment | VNet | Application NSG | State blob in tfstate |
| --- | --- | --- | --- |
| [Original Terraform lab](../terraform/profiles/legacy.json) | `vnet-aiops-dev-eus-002` | `nsg-application-dev-eus-002` | `dev/network/terraform.tfstate` |
| [Fresh default](../terraform/profiles/standard.json) | `vnet-aiops-dev-eus-001` | `nsg-application-dev-eus-001` | `dev/aiops/eus/001/network/terraform.tfstate` |
| [QA example](../terraform/profiles/qa.json) | `vnet-transfer-qa-eus2-001` | `nsg-application-qa-eus2-001` | `qa/transfer/eus2/001/network/terraform.tfstate` |

The manual CLI exercise also used the first VNet name ending in 001 with a different address range. The new start script requires a clean group without VNets, NSGs or project storage. Use a separate sandbox for the CLI lab. Never run the CLI remediation script against the Terraform network.

## Existing Terraform 002

Stay in the initialized network directory for the active sandbox. With no `deployment.json`, Terraform and the helper scripts retain the legacy profile. Keep the original backend configuration, cache and state. Skip the fresh-start script. Do not migrate state.

After updating the checkout, install the local settings module in both roots. The network command reuses its cached backend. Stop if asked for new backend details or a state copy.

~~~bash
terraform -chdir=../bootstrap init -backend=false -lockfile=readonly &&
terraform -chdir=../bootstrap validate &&
terraform -chdir=../bootstrap test &&
terraform init -input=false -lockfile=readonly &&
terraform validate &&
terraform test &&
bash shared-state.sh verify
~~~

Expect two storage tests and two network tests to pass. Check the printed target against the first row and expect **No changes** in the network plan. This verifies the network only. Stop on any replacement, unexpected change or missing backend. If the sandbox expired, start over in a clean directory.

## Fresh sandbox

Follow [the beginner runbook](new-environment.md). Running `bash start-sandbox.sh` copies the standard profile to ignored `terraform/deployment.json` if absent, before creating storage. This file is local to your worktree. Both Terraform roots read it. The original deterministic storage account name is still derived from the assigned group ID and the container remains private.

For the QA example only, run these commands in a new, empty sandbox checkout from its terraform folder **before** starting. Confirm the region is available and review the printed target against the table.

~~~bash
test ! -e deployment.json && cp profiles/qa.json deployment.json &&
bash profile.sh
~~~

Then run `bash start-sandbox.sh`. Expect East US 2, the QA names and 10.30.0.0/16 in the network plan. The resource counts are unchanged.

## Reconnect or recover

Match the original profile exactly before connecting another workstation. For a fresh-default deployment, run `test ! -e deployment.json && cp profiles/standard.json deployment.json` in a new checkout. Substitute the reviewed QA or custom profile as appropriate. For the original 002, leave the file absent. Run `bash profile.sh` to check the VNet and key before [connecting](shared-state.md#connect-another-computer). If they differ, stop. Never create another state file to resolve an access or identity error.

## Create a reusable profile

Copy an example under `terraform/profiles/` and review it in Git. Record the chosen profile and commit with each deployment. Copy the reviewed file to `terraform/deployment.json` before starting an empty sandbox. Never store credentials or subscription identifiers in a profile.

| Field | Rule |
| --- | --- |
| application | 2–20 lowercase letters or digits, starting with a letter. Used in VNet names and new state keys. |
| environment | dev, qa or prod. Labels only. The script still requires the training subscription and group. |
| region | eastus, eastus2 or southcentralus. The [catalog](../terraform/settings/catalog.json) derives the short code and environment label. |
| instance_number | Quoted string from 001 to 999. The profile selects it explicitly. |
| address_space | Canonical 10.x.0.0/16 excluding 10.10.0.0/16. Review overlap before connecting networks. Subnets and allow rules follow this range. |
| tags | Application display name, Owner, CostCenter and BusinessUnit. Environment follows the environment code. The remaining five values use the [training baseline](../terraform/tags.json). |

NSGs use purpose, environment, region code and instance. Keep one workload per training group. Subnet names stay scoped to their VNet. This lab does not allocate enterprise addresses or create production subscriptions.

## Check without Azure

From the terraform directory run the settings tests and simulated Azure CLI checks.

~~~bash
terraform -chdir=settings test &&
bash tests/shared-state.sh
~~~

Expect 11 settings tests to pass and the final shell success line. The shell suite deliberately exercises invalid configurations. Neither check provisions resources.
