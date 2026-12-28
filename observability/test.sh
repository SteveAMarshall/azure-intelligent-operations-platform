#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export PATH="$tmp:$PATH"
unset ARM_SUBSCRIPTION_ID TF_VAR_resource_group_name
cat > "$tmp/az" <<'MOCK'
#!/usr/bin/env bash
case "$*" in
  "account show "*) echo '{"name":"P8-Real Hands-On Labs","id":"demo","state":"Enabled"}' ;;
  "group list "*) echo demo-playground-sandbox ;;
  "monitor activity-log list --subscription demo --resource-group demo-playground-sandbox --offset 1h --max-events 1000 "*)
    [[ "$mode" != denied ]] || exit 3
    if [[ "$mode" == empty ]]; then echo '[]'; exit; fi
    echo '[{"time":"2026-12-28T01:00:00Z","operation":"Microsoft.Network/virtualNetworks/write","status":"Failed","caller":"PRIVATE"},{"operation":"Microsoft.Storage/storageAccounts/write","status":"Succeeded"},{"operation":"Microsoft.Compute/other","status":"Failed"}]' ;;
  *) exit 10 ;;
esac
MOCK
chmod +x "$tmp/az"
mode=normal bash activity.sh > "$tmp/report"
jq -e '.returned_events==3 and .relevant_events==2 and .failed_events==1 and .recent_failures[0].operation=="Microsoft.Network/virtualNetworks/write"' "$tmp/report" >/dev/null
if grep -q PRIVATE "$tmp/report"; then exit 1; fi
mode=empty bash activity.sh | jq -e '.relevant_events==0 and .recent_failures==[]' >/dev/null
if mode=denied bash activity.sh; then exit 1; fi
jq -n '[range(1000) | {}]' | jq -e -f summary.jq | jq -e '.possibly_truncated' >/dev/null
echo "Activity report tests passed."
