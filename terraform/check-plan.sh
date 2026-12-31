#!/usr/bin/env bash
# Shared plan guard. Source it, then call: check_plan PLAN_FILE ACTION COUNT
# Passes only if the plan does exactly COUNT of ACTION, nothing else,
# and every resource that names a group uses the selected sandbox group.
check_plan() {
  local plan_file="$1" want_action="$2" want_count="$3" json summary groups
  [[ -n "${TF_VAR_resource_group_name:-}" ]] || { echo "FAIL: no sandbox group selected"; return 1; }
  json=$(terraform show -json "$plan_file") || { echo "FAIL: cannot read $plan_file"; return 1; }

  summary=$(jq -c '[.resource_changes[].change.actions | join(",")
                     | select(. != "no-op" and . != "read")]
                   | group_by(.) | map({(.[0]): length}) | add // {}' <<< "$json")
  echo "Plan summary: $summary"
  [[ "$summary" == "{\"$want_action\":$want_count}" ]] \
    || { echo "FAIL: expected exactly $want_count $want_action"; return 1; }

  groups=$(jq -c '[.resource_changes[] | (.change.after // .change.before)
                   | .resource_group_name? // empty] | unique' <<< "$json")
  [[ "$groups" == "[\"$TF_VAR_resource_group_name\"]" ]] \
    || { echo "FAIL: plan touches unexpected groups: $groups"; return 1; }

  echo "PASS: $want_count $want_action in the sandbox group"
}