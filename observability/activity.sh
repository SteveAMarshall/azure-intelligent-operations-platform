#!/usr/bin/env bash
# The sandbox guard runs before any resource queries. Only the requested report goes to stdout.
set -euo pipefail
cd "$(dirname "$0")"
usage() {
  echo "Usage: bash activity.sh [1h..24h | --from UTC --to UTC] [--diagnose] [--format summary|detailed|json]" >&2
  exit 2
}
window=1h
if [[ ${1:-} == --from ]]; then
  [[ $# -ge 4 && $3 == --to ]] || usage
  pattern='^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$'
  [[ $2 =~ $pattern && $4 =~ $pattern && $2 < $4 ]] || usage
  range=(--start-time "$2" --end-time "$4")
  window="$2/$4"
  shift 4
else
  if [[ $# -gt 0 && $1 != --diagnose && $1 != --format ]]; then
    [[ $1 =~ ^([1-9]|1[0-9]|2[0-4])h$ ]] || usage
    window=$1
    shift
  fi
  range=(--offset "$window")
fi
diagnose=false
if [[ ${1:-} == --diagnose ]]; then diagnose=true; shift; fi
format=json
if [[ ${1:-} == --format && $# == 2 ]]; then
  format=$2
  case "$format" in summary|detailed|json) ;; *) usage ;; esac
  shift 2
fi
[[ $# == 0 ]] || usage
source ../terraform/sandbox.sh >&2
umask 077
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sub=(--subscription "$ARM_SUBSCRIPTION_ID")
target=("${sub[@]}" --resource-group "$group")
az monitor activity-log list "${target[@]}" "${range[@]}" --max-events 1000 \
  --query '[].{time:eventTimestamp,operation:operationName.value,status:status.value,category:category.value,level:level,resource:resourceId,correlation:correlationId,policies:properties.policies,error:properties.errorMessage,detail:properties.statusMessage}' \
  --output json | jq -L . -e --arg window "$window" -f summary.jq > "$tmp/activity"
render_report() {
  jq -L . -e 'include "priority"; prioritize("sandbox"; null)' "$1" > "$tmp/triage"
  local report="$tmp/triage"
  if [[ $format == json ]]; then
    cat "$report"
  else
    jq -er --arg format "$format" -f render.jq "$report"
  fi
}
if ! "$diagnose"; then render_report "$tmp/activity"; exit 0; fi

# Optional reads can be restricted independently of Activity Log access.
read_array() {
  local destination=$1
  shift
  if ! az "$@" --output json | jq -se 'if length==1 and (.[0]|type=="array") then .[0] else error("Expected one list") end' > "$destination"; then
    echo null > "$destination"
  fi
}
read_array "$tmp/states" policy state list "${target[@]}" \
  --filter "ComplianceState eq 'NonCompliant'" \
  --query '[].{resource:resourceId,definition:policyDefinitionName,state:complianceState,time:timestamp}'
echo null > "$tmp/roles"
if user_id=$(az ad signed-in-user show --query id -o tsv) && [[ -n $user_id ]]; then
  read_array "$tmp/roles" role assignment list "${sub[@]}" --assignee "$user_id" \
    --scope "/subscriptions/$lab_id/resourceGroups/$group" --include-inherited --include-groups \
    --query '[].{role:roleDefinitionName,scope:scope}'
fi
jq -L . -e --slurpfile states "$tmp/states" --slurpfile roles "$tmp/roles" \
  --arg group "$group" -f diagnostics.jq "$tmp/activity" > "$tmp/report"

# Resolve up to ten other GUIDs once each. Keep unknown names null on access errors.
jq -r '[.. | objects | select(has("name") and .name==null) |
  (.definition // .id) | strings |
  select(test("^[0-9a-fA-F]{8}(-[0-9a-fA-F]{4}){3}-[0-9a-fA-F]{12}$"))] |
  unique[:10][]' "$tmp/report" > "$tmp/ids"
while IFS= read -r id; do
  if name=$(az policy definition show "${sub[@]}" --name "$id" --query displayName -o tsv) && [[ -n $name ]]; then
    jq -n --arg id "$id" --arg name "$name" '{($id):$name}'
  fi
done < "$tmp/ids" > "$tmp/names"
jq -e --slurpfile names "$tmp/names" '
  ($names | add // {}) as $lookup |
  walk(if type=="object" and has("name") and .name==null then
    .name=$lookup[.definition // .id // ""] else . end)' "$tmp/report" > "$tmp/resolved"
render_report "$tmp/resolved"
