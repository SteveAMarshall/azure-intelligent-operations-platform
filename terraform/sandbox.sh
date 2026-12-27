# Shared Bash guard for both Terraform roots.
subscription=$(az account show --query name -o tsv)
[[ "$subscription" == "P6-Real Hands-On Labs" ]] || { echo "Stop: unexpected subscription."; exit 1; }
export ARM_SUBSCRIPTION_ID
ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
[[ -n "$ARM_SUBSCRIPTION_ID" ]]
export TF_VAR_resource_group_name
TF_VAR_resource_group_name=$(az group list --subscription "$ARM_SUBSCRIPTION_ID" --query "[?ends_with(name, '-playground-sandbox')].name" -o tsv)
[[ "$TF_VAR_resource_group_name" == *-playground-sandbox && "$TF_VAR_resource_group_name" != *$'\n'* ]] || { echo "Expected exactly one sandbox group."; exit 1; }
group=$TF_VAR_resource_group_name
echo "Selected $subscription / $group"
