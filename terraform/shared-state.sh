#!/usr/bin/env bash
# Run with Bash from the network checkout. Never apply network changes here.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
fail() { echo "STOP: $*" >&2; exit 1; }
source ./sandbox.sh
mode=${1:-help}
source ./profile.sh
container=tfstate
[[ ${TF_WORKSPACE:-default} == default ]] || fail "Use the default workspace."
if [[ -f .terraform/environment ]]; then
  [[ $(cat .terraform/environment) == default ]] || fail "Use the default workspace."
fi
[[ -z ${TF_DATA_DIR:-} ]] || fail "Use the default Terraform data directory."
command -v jq >/dev/null || fail "Install jq or use Azure Cloud Shell."
# Same deterministic name as bootstrap/main.tf. No storage writes or token output.
storage_target() {
  local id digest
  id=$(printf '%s' "/subscriptions/$ARM_SUBSCRIPTION_ID/resourceGroups/$group" | LC_ALL=C tr '[:upper:]' '[:lower:]')
  if command -v sha256sum >/dev/null; then
    digest=$(printf '%s' "$id" | sha256sum)
  else
    digest=$(printf '%s' "$id" | shasum -a 256)
  fi
  storage="staiopstf${digest:0:14}"
  echo "Bootstrap account: $storage"
}

check_blob_login() {
  if ! az account get-access-token --resource "https://$storage.blob.core.windows.net" --output none >/dev/null; then
    fail "Blob token unavailable. In Cloud Shell run az login --use-device-code with the sandbox identity, then bash shared-state.sh inspect. See runbooks/shared-state.md."
  fi
  echo "Account-specific Blob token available."
}

case "$mode" in
  inspect)
    storage_target
    status=$(az storage account list -g "$group" --query "[?name=='$storage'].provisioningState" -o tsv)
    echo "Azure account status: ${status:-not listed}"
    state=../bootstrap/terraform.tfstate
    if [[ -s "$state" ]]; then
      jq -er '
        if .version != 4 or (.resources | type) != "array" then error("Unexpected state format")
        else [.resources[] | select(.mode=="managed") | . as $r | .instances[] |
          "Local: \($r.type).\($r.name) [\(.status // "tracked")] name=\(.attributes.name // "unknown")"]
          | if length==0 then "Local: no managed objects" else .[] end
        end' "$state"
    else
      echo "Local: no populated bootstrap state file"
    fi
    check_blob_login
    if [[ $status == Succeeded ]]; then
      exists=$(az storage container exists --account-name "$storage" --name "$container" --auth-mode login --query exists -o tsv)
      echo "Azure tfstate container exists: $exists"
    fi
    exit 0 ;;
  bootstrap)
    storage_target
    check_blob_login
    cd ../bootstrap
    existing=$(az storage account list -g "$group" --query "[?starts_with(name,'staiopstf')].name" -o tsv)
    if [[ -n "$existing" && ! -s terraform.tfstate ]]; then
      fail "Storage already exists. Inspect it and use connect for an existing network."
    fi
    terraform init -input=false -lockfile=readonly
    terraform fmt -check -recursive
    terraform validate
    terraform test
    terraform apply -lock-timeout=30s
    terraform output -raw storage_account_name
    echo
    exit 0 ;;
  fresh|migrate|connect|verify) ;;
  *) fail "Usage: bash shared-state.sh inspect | bootstrap | fresh | migrate | connect ACCOUNT | verify" ;;
esac

metadata=.terraform/terraform.tfstate
if [[ $mode == verify ]]; then
  [[ -f backend.tf ]] || fail "Missing backend.tf"
  account=$(jq -er '.backend.config.storage_account_name' "$metadata")
elif [[ -n ${2:-} ]]; then
  account=$2
else
  account=$(terraform -chdir=../bootstrap output -raw storage_account_name)
fi
[[ $account =~ ^staiopstf[a-z0-9]{3,15}$ ]] || fail "Unexpected lab storage account."
actual=$(az storage account show -g "$group" -n "$account" --query name -o tsv)
[[ $actual == "$account" ]] || fail "Check storage account and sandbox."
blob=(--account-name "$account" --container-name "$container" --name "$key" --auth-mode login)
exists=$(az storage blob exists "${blob[@]}" --query exists -o json | jq -r .)
[[ $exists == true || $exists == false ]] || fail "Cannot verify blob status."
if [[ $exists == true ]]; then
  size=$(az storage blob show "${blob[@]}" --query properties.contentLength -o tsv)
  [[ $size =~ ^[0-9]+$ ]] || fail "Cannot verify blob size."
