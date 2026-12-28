# Detect subnet security group drift

Run after [network verification](../runbooks/new-environment.md#7-verify-the-result) and before cleanup. Use **Azure Cloud Shell in Bash** with the active Pluralsight identity, Azure CLI, Git and jq. This check is on demand. It does not require Terraform initialization, state access or a deployment. It reads the selected VNet and makes no Azure changes.

## 1. Confirm the target

From the existing checkout, enter the network `terraform` folder. If the ephemeral checkout is gone, use this block after the feature merges into main.

```bash
SCAN_DIR=$(mktemp -d "$HOME/aiops-drift.XXXXXXXX") &&
git clone --branch main --single-branch \
  https://github.com/SteveAMarshall/azure-intelligent-operations-platform.git "$SCAN_DIR" &&
cd "$SCAN_DIR/terraform"
```

```bash
pwd
jq --version
az account show --query '{Subscription:name,State:state}' -o table
bash sandbox.sh
```

Compare the printed subscription and group with the current lab portal. Stop if either differs. For expired credentials follow the sign-in instructions in the deployment runbook. A replacement sandbox may have no network.

Use `standard` for vnet-aiops-dev-eus-001, `legacy` for the Terraform 002 network or `qa` for vnet-transfer-qa-eus2-001. For a custom profile use `deployment` in the original checkout containing the matching deployment.json. The detector validates the VNet ID, region and address space. The earlier CLI network with 10.10.0.0/16 is outside this exercise.

## 2. Read the live baseline

```bash
bash ../observability/drift.sh standard
```

Expect LIVE, five PASS rows, zero findings and a match. Management, application, data and remediation-test each require their own network security group (NSG). AKS is intentionally unattached. The [association settings](../terraform/settings/associations.json) also drive Terraform's protected subnet set. The detector uses the selected profile's name suffix and compares full Azure IDs case-insensitively. A wrong subscription or group can produce WRONG_NSG even when the short names look identical.

This narrow check does not inspect effective traffic, rule contents, routes, individual subnet ranges, other Terraform resources or service availability. A mismatch can also reflect a pending code change. Check the deployed profile and revision before calling it an unapproved change.

## 3. Simulate a missing association

Proceed only with a clean baseline. Run these commands separately. The simulation intentionally returns exit code 2, so a shell using `&&` would skip the next command.

```bash
bash ../observability/drift.sh standard --simulate
```

Expect SIMULATION, exactly one SEV3 MISSING_NSG for snet-remediation-test and an in-memory restore check of PASS. The detector reads Azure again, removes the link only from a copy, compares it, then restores the captured association in that copy and compares again. No real recovery took place. Scan seconds measure diagnostic execution and cannot establish MTTR.

```bash
bash ../observability/drift.sh standard
```

Expect LIVE and five PASS rows again. If the live baseline has changed, investigate it independently.

## 4. Handle the result

| Exit | Meaning | Response |
| --- | --- | --- |
| 0 | All monitored associations match | Record the UTC check time and profile |
| 2 | Drift detected | Check LIVE versus SIMULATION before escalation |
| Other nonzero | Inconclusive | Check stderr, authentication, profile, permissions and provisioning status. Never report a pass |

For automation append `--json` as the last argument. Read `mode`, `result`, `checked_at`, `checks` and `findings`. Preserve the detector exit status when piping to jq. The output contains resource names. Keep private evidence outside Git.

For real drift, verify the affected subnet and expected NSG rules with the owner. Unexpected subnets require ownership review. Avoid detaching an unfamiliar group or deleting a subnet. In the original deployment checkout, follow the [shared backend runbook](../runbooks/shared-state.md) and inspect a fresh Terraform plan. Stop for a wrong backend, unrelated changes or any unexpected replacement or deletion. Obtain approval before repair. The earlier CLI repair script targets different names and must stay out of this exercise.

After approved recovery, run the LIVE check again, confirm a clean Terraform plan and test the affected service separately. Record detection and verified recovery timestamps and the evidence used. A configuration match alone does not establish customer recovery.

## Offline verification

From the repository root run `bash observability/test-drift.sh`. Expect `Read-only subnet drift tests passed.` The tests use synthetic networks and a CLI stub. GitHub Actions runs them through `observability/test.sh`.

After a clean simulation and an independent live match, the optional [controlled recovery exercise](../runbooks/nsg-recovery.md) introduces a real, temporary change to the standard sandbox only. Start with its read-only preflight.
