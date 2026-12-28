# Shared Bash guard for both Terraform roots. Read all fields from one CLI selection.
lab_pattern='^P[0-9]+-Real Hands-On Labs$'
selection=$(az account show --query '{name:name,state:state,id:id}' -o json) || exit 1
subscription=$(jq -er '.name' <<< "$selection") || exit 1
lab_status=$(jq -er '.state' <<< "$selection") || exit 1
lab_id=$(jq -er '.id' <<< "$selection") || exit 1
if [[ ! "$subscription" =~ $lab_pattern || "$lab_status" != Enabled || -z "$lab_id" ]]; then
  printf 'STOP: Expected an enabled P<number>-Real Hands-On Labs subscription. Azure CLI returned "%s" (%s).\n' "$subscription" "$lab_status" >&2
  echo "Compare the active subscription with the sandbox portal. See runbooks/new-environment.md, Subscription mismatch." >&2
  exit 1
fi
if [[ -n ${ARM_SUBSCRIPTION_ID:-} && $ARM_SUBSCRIPTION_ID != "$lab_id" ]]; then
  echo "STOP: Subscription ID changed. Check the portal and repeat step 3." >&2
  exit 1
fi
group=$(az group list --subscription "$lab_id" --query "[?ends_with(name, '-playground-sandbox')].name" -o tsv) || exit 1
[[ "$group" == *-playground-sandbox && "$group" != *$'\n'* ]] || { echo "Expected exactly one sandbox group." >&2; exit 1; }
if [[ -n ${TF_VAR_resource_group_name:-} && $TF_VAR_resource_group_name != "$group" ]]; then
  echo "STOP: Sandbox group changed. Check the portal and repeat step 3." >&2
  exit 1
fi
export ARM_SUBSCRIPTION_ID="$lab_id" TF_VAR_resource_group_name="$group"
echo "Selected $subscription / $group"
