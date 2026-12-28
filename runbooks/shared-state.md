# Shared Terraform state in Azure

Terraform reads its backend before it can create network resources. A [separate Terraform configuration](../bootstrap/main.tf) creates storage first. Its local state tracks two objects. The Azure blob tracks the 23 network objects. Destroying the network leaves storage available.

## Choose one path

Check [deployment profiles](deployment-profiles.md) first. A new start selects 001. Existing 002 worktrees use the original backend key without migration.

Use Azure Cloud Shell **Bash** and follow [steps 1–4](new-environment.md#1-start-a-sandbox) for the sandbox login, tools and clone. Run the commands below inside the repository's `terraform` directory. For reconnecting, expect to see the selected network during the inventory check. Use only the assigned playground subscription and group.

| Starting point | Action |
| --- | --- |
| New sandbox, including after expiration | Run `bash start-sandbox.sh` once. Follow [plan review and network deployment](new-environment.md#5-preview-the-changes). |
| Network already in Blob Storage | [Connect](#connect-another-computer) without creating storage or migrating again. |
| Same checkout already connected | Run `bash shared-state.sh verify`. |
| Completed network with local state only | [Migrate once](#migrate-existing-local-state) from the original directory. |

## Fresh deployment sequence

The start script runs the following commands in order. Use them individually only for troubleshooting.

~~~bash
test -f deployment.json || cp profiles/standard.json deployment.json
bash shared-state.sh bootstrap
bash shared-state.sh fresh
bash plan.sh
~~~

1. Bootstrap checks the training subscription and single assigned group, initializes the locked AzureRM provider, validates and runs mock tests. Review the interactive two-resource plan. A name derived from the resource group ID stays stable across retries. Storage uses the ten standard tags, HTTPS, TLS 1.2 minimum, disabled shared keys and anonymous blob access, versioning and seven days of blob and container soft delete. The container is private. No role assignments are created.
2. Fresh initialization checks for an empty destination and absent network. It copies the [backend template](../terraform/backend.tf.example) to ignored `backend.tf` and supplies account, group, container and key to `terraform init -reconfigure`. Azure CLI sign-in supplies the identity. Azure Blob leases provide locking.
3. The network plan is saved as `lab.tfplan`. Review all 23 additions before running `terraform apply lab.tfplan`. Then run `bash shared-state.sh verify`. Expect a nonempty blob and no changes.

## Save the bootstrap state

From the network folder run `realpath ../bootstrap/terraform.tfstate` in Cloud Shell. Use **Manage files → Download** with that path. Save it privately in encrypted storage identified by sandbox and date. This file can contain credentials. Keep it out of Git. Only one operator should manage bootstrap. A second workstation needs only the storage name to use the network. The bootstrap configuration protects both resources from Terraform destroy while those blocks remain present. Sandbox expiration still deletes them.

## Connect another computer

Use a clean checkout of the same branch. On a Mac open Terminal. Check `git --version`, `terraform version`, `az version` and `jq --version`. Install missing tools using [Git](https://git-scm.com/download/mac), [Terraform](https://developer.hashicorp.com/terraform/install), [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli-macos) and [jq](https://jqlang.org/download/), or use Cloud Shell. Sign in with `az login --use-device-code` using the temporary training identity in a private browser. Confirm the active account with `az account show --output table`. Never share device codes.

If you already cloned the project, open its terraform directory. Otherwise use the [clone commands](new-environment.md#4-download-the-code). Restore the [original profile](deployment-profiles.md#reconnect-or-recover) before connecting. List the storage accounts, then replace ACCOUNT in the second command with the original storage name. The account can be the one created manually in the earlier lab.

~~~bash
az storage account list --query '[].{Name:name,Group:resourceGroup}' -o table
bash shared-state.sh connect ACCOUNT
~~~

Connect requires the existing network and nonempty blob at the selected key in `tfstate`. It initializes without migration, checks the VNet ID and managed count, displays blob metadata and runs a plan. Exit 0 means no changes, 1 indicates an error and 2 means review the proposed changes. No network changes are applied. A second computer never runs bootstrap or migration for this deployment.

## Migrate existing local state

Pause all other writers. Stay in the original network directory. Confirm `terraform state list` shows 23 managed objects and the group lookup. If no storage exists, run `bash shared-state.sh bootstrap` and save its state. Otherwise use an empty, approved lab container in the same group. Replace ACCOUNT with the storage name.

~~~bash
bash shared-state.sh migrate ACCOUNT
~~~

The script checks the source and destination, creates a private backup under your home folder and uses `terraform init -migrate-state`. Download the backup before confirming. Type `yes` only when Terraform offers to copy local state to an empty Azure backend. Stop if the prompt differs. Verify the final plan shows no changes. Keep the original backup private.

## Recovery

### Cloud Shell Blob login

A successful resource group lookup does not establish Blob access. If AzureRM reports an unsupported MSI token audience while reading static website properties, keep the original Cloud Shell session, worktree, deployment profile and bootstrap state. This is an authentication failure during a storage property read. Do not enable static website hosting or shared keys.

1. In the original network directory, run the following commands one at a time. Complete [interactive device login](https://learn.microsoft.com/en-us/azure/cloud-shell/faq-troubleshooting) in a private browser with the **current training identity**. Do not share the code. If login fails or the sandbox has expired, stop. Check the timer and contact the lab provider if interactive access is restricted.

~~~bash
az login --use-device-code
~~~

~~~bash
az account show --query '{Subscription:name,Status:state}' -o table
az group list --query '[].name' -o tsv
~~~

2. Confirm the subscription and exact group match the failed attempt. Stop on a mismatch. Inspect the current worktree without creating or importing anything.

~~~bash
bash shared-state.sh inspect
~~~

The helper derives the expected account name, looks up its provisioning status, lists local bootstrap resource names and status, and tests the endpoint-specific token without displaying it. For a successfully provisioned account it also checks container existence. Token acquisition alone cannot establish permission to create a container.

| Observation | Next step |
| --- | --- |
| Login or container lookup fails | Resolve the identity or access issue first. Keep the original state. |
| No account listed and no local objects | Confirm the account really is absent in the portal and the sandbox is unchanged. If the preflight stopped before apply, resume step 5. |
| Account succeeded and is tracked with the same name | Save a private copy of any bootstrap state. Review a bootstrap plan as shown below. |
| Matching account shows `[tainted]` after the Blob login failure | Follow [the tainted account checks](#check-a-tainted-storage-account) before proceeding. |
| Account exists but is untracked or has a different name | Stop and reconcile ownership, state and provisioning health before retrying. Do not remove state, untaint, delete, or import automatically. |
| Provisioning is in progress or failed | Check the portal activity log and wait for a terminal status before deciding how to recover. |

3. Only for matching, healthy, tracked storage in the original initialized bootstrap directory, preview from the network folder.

~~~bash
source ./sandbox.sh &&
terraform -chdir=../bootstrap plan -input=false -lock-timeout=30s
~~~

If only the private container is missing, expect one container addition. Stop on account creation, replacement, deletion or unreviewed changes. For a reviewed container addition, run `bash shared-state.sh bootstrap` and check the interactive plan again. After a successful container creation, repeat the bootstrap plan above and expect no changes. Run `bash shared-state.sh inspect` again and [resume step 5](new-environment.md#save-the-missing-network-plan-after-storage-recovery). For existing remote state use the connection instructions instead.

### Check a tainted storage account

Use this procedure only for the interrupted step 5 storage creation after fixing Blob authentication. A taint means Terraform could not verify completion. Clearing it changes local state without repairing Azure. Verify the account first. Stop for a different failure, missing state, unexpected resources or an account you cannot identify.

From the original `terraform` folder, compare the selected group and account name from `inspect` with the original plan. If the group variable is missing, repeat the selection block in [step 3](new-environment.md#3-select-the-target) and confirm the original group. Paste the **account name only** when prompted.

~~~bash
read -r -p "Bootstrap account name: " SA
az storage account show --resource-group "$TF_VAR_resource_group_name" --name "$SA" \
  --query '{id:id,status:provisioningState,region:location,kind:kind,sku:sku.name,https:enableHttpsTrafficOnly,tls:minimumTlsVersion,public:allowBlobPublicAccess,keys:allowSharedKeyAccess,tags:tags}' -o json &&
az storage account blob-service-properties show --resource-group "$TF_VAR_resource_group_name" --account-name "$SA" \
  --query '{versioning:isVersioningEnabled,blobs:deleteRetentionPolicy,containers:containerDeleteRetentionPolicy}' -o json
~~~

Expect `Succeeded` and **all** [storage approval settings](new-environment.md#storage-approval), including both enabled seven-day retention policies. Stop on any mismatch. Check that the local state ID matches the Azure ID and back up the file before changing it.

~~~bash
(
  set -eu
  umask 077
  id=$(az storage account show -g "$TF_VAR_resource_group_name" -n "$SA" --query id -o tsv)
  cd ../bootstrap
  jq -e --arg id "$id" '
    [.resources[] | select(.mode=="managed") | . as $r | .instances[] |
      {type:$r.type,name:$r.name,status:.status,id:.attributes.id}] ==
    [{type:"azurerm_storage_account",name:"state",status:"tainted",id:$id}]
  ' terraform.tfstate >/dev/null
  backup=$(mktemp "$HOME/bootstrap-state-backup.XXXXXXXX")
  cp terraform.tfstate "$backup"
  echo "Verified one tainted account. Private backup: $backup"
)
~~~

**Stop unless the backup confirmation appears.** The parentheses keep your terminal in the network folder. In ephemeral Cloud Shell, download that backup privately before proceeding. With the same sandbox selected and no other Terraform operation running, clear only the verified marker and preview the result.

~~~bash
terraform -chdir=../bootstrap untaint azurerm_storage_account.state &&
terraform -chdir=../bootstrap plan -input=false -lock-timeout=30s
~~~

Expect **1 to add, 0 to change, 0 to destroy**. The only addition must be the private `tfstate` container under that exact account. Stop on any other result. Run `bash shared-state.sh bootstrap` from the network folder. It generates a new interactive plan. Approve only the same container addition. Then check both results.

~~~bash
terraform -chdir=../bootstrap plan -input=false -lock-timeout=30s &&
bash shared-state.sh inspect
~~~

Expect no changes, both objects tracked and container existence confirmed. [Finish step 5 by saving the network plan before step 6](new-environment.md#save-the-missing-network-plan-after-storage-recovery). Keep state, credentials and saved plans out of Git.

### Storage succeeded but the initial network plan stopped

If the log shows two storage additions, successful AzureRM initialization and then `STOP: Missing state or network`, keep the worktree and bootstrap state. The old check could mistake a serialized empty Terraform state for an existing deployment. Blob size alone cannot establish what is deployed.

From the initialized network folder, confirm the original sandbox and check for existing lab resources. For a detached worktree with a clean Git status, fetch the reviewed lab branch and fast-forward only. Stop on errors or unexpected changes.

~~~bash
git status
az group list --query '[].name' -o table
az resource list --query "[?type=='Microsoft.Network/virtualNetworks' || type=='Microsoft.Network/networkSecurityGroups'].name" -o table
~~~

Only for the same new sandbox with no network resources, resume at planning.

~~~bash
git fetch origin lab/terraform-network &&
git merge --ff-only FETCH_HEAD &&
terraform init -input=false -lockfile=readonly &&
bash plan.sh
~~~

The helper checks the cached backend and, for a nonzero blob without a VNet, requires a readable empty Terraform state with no resources or outputs. It does not print state contents. If verification fails, preserve the state and investigate. Never delete a blob to make the check pass. Review the saved plan for **23 to add, 0 to change, 0 to destroy** before following [step 6](new-environment.md#6-create-the-network).

### Other recovery cases

- After storage creation, if initialization failed, inspect the account, container and blob first. For an empty destination without the selected network, use `bash shared-state.sh fresh ACCOUNT` then `bash plan.sh`. For an initialized checkout before the network apply, retry `bash plan.sh`. Never apply an old plan after a failure.
- For access errors check the account and group. The identity needs storage management permissions for bootstrap and blob data access for state, typically Storage Blob Data Contributor. Stop if the sandbox restricts these. Do not switch to account keys.
- For a busy lease, wait for the other writer. For partial deployments, mismatched IDs, missing state or a different cached backend, inspect the original directory and Azure blob versions before any further writes. Do not overwrite, force unlock or initialize a second empty deployment.
- If bootstrap state is lost, recover its private copy before managing storage again. Existing network state can still be connected independently. For a replacement sandbox use a fresh checkout and start from step 1. Never restore a previous sandbox's state to a new group.

[Azure backend reference](https://developer.hashicorp.com/terraform/language/backend/azurerm) · [Terraform initialization](https://developer.hashicorp.com/terraform/cli/commands/init)
