# Inspect Azure deployment events

Use this optional exercise after [step 7](../runbooks/new-environment.md#7-verify-the-result) and before cleanup in a checkout containing this folder. Start in the same Cloud Shell Bash session, in the network `terraform` directory. No new Azure resources are needed.

~~~bash
bash ../observability/activity.sh
~~~

The script verifies the assigned sandbox, then reads the last hour of [Azure Monitor Activity Log events](https://learn.microsoft.com/en-us/cli/azure/monitor/activity-log#az-monitor-activity-log-list) in that resource group. It counts Microsoft.Network and Microsoft.Storage events by operation and status. It lists up to five recent failure timestamps and operation names. It excludes caller identities and raw event details from the JSON. The target selection prints separately to the terminal.

- **failed_events above zero** — Open the group's Activity log in the portal and filter by the operation and UTC time. Inspect the failure and look for a later successful attempt before taking action. A historical failure can outlive the incident.
- **relevant_events equals zero** — No matching events were returned. Check the time window, group and ingestion delay. This does not prove service availability.
- **possibly_truncated is true** — The query reached 1,000 events. The summary may be incomplete.
- **Nonzero exit** — Check your session, Activity Log access and CLI error. Do not report an empty success on a read failure.

Counts are events, not distinct resources. One request can produce multiple events. Use Terraform verification for drift. Customer file transfers still need an end-to-end check.

## Offline test

From the repository root run `bash observability/test.sh`. The local CLI stub covers a mixed response, omitted caller details, no events, denied access and the result cap. No sign-in is needed.