fi
vnet=$(az network vnet list -g "$group" --query "[?name=='$expected_vnet'].name" -o tsv)
if [[ -n "$vnet" && "$vnet" != "$expected_vnet" ]]; then fail "Unexpected VNet."; fi
check_state() {
  jq -e --arg prefix "/subscriptions/$ARM_SUBSCRIPTION_ID/resourceGroups/$group/providers/Microsoft.Network/virtualNetworks/$expected_vnet" '
    [.resources[] | select(.mode=="managed") | .instances[]] as $objects |
    ($objects | length)==23 and
    any($objects[]; (.attributes.id | ascii_downcase)==($prefix | ascii_downcase))
  ' >/dev/null || fail "Expected the complete 23-object lab in this sandbox."
}
if [[ -s "$metadata" ]]; then
  jq -e --arg sa "$account" --arg key "$key" --arg rg "$group" '
    .backend | .type=="azurerm" and .config.storage_account_name==$sa and
    .config.resource_group_name==$rg and .config.container_name=="tfstate" and
    .config.key==$key and .config.use_azuread_auth==true
  ' "$metadata" >/dev/null || fail "Different cached backend. Inspect before continuing."
fi
if [[ $mode != migrate && -s terraform.tfstate && ! -s "$metadata" ]]; then
  fail "Local network state exists. Review before connecting."
fi
case "$mode" in
  fresh)
    inventory=$(az resource list -g "$group" --query "[?type=='Microsoft.Network/virtualNetworks' || type=='Microsoft.Network/networkSecurityGroups'].name" -o tsv)
    [[ $exists == false && -z $vnet && -z $inventory ]] || fail "Existing network or state. Use connect or investigate." ;;
  migrate)
    [[ $exists == false && -n $vnet && -s terraform.tfstate && ! -s "$metadata" ]] || fail "Need local state, existing network and empty destination."
    check_state < terraform.tfstate
    backup=$(mktemp "$HOME/aiops-state.XXXXXXXX")
    cp terraform.tfstate "$backup"
    echo "Private backup: $backup. Save it securely before approving the copy." ;;
  connect|verify)
    if [[ $mode == verify && -z $vnet && ${ALLOW_INITIAL_PLAN:-} == yes ]]; then
      [[ -s $metadata && -f backend.tf ]] || fail "Initialize first."
      # Initialization can serialize an empty state document into a nonempty blob.
      if [[ ${size:-0} != 0 ]]; then
        terraform state pull | jq -se '
          length == 1 and (.[0] |
            .version == 4 and (.lineage | type == "string" and length > 0) and
            .resources == [] and .outputs == {})
        ' >/dev/null || fail "No VNet, but state is populated or unreadable. Inspect before planning."
      fi
      echo "Empty remote backend and no network. Review the initial plan."
      exit 0
    fi
    [[ $exists == true && ${size:-0} != 0 && -n $vnet ]] || fail "Missing state or network. Check recovery instructions." ;;
esac
if [[ $mode != verify ]]; then
  if [[ -e backend.tf ]]; then
    cmp -s backend.tf.example backend.tf || fail "Review existing backend.tf. It differs from the template."
  else
    cp backend.tf.example backend.tf
  fi
  flags=(-reconfigure -input=false)
  if [[ $mode == migrate ]]; then flags=(-migrate-state); fi
  terraform init "${flags[@]}" -lockfile=readonly \
    -backend-config="resource_group_name=$group" \
    -backend-config="storage_account_name=$account" \
    -backend-config="container_name=$container" \
    -backend-config="key=$key"
fi
if [[ $mode != fresh ]]; then
  terraform state pull | check_state
  az storage blob show "${blob[@]}" --query '{Key:name,Bytes:properties.contentLength,Lease:properties.lease.status}' -o table
  if [[ ${ALLOW_INITIAL_PLAN:-} == yes && $mode == verify ]]; then exit 0; fi
  terraform plan -input=false -detailed-exitcode -lock-timeout=30s
fi
