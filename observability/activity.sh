#!/usr/bin/env bash
# Read only. Emit one JSON report to stdout without identities or raw events.
set -euo pipefail
cd "$(dirname "$0")/../terraform"
source ./sandbox.sh >&2
az monitor activity-log list --subscription "$ARM_SUBSCRIPTION_ID" \
  --resource-group "$group" --offset 1h --max-events 1000 \
  --query '[].{time:eventTimestamp,operation:operationName.value,status:status.value}' \
  --output json | jq -e -f ../observability/summary.jq
