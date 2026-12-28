# Rehearse NSG recovery in Azure Cloud Shell

**The optional live drill deliberately detaches a real security group.** An interrupted session or failed repair can leave it detached. Use only an empty, disposable standard lab with exclusive access and enough time remaining for recovery. Do not run this while Terraform, other operators or automation are making changes. For a zero-write rehearsal use [the simulation](../observability/drift.md).

## 1. Prepare in Bash

Use Azure Cloud Shell **Bash** in the current Pluralsight sandbox. Finish the [standard deployment](new-environment.md) and [drift exercise](../observability/drift.md) first. This exercise uses Python 3, Azure CLI, Bash, Git and jq. No new Terraform initialization is needed. In a fresh session after the feature merges, run the following.

```bash
LAB=$(mktemp -d "$HOME/aiops-recovery-code.XXXXXXXX") &&
git clone --branch main --single-branch https://github.com/SteveAMarshall/azure-intelligent-operations-platform.git "$LAB" &&
cd "$LAB/terraform"
```

If you already have the exercise checkout, start in its network `terraform` folder. Confirm the sandbox name, subscription and resource group against your portal.

```bash
pwd
python3 --version
jq --version
az account show --query '{Subscription:name,State:state}' -o table
bash sandbox.sh
bash ../observability/drift.sh standard
```

Stop for a mismatch, expired session, pending updates or anything other than five live passes. Confirm in the Azure portal that `vnet-aiops-dev-eus-001` has no workloads, IP assignments, private endpoints or delegated services using `snet-remediation-test` (10.20.4.0/24). Confirm nobody else can change the network during this drill. The [safety design](../architecture/nsg-recovery.md) explains the limits of the checks.

## 2. Run the read-only preflight

```bash
python3 ../observability/recovery.py check
```

Expect the correct group, test subnet and NSG, then `Preflight passed`, outcome `ready` and zero restore attempts. This also tests local evidence storage. A failed check means stop. Never relax the guard to get a pass.

## 3. Optional live fault and automatic recovery

Only proceed after approval for both detachment and restoration. Keep Cloud Shell open. The following command prompts before writes.

```bash
python3 ../observability/recovery.py run
```

Read the target. Type the exact phrase shown only if you approve. A generic yes is refused. The tool rechecks the baseline, detaches only the test association, runs live detection, rechecks the target and attempts one restoration. Expect SEV3, verified recovery, outcome `verified`, one restore attempt and zero manual repairs. Any nonzero exit requires investigation. Save the printed evidence path.

## 4. Verify independently and handle interruptions

After success, failure or a disconnected session, return to the same sandbox and run this first.

```bash
bash ../observability/drift.sh standard
```

Expect LIVE, five passes and zero findings. If so, avoid more writes. Review the evidence. If results are uncertain, the network is busy, another NSG appeared or any other drift exists, stop and escalate to the lab owner. Keep workloads off the subnet. Never repeat fault injection to fix a failed run.

Only if the **sole** finding is MISSING_NSG on the empty remediation test subnet, confirm the previous command has stopped and no updates are pending. Obtain separate approval for this repair-only command.

```bash
python3 ../observability/recovery.py repair
```

This cannot inject a fault. It prompts for the exact repair phrase and allows one reattachment. If unsuccessful, stop and contact the lab owner. Repeat the independent live check. In the original deployment checkout, use [shared-state verification](shared-state.md) to confirm a clean Terraform plan. Never apply a stale plan.

## 5. Review evidence before Cloud Shell expires

Each invocation creates a private folder under your home directory. Use Manage files to download `events.jsonl` and `incident.json` to approved private storage. They include resource identifiers. Never commit them or post them publicly. Cloud Shell may lose these files when the session ends.

To summarize this session's reports from the network directory, run the following after at least one completed invocation.

```bash
jq -s -f ../observability/recovery-stats.jq "$HOME"/aiops-recovery-*/incident.json
```

The percentage covers completed reports for live runs that reached a verified or escalated outcome. Checks, cancellations and separate repairs are excluded from that denominator. Missing reports from interrupted sessions need manual reconciliation. A later repair never converts a failed drill into a success. A manual repair counts as one intervention. Operator approval is routine. Unknown interventions remain null.

For offline tests, run `python3 -B ../observability/test_recovery.py` from the same directory. Tests use synthetic Azure responses and the real drift comparison.
