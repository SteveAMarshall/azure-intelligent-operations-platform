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
  "monitor activity-log list --subscription demo --resource-group demo-playground-sandbox --offset 4h --max-events 1000 "*|\
  "monitor activity-log list --subscription demo --resource-group demo-playground-sandbox --start-time 2026-12-28T18:00:00Z --end-time 2026-12-28T18:30:00Z --max-events 1000 "*)
    [[ "$*" == *properties.errorMessage* ]] || exit 11
    cat <<'JSON'
[
  {"category":"Policy","time":"18:20:34Z","status":"Succeeded","correlation":"abc","level":"Warning","policies":[{"policyDefinitionName":"a7aca53f-2ed4-4466-a25e-0b45ade68efd"}]},
  {"category":"Policy","time":"18:20:25Z","status":"Failed","correlation":"abc","error":"The user did not have permissions to GET the AuditIfNotExists policy's target type 'Microsoft.Network/networkWatchers'. PRIVATE","policies":"[{\"policyDefinitionId\":\"/providers/Microsoft.Authorization/policyDefinitions/b6e2945c-0b7b-40f5-9233-7a5323b5cdc6\"}]"},
  {"category":"Policy","time":"18:10:20Z","status":"Started","correlation":"abc"},
  {"category":"Policy","time":"18:11:00Z","status":"Failed","policies":"broken"},
  {"operation":"Microsoft.Network/foo","status":"Failed","time":"18:12:00Z","detail":"AuthorizationFailed PRIVATE"}
]
JSON
    ;;
  "policy state list --subscription demo --resource-group demo-playground-sandbox "*)
    [[ $mode != restricted ]] || exit 3
    echo '[{"resource":"/PRIVATE/accounts/lab","state":"NonCompliant","definition":"6edd7eda-6dd8-40f7-810d-67160c639cd9"},{"resource":"/accounts/lab","state":"NonCompliant","definition":"unknown"},{"resource":"lab","state":"NonCompliant","definition":"11111111-1111-1111-1111-111111111111"}]' ;;
  "policy definition show --subscription demo --name 11111111-1111-1111-1111-111111111111 --query displayName -o tsv") echo "Other policy" ;;
  "ad signed-in-user show "*) echo PRIVATE ;;
  "role assignment list --subscription demo --assignee PRIVATE --scope /subscriptions/demo/resourceGroups/demo-playground-sandbox --include-inherited --include-groups "*)
    [[ $mode != restricted ]] || exit 3
    echo '[{"role":"Starkiller","scope":"/subscriptions/demo/resourceGroups/demo-playground-sandbox"}]' ;;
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
jq -n '[range(1000) | {}]' | jq -L . -e --arg window 1h -f summary.jq | jq -e '.possibly_truncated' >/dev/null
mode=normal bash activity.sh 4h --diagnose > "$tmp/report"
jq -e '
  .window=="4h" and .failed_events==3 and .warning_events==1 and
  .recent_failures[0].class=="watcher_read_denied" and
  .recent_failures[0].policies[0].name=="Network Watcher should be enabled" and
  .recent_failures[1].class=="access_denied" and .recent_failures[2].class=="policy_evaluation_failed" and
  (.investigations|length)==1 and
  [.investigations[0].timeline[].status]==["Started","Failed","Succeeded"] and
  (.recent_warnings[0].policies[0].name|contains("DDoS")) and
  .current_user_rbac.assignments[0].scope=="sandbox_group" and
  (.current_user_rbac.interpretation|contains("Only sandbox")) and
  (.latest_compliance.noncompliant[0].name|contains("private link")) and
  .latest_compliance.noncompliant[2].name=="Other policy" and .latest_compliance.noncompliant[1].name==null' "$tmp/report" >/dev/null
if grep -q PRIVATE "$tmp/report"; then exit 1; fi
mode=restricted bash activity.sh --from 2026-12-28T18:00:00Z --to 2026-12-28T18:30:00Z --diagnose 2>"$tmp/expected-errors" |
  jq -e '.latest_compliance.status=="unavailable" and .current_user_rbac.status=="unavailable" and .failed_events==3' >/dev/null
if bash activity.sh 0h 2>/dev/null; then exit 1; fi
if bash activity.sh --from 2026-12-28T18:30:00Z --to 2026-12-28T18:00:00Z 2>/dev/null; then exit 1; fi

# Check the CLI end to end, including unchanged JSON for existing pipelines.
mode=normal bash activity.sh 4h --diagnose --format json > "$tmp/json"
cmp "$tmp/report" "$tmp/json"
mode=normal bash activity.sh 4h --diagnose --format summary > "$tmp/short"
grep -q '+ 2 more' "$tmp/short"
grep -q 'Starkiller  | sandbox group' "$tmp/short"
grep -q '3 noncompliant records' "$tmp/short"
if grep -Eq 'Correlation abc|PRIVATE' "$tmp/short"; then exit 1; fi
mode=normal bash activity.sh 4h --diagnose --format detailed > "$tmp/long"
grep -q 'Correlation abc' "$tmp/long"
grep -q 'SEV4  Network Watcher read denied' "$tmp/long"
grep -q 'Findings without a correlation ID' "$tmp/long"
grep -q '18:20:25Z  Failed' "$tmp/long"
if grep -q PRIVATE "$tmp/long"; then exit 1; fi
mode=empty bash activity.sh --format summary > "$tmp/empty"
grep -q 'No events returned' "$tmp/empty"
grep -q 'Not requested' "$tmp/empty"
mode=restricted bash activity.sh 4h --diagnose --format summary > "$tmp/partial" 2>"$tmp/expected-errors"
[[ $(grep -c 'Unavailable' "$tmp/partial") == 2 ]]
if bash activity.sh --format invalid 2>/dev/null; then exit 1; fi
jq '.latest_compliance.noncompliant |= (. + . + . + .) | .possibly_truncated=true' "$tmp/report" |
  jq -er --arg format summary -f render.jq > "$tmp/capped"
grep -q '12 noncompliant records' "$tmp/capped"
grep -q 'Incomplete coverage' "$tmp/capped"
jq -L . -e -f priority-test.jq "$tmp/report" >/dev/null
bash test-drift.sh
python3 -B test_recovery.py
echo "Activity report and priority tests passed."
printf '%s\n' '{"mode":"run","verified_success":true}' '{"mode":"run","verified_success":false}' \
  '{"mode":"repair","verified_success":true}' '{"mode":"check"}' |
  jq -s -f recovery-stats.jq | jq -e '.verified_success_percent==50 and .verified_manual_repairs==1' >/dev/null
