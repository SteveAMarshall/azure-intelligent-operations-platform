#!/usr/bin/env bash
# Exercise the shell decisions with no Azure login, credentials or Terraform binary.
set -euo pipefail
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -R settings profiles "$tmp/"
cp profile.sh plan.sh start-sandbox.sh shared-state.sh sandbox.sh backend.tf.example "$tmp/"
cd "$tmp"
unset ARM_SUBSCRIPTION_ID TF_VAR_resource_group_name sub mock_status mock_group
export HOME="$tmp" PATH="$tmp:$PATH"
export account=staiopstf1234567890 group=demo-playground-sandbox
export network=vnet-aiops-dev-eus-002 present=true
cat > az <<'AZ'
#!/usr/bin/env bash
case "$*" in
  "resource list"*) echo "${conflict:-}" ;;
  "storage account list"*) echo "${storage_status:-}" ;;
  "account get-access-token --resource https://staiopstfe83ccf1a4f7c91.blob.core.windows.net --output none")
    echo "TOKEN_MUST_NOT_APPEAR"
    exit "${token_exit:-0}" ;;
  "storage container exists"*) echo false ;;
  "account show --query {name:name,state:state,id:id} -o json")
    jq -n --arg n "${sub:-P6-Real Hands-On Labs}" --arg s "${mock_status:-Enabled}" '{name:$n,state:$s,id:"sub"}' ;;
  "group list"*) echo "${mock_group-demo-playground-sandbox}" ;;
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
      for arg in "$@"; do
        case "$arg" in -backend-config=key=*) key=${arg#-backend-config=key=} ;; esac
      done
      jq -n --arg key "$key" --arg sa "$account" --arg rg "$group" '{backend:{type:"azurerm",config:{storage_account_name:$sa,resource_group_name:$rg,container_name:"tfstate",key:$key,use_azuread_auth:true}}}' > .terraform/terraform.tfstate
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
if sub=Other bash start-sandbox.sh > mismatch.log 2>&1; then exit 1; fi
grep -Fq 'Azure CLI returned "Other" (Enabled).' mismatch.log
[[ ! -e deployment.json && ! -s calls ]]
for pool in P6 P8 P123; do
  sub="$pool-Real Hands-On Labs" bash sandbox.sh
done
for bad in 'P-Real Hands-On Labs' 'P8-Real Hands-On Labs extra' 'Other P8-Real Hands-On Labs' 'PX-Real Hands-On Labs'; do
  sub="$bad" reject connect
done
mock_status=Disabled reject connect
mock_group='' reject connect
mock_group=$'a-playground-sandbox\nb-playground-sandbox' reject connect
ARM_SUBSCRIPTION_ID=previous reject connect
TF_VAR_resource_group_name=old-playground-sandbox reject connect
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
cp -R settings profiles *.sh backend.tf.example lab/terraform/
if conflict=vnet-aiops-dev-eus-001 bash lab/terraform/start-sandbox.sh; then exit 1; fi
[[ ! -e lab/bootstrap/calls ]]
if token_exit=1 network='' present=false bash lab/terraform/start-sandbox.sh > failed-login 2>&1; then exit 1; fi
grep -q 'Blob token unavailable' failed-login
[[ ! -e lab/bootstrap/calls ]]
storage_status=Succeeded bash lab/terraform/shared-state.sh inspect > inspection
grep -q 'no populated bootstrap state' inspection
grep -q 'Azure tfstate container exists: false' inspection
echo '{"version":4,"resources":[{"mode":"managed","type":"azurerm_storage_account","name":"state","instances":[{"status":"tainted","attributes":{"name":"staiopstfe83ccf1a4f7c91","primary_access_key":"SECRET_VALUE"}}]}]}' > lab/bootstrap/terraform.tfstate
storage_status=Succeeded bash lab/terraform/shared-state.sh inspect > partial
grep -q 'tainted' partial
if grep -Eq 'TOKEN_MUST_NOT_APPEAR|SECRET_VALUE' failed-login inspection partial; then exit 1; fi
[[ ! -e lab/bootstrap/calls && ! -e lab/terraform/calls ]]
rm lab/bootstrap/terraform.tfstate
sub='P8-Real Hands-On Labs' network='' present=false bash lab/terraform/start-sandbox.sh
grep -q 'key=dev/aiops/eus/001/network/terraform.tfstate' lab/terraform/calls
cp profiles/qa.json lab/terraform/deployment.json
if network='' present=false bash lab/terraform/plan.sh; then exit 1; fi
grep -q 'key=dev/network/terraform.tfstate' calls
qa=$(cd lab/terraform && bash profile.sh)
[[ $qa == "Target: vnet-transfer-qa-eus2-001 / qa/transfer/eus2/001/network/terraform.tfstate" ]]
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
# A second workstation can connect with the selected profile and matching ID.
mkdir second
cp -R settings profiles *.sh backend.tf.example second/
cp profiles/standard.json second/deployment.json
sed 's/other-playground-sandbox/demo-playground-sandbox/g; s/dev-eus-002/dev-eus-001/g' sample > second/sample
network=vnet-aiops-dev-eus-001 bash second/shared-state.sh connect "$account"
grep -q 'key=dev/aiops/eus/001/network/terraform.tfstate' second/calls
grep -q '^plan ' second/calls
jq '.instance_number="000"' profiles/standard.json > second/deployment.json
if (cd second && bash profile.sh); then exit 1; fi
echo 'Shared backend shell tests passed.'
