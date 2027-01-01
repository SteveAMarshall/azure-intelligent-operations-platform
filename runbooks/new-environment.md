# Build your first Azure network with Terraform

**Start here if you have never used Azure, Git or a terminal.** You need a browser, an internet connection and a Pluralsight account with Azure Cloud Sandbox access. Use the temporary training account throughout. No laptop installation, personal Azure subscription, GitHub login or credit card is required.

You will create an empty network in East US, check what Azure built and learn how to remove it. No server, database or Kubernetes cluster will be deployed. The shared setup first creates a storage account and private container. Stop at the first approval prompt to avoid creating anything.

**This walkthrough assumes a fresh install.** Start with the resource group supplied by the sandbox, a new working directory, and no project storage, backend configuration, Terraform state or saved plan. Steps 1–6 include creating everything the network needs. Never delete an earlier deployment or its files to make a sandbox look empty.

**Where to run the lab**

- **Step 1** — Use your browser to open Pluralsight and the Azure portal.
- **Steps 2–8** — Enter every command in **Azure Cloud Shell (Bash)** inside the Azure portal. Keep that session open. Even on a Mac with an existing copy of this repository, you can complete the entire walkthrough in the browser.

## Choose the right starting point

| Your situation | Start here |
| --- | --- |
| First visit or your previous sandbox expired | [1. Start a sandbox](#1-start-a-sandbox) |
| Fresh sandbox, and you have completed the walkthrough once | [Fast path](#fast-path-build-the-lab-with-one-command) |
| Azure portal already open for a fresh sandbox | [2. Open Bash](#2-open-bash) |
| You already built the Terraform network in this session | Keep the original terminal and directory. [7. Verify the result](#7-verify-the-result) |
| You already have storage or want to move local state | [Shared state guide](shared-state.md) |
| You lost the terminal, or the Terraform network exists without its state file | [Recovery](#recovery) |
| You have an employer or personal subscription | Stop. See [Working outside the training sandbox](../standards/operations.md#working-outside-the-training-sandbox). |

**Two clocks matter.** Pluralsight normally deletes the sandbox after four hours. The timer in your account is authoritative. Azure Cloud Shell can lose its temporary files sooner if it restarts or disconnects. Closing the terminal does not delete the network. Keep the same shell open through cleanup. If time is short, finish at the plan review.

## Fast path: build the lab with one command

**Azure Cloud Shell (Bash) · Fresh sandbox only**

Use this after you have completed the walkthrough once and understand each stage. `sandbox-up.sh` runs steps 3–7 for you. It replaces the two manual plan reviews with automatic checks: the storage plan must be exactly 2 creates, and the network plan exactly 23 creates, all in the assigned sandbox group. Otherwise the script stops before applying. It refuses to run if the sandbox already has lab storage, a network or state.

1. Complete [step 1](#1-start-a-sandbox), then open Bash as described in [step 2](#2-open-bash).
2. Sign in for Blob Storage and confirm the subscription. Keep the device code private.

~~~bash
az login --use-device-code
az account show --query '{Subscription:name,State:state}' -o table
~~~

3. Download the code:

~~~bash
cd "$HOME" &&
git clone --branch main --single-branch https://github.com/SteveAMarshall/azure-intelligent-operations-platform.git aiops-terraform-lab &&
cd aiops-terraform-lab/terraform
~~~

4. Build and verify the lab. A private copy of the output is saved to `~/sandbox-up.log`.

~~~bash
time bash sandbox-up.sh 2>&1 | tee ~/sandbox-up.log; echo "exit code: ${PIPESTATUS[0]}"
~~~
The script now also creates the AKS training cluster (stage 6/6): `aks-aiops-dev-eus-001`, 1 node, Standard_D2s_v3, no zones, Free tier, the only settings the sandbox policy allows. It saves the credentials to kubectl's default file `~/.kube/config`, so no export is needed, and creates the `reliability-lab` namespace. Allow about 10 extra minutes. To build only the network, run `bash sandbox-up.sh --no-aks`. You can add the cluster later with `bash aks-up.sh`. If you exported KUBECONFIG earlier in this shell, run `unset KUBECONFIG` first.

When it finishes, point kubectl at the cluster in your own shell:

~~~bash
source ./sandbox.sh
kubectl get nodes
~~~

Expect, in order, with no prompts: `Account-specific Blob token available`, `Plan summary: {"create":2}` and `PASS`, `Apply complete! Resources: 2 added`, `Saved the plan to: lab.tfplan`, `Plan summary: {"create":23}` and `PASS`, `Apply complete! Resources: 23 added`, `No changes. Your infrastructure matches the configuration.`, then `DONE: lab built and verified.` and `exit code: 0`. The full run takes about 4–5 minutes.

5. Load the selection into your own terminal before running anything else:

~~~bash
source ./sandbox.sh
source ./profile.sh
~~~

The script's selection exists only inside its own process. Without this step, the checks in [step 7](#7-verify-the-result) fail with an empty group name, and Terraform prompts for `var.resource_group_name`. If you see that prompt, press Ctrl+C. Do not type a value.

If the script prints `STOP`, `FAIL` or a nonzero exit code, nothing after that stage ran. Keep the shell and directory, read the first error, and use [Recovery](#recovery). Do not run the script again on the same sandbox.

Optionally confirm with [step 7](#7-verify-the-result). When finished, clean up with [step 8](#8-clean-up-when-finished).

## 1. Start a sandbox

**Browser · Pluralsight and Azure portal**

1. Sign in to [Pluralsight](https://app.pluralsight.com/). Open **Hands-on**, then **Hands-On Playground**. In **Cloud Sandboxes**, choose **Get Started** if shown.
2. On the **Azure Sandbox** card, choose **Open Sandbox**, then **Start Sandbox**. Wait for the sign-in details. Leave the timer tab open.
3. Open the supplied Azure link in a private browser window. Use **Use another account** if prompted. Copy the temporary username and password from Pluralsight into Microsoft’s sign-in form. Keep them out of chat, screenshots and GitHub.
4. In Azure, search for **Resource groups** in the top bar. Open the assigned group ending in `-playground-sandbox`. A resource group is the container for the lab. Note its name and subscription for comparison. Leave the group in place.

If your plan has no Azure sandbox, ask the plan administrator about access. Do not start a paid trial to follow these instructions.

## 2. Open Bash

**Azure portal · Cloud Shell (Bash)**

**Use the Azure portal in your browser. Leave Mac Terminal and the VS Code terminal closed for this walkthrough.**

Click the **Cloud Shell** terminal icon (`>_`) in the Azure portal’s top bar. Choose **Bash**. If asked about storage, select **No storage account required**, choose the subscription assigned in step 1 (the number can vary) and click **Apply**. This button starts the terminal. A later Terraform command creates the network.

Wait for a prompt ending in `$`. If it starts with `PS`, switch to Bash using the shell selector. Copy one code block at a time using GitHub’s copy button. Paste into the terminal, press Enter and wait for the prompt to return. Do not type the prompt itself. Stop on an error.

~~~bash
echo "$BASH_VERSION"
git --version
jq --version
az version
terraform version
~~~

### Sign in for Blob Storage

For this Cloud Shell walkthrough, sign in interactively before selecting the target. Cloud Shell can read resource groups while its default credentials cannot obtain the token Terraform needs for a specific Blob endpoint. This step follows [Microsoft’s guidance for unsupported MSI token audiences](https://learn.microsoft.com/en-us/azure/cloud-shell/faq-troubleshooting). If you already completed device login in this session for this sandbox, skip to the account checks.

~~~bash
az login --use-device-code
~~~

Open the Microsoft device login page shown by your own terminal in a private browser window. Enter the code there, use the temporary Pluralsight credentials and select the current lab subscription if prompted. Keep the code private. Return to the same Bash window. If sign-in is blocked, stop and contact the lab provider.

~~~bash
az account show --query '{Subscription:name,State:state}' -o table
az group list --query '[].{Group:name,Location:location}' -o table
~~~

**Check:** Bash prints a version. Git downloads the code, Azure CLI (`az`) talks to Azure, and Terraform builds the network. Use Terraform 1.7 or later in the 1.x series. The subscription name must start with `P` and one or more digits followed by `-Real Hands-On Labs`. Both `P6-Real Hands-On Labs` and `P8-Real Hands-On Labs` fit. Expect **Enabled** with exactly one matching playground group. Compare it to the portal. If anything differs, stop and see [Recovery](#recovery).

When you see the prompt again (for example, `cloud [ ~ ]$`), continue to [step 3](#3-select-the-target) in that same window.

## 3. Select the target

**Azure Cloud Shell (Bash) · Same session as step 2**

The pool number can change each time you start a sandbox. Never switch to a previous pool just to match an example. The name pattern is a preliminary check. Compare the subscription and exact resource group with the current portal assignment. This block reads the current subscription and group. It saves the selection in this Bash session so each Terraform command uses the same target. No IDs need to be typed. The checks prevent an old selection from carrying over if discovery fails.

~~~bash
select_training_group() {
  unset ARM_SUBSCRIPTION_ID TF_VAR_resource_group_name
  local subscription group selection name pattern='^P[0-9]+-Real Hands-On Labs$'
  selection=$(az account show --query '{name:name,state:state,id:id}' -o json) || return 1
  name=$(jq -er '.name' <<< "$selection") || return 1
  [[ "$name" =~ $pattern && $(jq -r '.state' <<< "$selection") == Enabled ]] || return 1
  subscription=$(jq -er '.id' <<< "$selection") || return 1
  [[ -n "$subscription" ]] || return 1
  group=$(az group list --subscription "$subscription" --query "[?ends_with(name, '-playground-sandbox')].name" -o tsv) || return 1
  [[ "$group" == *-playground-sandbox && "$group" != *$'\n'* ]] || return 1
  export ARM_SUBSCRIPTION_ID="$subscription"
  export TF_VAR_resource_group_name="$group"
  echo "Selected subscription: $name"
  echo "Selected group: $group"
}
select_training_group || echo "STOP: check the subscription and resource group."
~~~

If the check fails, [diagnose the subscription](#subscription-mismatch) before continuing. Continue only if **Selected group** matches the portal. Look for an earlier deployment.

~~~bash
az resource list -g "$TF_VAR_resource_group_name" --query "[?type=='Microsoft.Network/virtualNetworks' || type=='Microsoft.Network/networkSecurityGroups' || starts_with(name, 'staiopstf')].{Name:name,Type:type}" -o table
~~~

An empty result with no errors is expected for a fresh lab. If you see any matching resources, go to [Recovery](#recovery). Use a separate empty sandbox for this run. A fresh Terraform network now uses the same name as the original CLI network.

## 4. Download the code

**Azure Cloud Shell (Bash) · Same session as step 2**

### Cloud Shell or first clone

Git calls downloading a working copy **cloning**. The branch below contains the Terraform lab. The final command lists its files. Run this once in the same Bash session you used for step 3. The working copy will be in Cloud Shell.

~~~bash
cd "$HOME" &&
git clone --branch main --single-branch https://github.com/SteveAMarshall/azure-intelligent-operations-platform.git aiops-terraform-lab &&
cd aiops-terraform-lab/terraform &&
pwd && ls -a
~~~

The directory should end in `aiops-terraform-lab/terraform`. Find `main.tf` (the desired network), `versions.tf` (tool requirements), `.terraform.lock.hcl` (provider versions and checksums), `tests` and `plan.sh`. If cloning fails or the folder already exists, stop. Never delete a previous working folder to retry.

## 5. Preview the changes

**Azure Cloud Shell (Bash) · Same session · `~/aiops-terraform-lab/terraform`**

**Step 5 creates real storage and saves a network preview. Step 6 creates the network.** Run these commands from the repository’s `terraform` directory. If a previous attempt stopped, go straight to [Resume an interrupted step 5](#resume-an-interrupted-step-5).

### Start an empty sandbox

**Fresh sandbox only.** This walkthrough uses the standard [deployment profile](deployment-profiles.md). Leave `deployment.json` absent for the script to select 001. Existing 002 worktrees retain their original settings and must skip this step. Start with no storage account for this project and no existing Terraform network. Run the single command below once. It creates storage, connects the backend, tests the network configuration and writes `lab.tfplan`. You do not need to create a storage account in the portal or run any of the individual scripts yourself. For an existing deployment follow [shared state](shared-state.md) instead.

The script checks Blob authentication before it starts Terraform. If you see `STOP: Blob token unavailable` before Terraform starts, [recover the login](#blob-token-check-stopped-before-terraform). If Terraform already started creating storage, keep this shell open and follow [partial storage recovery](shared-state.md#cloud-shell-blob-login).

~~~bash
jq --version && time bash start-sandbox.sh
~~~

The first `Initializing the backend...` message comes from the bootstrap directory. Terraform uses a local file there, so Azure storage can start empty. The account-specific Blob token check verifies login before creation. It does not require an existing account. The network uses a separate Azure backend after storage is ready.

### Storage approval

Expect the selected subscription and group to match step 3. The selection may print more than once. Terraform initializes the locked AzureRM provider, validates the storage configuration and runs `storage` and `reject_other_groups`. Expect **Success! 2 passed, 0 failed.** These tests use a mock provider. The next prompt controls a real deployment.

~~~text
Plan: 2 to add, 0 to change, 0 to destroy.
~~~

Before typing `yes` at **Enter a value**, check all of the following.

| Plan item | Expected value |
| --- | --- |
| Only two additions | `azurerm_storage_account.state` and `azurerm_storage_container.state` |
| Account | Assigned group, East US, StorageV2, Standard, LRS. Name begins with `staiopstf` and ends with 14 generated hex characters. |
| Container | `tfstate` with private access |
| Access | HTTPS only, minimum TLS 1.2, shared keys and anonymous blob access disabled. The lab uses a public network endpoint with authentication. |
| Recovery | Blob versioning enabled, blob and container soft delete each set to 7 days |
| Tags | All [ten standard tags](../terraform/tags.json), including `ManagedBy = Terraform`. Extra group tags may also appear. |

Stop on an unexpected target, change, deletion or failed check. If all checks pass, type only `yes` at the Terraform prompt and press Enter. Entering `clear` or another command cancels approval. Wait for the shell prompt to return before running another command. Expect **Apply complete! Resources: 2 added, 0 changed, 0 destroyed.** Record the generated storage account name. Save a private copy of [bootstrap state](shared-state.md#save-the-bootstrap-state). The file is `../bootstrap/terraform.tfstate` relative to the network folder. Keep it in encrypted storage outside the repository.

### Automatic network preview

Stay in the same terminal. The script continues automatically. Expect Terraform to configure the `azurerm` backend using container `tfstate` and key `dev/aiops/eus/001/network/terraform.tfstate`. A fresh deployment should never ask to copy old state. Expect the network tests `network_baseline` and `reject_other_groups` to report **Success! 2 passed, 0 failed.** If any stage fails, stop and follow [recovery](shared-state.md#recovery).

The script **stops after saving the network plan**. There is no second approval prompt inside the script. Record the elapsed time printed at the end. It includes your storage review time and excludes the network apply in step 6.

| Stage | What to look for |
| --- | --- |
| init | Terraform installs the locked Azure provider, the software that talks to Azure. |
| fmt and validate | Formatting passes quietly and Terraform reports a valid configuration. |
| test | Two mock tests pass. They check the design and reject an invalid group name. |
| plan | Azure reads the existing group and Terraform writes a proposed change list to `lab.tfplan`. |

### Review the saved network plan

**Stop unless this run succeeded.** Expect `Saved the plan to: lab.tfplan`. Verify the file exists in this run’s network directory and read its contents. If it is missing, [resume the failed stage](#resume-an-interrupted-step-5). An older file alone cannot establish success.

~~~bash
ls -lh lab.tfplan && terraform show lab.tfplan
~~~

Look for **23 to add, 0 to change, 0 to destroy**. A plus sign means create. Check the actual names, group and address ranges as well as the count.

| Expected new objects | Count |
| --- | ---: |
| Virtual network `vnet-aiops-dev-eus-001`, East US, `10.20.0.0/16` | 1 |
| Subnets and network security groups (NSGs) | 5 + 5 |
| Inbound rules and subnet-to-NSG associations | 8 + 4 |

The existing group is read only. Only create resources in the assigned, previously empty group. Compare with the [network map](../architecture/network-design.md). If the plan shows changes, replacements or removals in a fresh lab, do not apply it.

**Ready for [step 6](#6-create-the-network)** when this run saved `lab.tfplan`, you reviewed the correct sandbox and all 23 additions, and there are no changes or deletions.

## 6. Create the network

**Azure Cloud Shell (Bash) · Same session · `~/aiops-terraform-lab/terraform`**

Run step 6 in the **`terraform` directory** of the checkout used in step 5. If you are in its `bootstrap` directory, run `cd ../terraform` first. Confirm the path ends in `/terraform` and inspect the plan again.

~~~bash
pwd
terraform show lab.tfplan
~~~

If you see `no such file or directory` for `lab.tfplan` after storage recovery, [finish the network preview in step 5](#save-the-missing-network-plan-after-storage-recovery). `terraform show` and `terraform apply lab.tfplan` both need an existing file. Neither creates it. For other failures [resume at the failed stage](#resume-an-interrupted-step-5). Confirm this is the current sandbox’s plan with **23 to add, 0 to change, 0 to destroy**.

**This command makes real changes in the sandbox. A saved plan runs immediately without another confirmation.** Run it only after the checks above, in the same session and directory. If the sandbox changed, discard the old plan and start from step 1 in a fresh sandbox.

~~~bash
terraform apply lab.tfplan
~~~

Wait for **Apply complete! Resources: 23 added, 0 changed, 0 destroyed.** If interrupted, preserve this directory and use [Recovery](#recovery). Avoid running a second operation while the first is active.

## 7. Verify the result

**Azure Cloud Shell (Bash) · Same session · `~/aiops-terraform-lab/terraform`**

Use the original Terraform directory and shell. If the shell variables are missing but you still have the original state, repeat only the selection block in step 3 after confirming the same sandbox. Verify the group before continuing.

~~~bash
pwd
echo "$TF_VAR_resource_group_name"
terraform state list
~~~

Expect 23 managed entries plus a data lookup for the resource group. State is Terraform’s record of the Azure objects it owns. If missing, stop. Otherwise, verify the backend, expected network ID and resource count, then check for differences.

~~~bash
bash shared-state.sh verify
~~~

Expect a nonempty state blob and **No changes. Your infrastructure matches the configuration.** Independently check the Azure configuration.

~~~bash
source ./profile.sh
az network vnet show -g "$TF_VAR_resource_group_name" -n "$expected_vnet" --query '{Name:name,Status:provisioningState,ManagedBy:tags.ManagedBy,Tags:length(tags)}' -o table
az network vnet subnet list -g "$TF_VAR_resource_group_name" --vnet-name "$expected_vnet" --query '[].{Subnet:name,Range:addressPrefix,NSG:networkSecurityGroup.id}' -o table
~~~

Look for **Succeeded**, **Terraform**, ten tags and five subnets. Only `snet-aks` should have a blank NSG. In the portal, refresh the resource group, open the network printed by the profile script, then **Subnets**. Nested rules and associations do not appear as 23 separate top-level resources. This verifies configuration. No running application exists to test connectivity.

### Optional Azure Monitor exercise

Before cleanup, [inspect the last hour of network and storage activity](../observability/README.md) from this same Cloud Shell Bash session. The report only reads events. It does not deploy resources.

## 8. Clean up when finished

**Azure Cloud Shell (Bash) · Same session · `~/aiops-terraform-lab/terraform`**

Skip this section while you still need the lab. Use the same session, subscription, directory and state. Review the group name, state and proposed deletions first.

~~~bash
az account show --query name -o tsv
echo "$TF_VAR_resource_group_name"
terraform state list
terraform plan -destroy -out=cleanup.tfplan
~~~

After a complete, unchanged deployment, expect **0 to add, 0 to change, 23 to destroy**. Stop if anything is unfamiliar, the plan failed, or it includes the resource group or CLI network. Verify that no other workloads have been added to the lab network.

**Only when ready to remove this lab**, run the next command. It applies the saved deletions immediately.

~~~bash
terraform apply cleanup.tfplan
~~~

Expect **Destroy complete** or an apply summary showing 23 destroyed. Repeat the resource list command in step 3. It should return no matching rows. The assigned group, storage account and state container remain. They expire with the sandbox. End the Pluralsight sandbox only when finished with everything in it, including any separate CLI exercises.

### Fast cleanup: one command

**Azure Cloud Shell (Bash) · Same session · `~/aiops-terraform-lab/terraform`**

`sandbox-down.sh` deletes every AKS cluster in the sandbox group first, then plans the network deletion and applies it only if the plan removes exactly 23 resources in the sandbox group. It then checks that only the state storage account remains.

~~~bash
time bash sandbox-down.sh 2>&1 | tee ~/sandbox-down.log; echo "exit code: ${PIPESTATUS[0]}"
~~~

Expect `DONE: only the state storage account remains.` and exit code 0. If it stops, nothing after the failed stage has run. Read the message, fix the cause, and run it again.

## Optional Mac Terminal route

**Skip this section if you started in Cloud Shell.** This separate route is for running the entire lab locally with an existing clone. After step 1, substitute [Mac setup](#mac-setup) for step 2. Run [step 3](#3-select-the-target) locally, then substitute [Mac with an existing clone](#mac-with-an-existing-clone) for step 4. Keep using that same local Bash session for steps 5–8. The Cloud Shell labels in those steps apply to the browser walkthrough only.

### Mac setup

After step 1, open a new Terminal window. Check that all five tools print versions. See [tool installation links](shared-state.md#connect-another-computer) if needed. Use Bash for the following steps so the selection variables stay in the same shell.

~~~bash
bash
~~~

~~~bash
bash --version
terraform version
az version
jq --version
git --version
~~~

Sign in with the **new** sandbox identity using a private browser window. Keep the device code private. Select the training subscription if asked.

~~~bash
az login --use-device-code
~~~

~~~bash
az account show --output table
az group list --output table
az resource list --output table
~~~

Expect **P6-Real Hands-On Labs**, **Enabled**, one assigned playground group matching the portal and no project resources for a fresh lab. The subscription ID can stay the same across sessions. Check the new group name. Its location may differ from the East US deployment region. If authentication fails, check the sandbox timer before retrying. After expiration, start at step 1 and keep the old cache, state and plans separate.

### Mac with an existing clone

After step 3, check the original repository. Adjust the path if you keep it elsewhere.

~~~bash
cd ~/Projects/azure-intelligent-operations-platform &&
git status &&
git branch --show-current
~~~

Continue only on `main` with a clean working tree. A clean Git status can still hide ignored Terraform state and cached backend settings. Create a separate working directory for each sandbox. Change `aiops-sandbox-003` to an unused folder name for later runs.

~~~bash
git pull --ff-only origin main &&
git log -1 --oneline &&
LAB="$HOME/Projects/aiops-sandbox-003" &&
git worktree add --detach "$LAB" HEAD &&
cd "$LAB/terraform" &&
pwd && ls -la
~~~

Expect the latest reviewed commit, a detached checkout at the same commit and a path ending in the new folder’s `terraform` directory. Stop if you see an existing `.terraform/`, `backend.tf`, state file or saved plan. Keep `.terraform.lock.hcl` in place. Continue directly to [step 5](#5-preview-the-changes).

## Optional local editor

For reading and editing on a Mac, download [Visual Studio Code](https://code.visualstudio.com/download). Choose the Universal Mac build, open the download, and move the app to Applications. Open VS Code, press **Command + Shift + X**, search for [HashiCorp Terraform](https://marketplace.visualstudio.com/items?itemName=HashiCorp.terraform) and click **Install** on the HashiCorp extension.

To browse a copy without installing Git, open the [main branch](https://github.com/SteveAMarshall/azure-intelligent-operations-platform/tree/main), choose **Code → Download ZIP**, extract it, then choose **File → Open Folder** in VS Code and select the extracted directory. Open `terraform/main.tf`. The extension helps edit code. Local edits stay on the laptop. Continue running the lab in Cloud Shell using the reviewed GitHub branch.

## Recovery

### Blob token check stopped before Terraform

Use this path only when the script stopped at `STOP: Blob token unavailable` before any Terraform creation attempt. The printed bootstrap name is calculated locally. It does not prove the account exists.

1. Complete [interactive sign-in and account checks](#sign-in-for-blob-storage) in the current Cloud Shell session. Repeat [step 3](#3-select-the-target) to restore the session variables and verify the original group and empty project inventory.
2. Keep the existing clone and `deployment.json`. From the same `terraform` directory, run the read-only inspection.

~~~bash
bash shared-state.sh inspect
~~~

Expect the same target, `Azure account status: not listed`, `Local: no populated bootstrap state file` and `Account-specific Blob token available.` For this empty lab, [retry step 5](#start-an-empty-sandbox). The startup script will reuse its selected profile. If the login still fails, stop. If storage or state exists, use [storage recovery](shared-state.md#cloud-shell-blob-login).

### Subscription mismatch

If step 3 fails or step 5 says `unexpected subscription` or `Expected "P6-Real Hands-On Labs"`, stay in the same Cloud Shell session. The startup guard ran before Terraform. Check the active selection and available subscriptions without switching anything.

~~~bash
az account show --query '{Name:name,State:state}' -o json
az account list --query '[].{Name:name,Active:isDefault,State:state}' -o table
~~~

Compare the active name and subscription ID privately with the current sandbox resource group in the portal. If the portal confirms **P6-Real Hands-On Labs** and the CLI selected a different subscription, select only the confirmed lab ID with `az account set --subscription "<lab-subscription-id>"` after replacing the placeholder. Repeat [step 3](#3-select-the-target) and confirm the exact group before retrying step 5. Keep the current clone. If the sandbox itself uses another name, stop and report that name for review. Do not select an older lab or edit the guard to make the check pass.

### Resume an interrupted step 5

Keep the original terminal and working directory open. Do not run a second command while Terraform is working. If the script stopped, return to the same repository’s `terraform` directory. Run this read-only check.

~~~bash
pwd
bash shared-state.sh inspect
~~~

Check the exact group from step 3, the target VNet ending in `-001` and the standard key above. Stop if any differ. The inspection compares Azure storage with the local bootstrap file. It does not verify the network plan.

| What happened | Where to resume |
| --- | --- |
| Blob login failed | [Before Terraform started](#blob-token-check-stopped-before-terraform), check sign-in and inspect. [After creation began](shared-state.md#cloud-shell-blob-login), preserve state and check storage first. |
| Approval canceled before creation or the preflight failed | Only after fixing the cause and confirming no project resources, state files or backend configuration exist, [start again](#start-an-empty-sandbox). |
| Account exists but is tainted, untracked, mismatched or missing its container | Follow [storage recovery](shared-state.md#cloud-shell-blob-login). Do not rerun the fresh start or proceed to step 6. |
| Both storage resources are healthy but the network backend has never been initialized | [Save the missing network plan](#save-the-missing-network-plan-after-storage-recovery). |
| Azure backend initialization succeeded but network checks or planning failed | Resolve the first error. For the same initialized, empty network backend, run `bash plan.sh` alone and [review the new plan](#review-the-saved-network-plan). |
| Network or populated network state already exists, or initialization stopped midway | Stop and follow [shared state recovery](shared-state.md#recovery). |

### Save the missing network plan after storage recovery

**A successful bootstrap apply finishes storage only.** The interrupted startup script does not resume by itself. A bootstrap plan showing no changes tells you storage matches its configuration. Only `bash plan.sh` saves the network plan required by step 6.

If your prompt ends in `/bootstrap`, run `cd ../terraform` first. If it already ends in `/terraform`, stay there.

~~~bash
pwd && bash shared-state.sh inspect
~~~

Use this path only if the account reports `Succeeded`, both matching local resources show `[tracked]`, the Blob token is available and the `tfstate` container exists. Confirm the bootstrap plan reports no changes. Save the [current bootstrap state](shared-state.md#save-the-bootstrap-state). Confirm the original sandbox and standard 001 profile. Use this only before the first network deployment, with no existing network or populated network state.

The block below initializes the empty backend if needed, then runs the network checks and saves the preview. It stops on errors. The parentheses keep your terminal open if a command fails.

~~~bash
(
  set -e
  if [[ -e terraform.tfstate || -e lab.tfplan || ! -f deployment.json ]]; then
    echo "STOP: unexpected network state, saved plan or missing profile."
    exit 1
  elif [[ ! -e backend.tf && ! -e .terraform/terraform.tfstate ]]; then
    bash shared-state.sh fresh
  elif [[ -f backend.tf && -s .terraform/terraform.tfstate ]]; then
    echo "Backend files found. The planning script will verify the target."
  else
    echo "STOP: incomplete backend setup. Preserve the directory for review."
    exit 1
  fi
  bash plan.sh
  test -s lab.tfplan
  ls -lh lab.tfplan
)
~~~

If you see a stop message or an error, preserve the files and [review the backend](shared-state.md#recovery). Do not run `start-sandbox.sh` again. On success, look for **Saved the plan to: lab.tfplan** and a nonempty file listing. [Review all 23 additions](#review-the-saved-network-plan) before step 6.

### Other troubleshooting

| Symptom | What to do |
| --- | --- |
| A tool is missing or Bash syntax fails | Check that you opened Bash inside the Azure portal. If the managed shell lacks a required tool, contact Pluralsight support. Avoid restarting a shell that still holds state. |
| Wrong subscription, multiple groups, no group or access denied | Compare the account with the sandbox tab. Use the supplied private-window sign-in. Keep the checks intact. If the sandbox assignment differs, stop and review the restriction with the lab maintainer. |
| Git says the directory exists | Inspect it with `ls -la ~/aiops-terraform-lab/terraform`. Only reuse it for the same sandbox. If it contains the matching state, run `cd ~/aiops-terraform-lab/terraform` and return to step 7. |
| Provider download, validation or tests failed | Check internet access, the Terraform version and the first error. Fix the cause, then [resume at the failed stage](#resume-an-interrupted-step-5). Keep the committed lock file. |
| Apply stopped partway or the plan is stale | Keep the state. Check `terraform state list`, compare with Azure and create a fresh plan in the same directory. The remaining count may be smaller. Review every change before proceeding. |
| Terraform network exists but state is lost | If the blob survives, [connect to it](shared-state.md#connect-another-computer). If both copies are gone, stop. For a disposable lab, let the old sandbox expire and start fresh. If it must be preserved, have the owner recover state or import the existing resources before applying. |
| Sandbox expired | Use a new private session and repeat from step 1. Never reuse the expired sandbox’s ID, credentials, plan or state. |
| Terraform requests a group name or subscription | Cancel with Ctrl+C before starting an operation. Check step 3. Running the planning script alone does not export variables back to your terminal. |

For help, share the failed step, tool version and sanitized error. Keep passwords, account identifiers, plan and state files private.

[Pluralsight sandbox guide](https://help.pluralsight.com/hc/en-us/articles/24425549311380-Cloud-sandboxes-getting-started) · [Azure sandbox restrictions](https://help.pluralsight.com/hc/en-us/articles/24392988447636-Azure-cloud-sandbox) · [Cloud Shell session lifetime](https://learn.microsoft.com/en-us/azure/cloud-shell/get-started/ephemeral) · [Terraform saved plans](https://developer.hashicorp.com/terraform/cli/commands/apply)
