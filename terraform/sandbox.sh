# Shared Bash guard for both Terraform roots.
subscription=$(az account show --query name -o tsv)
if [[ "$subscription" != "P6-Real Hands-On Labs" ]]; then
  printf 'STOP: Expected "P6-Real Hands-On Labs". Azure CLI returned "%s".\n' "$subscription" >&2
  echo "Compare the active subscription with the sandbox portal. See runbooks/new-environment.md, Subscription mismatch. No deployment started." >&2
  exit 1
fi
export ARM_SUBSCRIPTION_ID
ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
[[ -n "$ARM_SUBSCRIPTION_ID" ]]
export TF_VAR_resource_group_name
TF_VAR_resource_group_name=$(az group list --subscription "$ARM_SUBSCRIPTION_ID" --query "[?ends_with(name, '-playground-sandbox')].name" -o tsv)
[[ "$TF_VAR_resource_group_name" == *-playground-sandbox && "$TF_VAR_resource_group_name" != *$'\n'* ]] || { echo "Expected exactly one sandbox group."; exit 1; }
group=$TF_VAR_resource_group_name
echo "Selected $subscription / $group"
