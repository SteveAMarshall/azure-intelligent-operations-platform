# Investigate Azure activity and policy findings

After reviewing activity, [check subnet associations for drift](drift.md) to compare the current configuration with Terraform intent.

After [deployment verification](../runbooks/new-environment.md#7-verify-the-result), use Azure Cloud Shell **Bash** in the active Pluralsight lab. This exercise only reads Azure. It needs Azure CLI, Bash and jq. It does not need Terraform state, a backend connection or a new deployment.

## 1. Confirm the sandbox

In your existing checkout, open the network `terraform` directory. If Cloud Shell restarted and the checkout disappeared, use this block to get a fresh copy of main after the changes merge.

```bash
OBS_DIR=$(mktemp -d "$HOME/aiops-monitoring.XXXXXXXX") &&
git clone --branch main --single-branch \
  https://github.com/SteveAMarshall/azure-intelligent-operations-platform.git "$OBS_DIR" &&
cd "$OBS_DIR/terraform"
```

Run the following from `terraform` in either checkout.

```bash
pwd
az account show --query '{Name:name,State:state}' -o table
bash sandbox.sh
```

Compare the printed subscription and group with the lab portal. Stop on any mismatch. A new lab may reuse a subscription with a different group. For expired credentials follow the [sign-in instructions](../runbooks/new-environment.md). Do not redeploy to investigate missing logs.

## 2. Pick a report

Start in Cloud Shell Bash in the network `terraform` directory. For a quick review of the past four hours, run this command.

```bash
bash ../observability/activity.sh 4h --diagnose --format summary
```

Check the selected sandbox printed separately on stderr. Read the event counts, any coverage warning and each suggested action. The summary shows up to five prioritized actions and five role assignments. A failed read can leave Network Watcher availability unknown even if other checks succeeded. A clean activity log alone cannot establish service health.

To investigate, run the detailed view. It lists operation counts, ordered timelines for correlation IDs with a warning or failure, and individual findings without a correlation ID. Compare the policy names within each timeline.

```bash
bash ../observability/activity.sh 4h --diagnose --format detailed
```

For automation, request JSON. The example below selects the failure counts and actions. Existing commands without `--format` still produce JSON. The new fields are `failure_classes` and `ungrouped_findings`.

```bash
bash ../observability/activity.sh 4h --diagnose --format json | jq '.failure_classes'
```

Use whole hours from `1h` through `24h` (default `1h`). Omit `--diagnose` to skip current compliance, user roles and extra policy name lookups. Keep `--format` last. Each run queries Azure again. A rolling window may change between runs.

To reproduce an investigation, substitute your actual UTC interval in this example. The end must follow the start.

```bash
bash ../observability/activity.sh --from 2026-12-28T18:00:00Z --to 2026-12-28T18:30:00Z --diagnose
```

## 3. Read the evidence

| Field | What to check |
| --- | --- |
| `coverage` | `empty` means Azure returned zero events. `no_matching_events` means none matched Network, Storage or Policy. Check the group, UTC window and ingestion delay. |
| `possibly_truncated` | At 1,000 returned events, retry shorter intervals before drawing conclusions. |
| `by_operation` | One operation can emit Started, Accepted and Succeeded. Counts represent events. |
| `recent_failures` and `recent_warnings` | Up to five each. A successful audit may still carry a warning. Check the class and suggested action. |
| `investigations` | Related events ordered by UTC for each correlation ID with a failure or warning. Missing IDs stay ungrouped. Compare policy IDs before interpreting a later success. |
| `latest_compliance` | Diagnostics query the latest noncompliant policy records, regardless of the Activity Log interval. An empty list cannot establish full compliance. |
| `current_user_rbac` | Diagnostics list the signed-in user's visible roles at the sandbox group, including inherited and group assignments. This user can differ from the historical caller. Role names and scopes alone cannot prove effective permissions. |

A failed Activity Log read or sandbox check stops the script. Optional policy or role reads may show `unavailable` if access is restricted. Check stderr with the lab administrator. A successful script exit means the report ran, even if it contains failures.

Four observed built-ins have local labels. Diagnostics try Azure for up to ten more unique policy GUIDs. Unknown names remain null. The report classifies provider errors without copying free-form messages, caller IDs or raw events. Treat resource names, role names, policy labels, correlation IDs and terminal diagnostics as internal. Keep them out of public issues.

## Prioritize the findings

In the network `terraform` directory, run the summary first. To see every priority and suggested action in JSON, use the second command.

```bash
bash ../observability/activity.sh 4h --diagnose --format summary
bash ../observability/activity.sh 4h --diagnose | jq '.triage'
```

Start at the top of the queue. The ordering below is a suggested lab policy. No command pages anyone, changes access or attempts repairs. The live script always selects the sandbox rules and reports service impact as unknown. An Activity Log error alone cannot establish a customer outage.

| Order | Evidence | Operator response |
| --- | --- | --- |
| SEV1 | Independently confirmed widespread outage, offline scenario only | Escalate immediately to incident command |
| SEV2 | Independently confirmed significant degradation, offline scenario only | Engage on-call urgently |
| SEV3 | Latest noncompliant policy record or a production monitoring access gap for Network Watcher | Schedule review in the lab. Promptly review production risks with the owner |
| REVIEW | Unconfirmed warning, other failed operation or incomplete evidence | Verify the current condition before choosing a severity |
| SEV4 | Sandbox Network Watcher read denied | Check the original caller's scope and policy target |
| INFO | Success observed without other queued findings | Record the observation and verify service health separately |

For example, two current storage policy findings produce two SEV3 entries. Historical warnings matching those same resource names and policy IDs stay in the evidence without adding duplicate actions. A DDoS warning without a matching current finding stays under REVIEW. The sandbox Network Watcher denial appears as SEV4. The same correlation ID can cover several policy checks.

The queue groups repeated observations by severity, source, short resource name, policy ID, title and action. Check the original resource IDs in Azure before acting, especially for same-named child resources. Use detailed mode for timelines and the original event counts. If a query was unavailable or truncated, address the coverage gap before drawing conclusions.

### Compare production rules offline

From the same directory, pipe a lab report into the rules locally. Only the first command in the pipeline reads Azure, using the existing sandbox guard. The second applies production priorities to that report in memory. It cannot select a production subscription.

```bash
bash ../observability/activity.sh 4h --diagnose |
  jq -L ../observability 'include "priority"; prioritize("production"; null) | .triage'
```

If the same Network Watcher denial is present, it rises to SEV3. The [offline tests](priority-test.jq) also demonstrate simulated SEV1 and SEV2 inputs. They require a recognized impact kind, an explicit confirmation and a nonblank evidence reference. The rules do not verify the referenced evidence. No live service-impact feed is connected.

## 4. Work through the Network Watcher example

In the lab a VNet audit failed while reading Network Watcher. A different policy logged a warning under the same correlation ID seconds later. A later success did not establish recovery.

1. For `watcher_read_denied`, find the failed event in the Azure portal under the resource group's Activity log. Match UTC, correlation ID and definition ID. Inspect `properties.errorMessage` locally. The policy array may be JSON encoded inside a string.
2. Check the [Network Watcher definition](https://github.com/Azure/azure-policy/blob/master/built-in-policies/policyDefinitions/Network/NetworkWatcher_Enabled_Audit.json) and the assignment's resource group override. The default target is `NetworkWatcherRG`. A role assigned only to the playground group cannot grant reads in that other group.
3. For a visible role named Starkiller, inspect the management operations with the following read-only command. Substitute the actual role name if different.

```bash
az role definition list --name Starkiller \
  --query '[].permissions[].{Allowed:actions,Excluded:notActions}' -o json
```

Look for `Microsoft.Network/networkWatchers/read` or a matching wildcard and check exclusions. Ask the sandbox owner to verify the original caller and target scope. Record availability as unknown until verified. Leave RBAC and network settings unchanged.

For storage findings, review Private Link, DNS, firewall rules and the access paths from Cloud Shell and the operator workstation before proposing any restrictions. Losing access to the Terraform backend could interrupt future operations. Verify Terraform drift and customer transfers separately.

## Offline tests

From the repository root run `bash observability/test.sh`. Expect `Activity report and priority tests passed.` The existing GitHub Actions validation job runs these simulated CLI cases without Azure credentials.
