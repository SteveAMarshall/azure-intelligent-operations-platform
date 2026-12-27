#!/usr/bin/env bash
# Exercise the shell decisions with no Azure login, credentials or Terraform binary.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp plan.sh start-sandbox.sh shared-state.sh sandbox.sh backend.tf.example "$tmp/"
cd "$tmp"
export HOME="$tmp" PATH="$tmp:$PATH"
export account=staiopstf1234567890 group=demo-playground-sandbox
export network=vnet-aiops-dev-eus-002 present=true
cat > az <<'AZ'
#!/usr/bin/env bash
case "$*" in
  "resource list"*|"storage account list"*) exit 0 ;;
  "account show --query name"*) echo "${sub:-P6-Real Hands-On Labs}" ;;
  "account show --query id"*) echo sub ;;
  "group list"*) echo demo-playground-sandbox ;;
  "storage account show"*) echo "$account" ;;
  "storage blob exists"*) echo "$present" ;;
  "network vnet list"*) echo "$network" ;;
  "storage blob show"*contentLength*) echo 123 ;;
  "storage blob show"*) echo unlocked ;;
  *) exit 10 ;;
esac
AZ
cat > terraform <<'TF'
#!/usr/bin/env bash
echo "$*" >> calls
case "$1" in
  state) cat sample ;;
  -chdir=../bootstrap|output) echo "$account" ;;
  apply) [[ $PWD == */bootstrap ]] ;;
  init)
    if [[ $* == *-reconfigure* ]]; then
      mkdir -p .terraform
      jq -n --arg sa "$account" --arg rg "$group" '{backend:{type:"azurerm",config:{storage_account_name:$sa,resource_group_name:$rg,container_name:"tfstate",key:"dev/network/terraform.tfstate",use_azuread_auth:true}}}' > .terraform/terraform.tfstate
    fi ;;
  fmt|test|validate|plan) exit 0 ;;
  *) exit 10 ;;
esac
TF
chmod +x az terraform
jq -n --arg id "/subscriptions/sub/resourceGroups/$group/providers/Microsoft.Network/virtualNetworks/$network" \
  '{resources:[{mode:"managed",instances:[range(23)|{attributes:{id:$id}}]}]}' > sample
reject() {
  if bash shared-state.sh "$1" "$account" >/dev/null 2>&1; then
    echo "Unexpected success for $1"; exit 1
  fi
  [[ ! -s calls ]]
}
sub=Other reject connect
reject fresh
present=false reject connect
cp sample terraform.tfstate
reject migrate
reject connect
present=false bash shared-state.sh migrate "$account"
grep -q 'init -migrate-state' calls
cmp sample aiops-state.*
rm terraform.tfstate
: > calls
network='' present=false bash shared-state.sh fresh "$account"
grep -q 'init -reconfigure' calls
: > calls
bash shared-state.sh connect "$account"
grep -q 'init -reconfigure' calls
grep -q '^plan .*detailed-exitcode' calls
if grep -Eq 'apply|migrate-state' calls; then exit 1; fi
mkdir -p lab/terraform lab/bootstrap
cp *.sh backend.tf.example lab/terraform/
network='' present=false bash lab/terraform/start-sandbox.sh
grep -q '^apply ' lab/bootstrap/calls
grep -q '^plan .*lab.tfplan' lab/terraform/calls
# Reproduce the first plan with a serialized empty state after initialization.
cp sample populated
echo '{"version":4,"lineage":"test","resources":[],"outputs":{}}' > sample
: > calls
network='' bash plan.sh
grep -q '^plan .*lab.tfplan' calls
reject_plan() {
  : > calls
  if bash plan.sh >/dev/null 2>&1; then echo "Unexpected plan success"; exit 1; fi
  if grep -q '^plan ' calls; then exit 1; fi
}
reject_plan
present=false reject_plan
echo '{}' > sample
network='' reject_plan
echo 'invalid' > sample
network='' reject_plan
mv populated sample
network='' reject_plan
sed 's/demo-playground-sandbox/other-playground-sandbox/g' sample > other
mv other sample
reject_plan
echo 'Shared backend shell tests passed.'
