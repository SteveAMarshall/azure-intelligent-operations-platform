#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
unset ARM_SUBSCRIPTION_ID TF_VAR_resource_group_name
export PATH="$tmp:$PATH" fixture="$tmp/vnet" calls="$tmp/commands"
cat > "$tmp/az" <<'MOCK'
#!/usr/bin/env bash
echo "$*" >> "$calls"
case "$*" in
  "account show "*) echo '{"name":"P9-Real Hands-On Labs","id":"demo","state":"Enabled"}' ;;
  "group list "*) echo demo-playground-sandbox ;;
  "network vnet show --subscription demo --resource-group demo-playground-sandbox --name $network --output json")
    cat "$fixture"
    exit "${fail_read:-0}" ;;
  *) exit 77 ;;
esac
MOCK
chmod +x "$tmp/az"
base=/subscriptions/demo/resourceGroups/demo-playground-sandbox/providers/Microsoft.Network
build_fixture() {
  export network="vnet-$1-$2"
  jq -n --arg base "$base" --arg name "$network" --arg suffix "$2" --arg region "$3" --arg cidr "$4" '
    {id:($base+"/virtualNetworks/"+$name),location:$region,addressSpace:{addressPrefixes:[$cidr]},
     provisioningState:"Succeeded",subnets:(["management","application","data","remediation-test","aks"] |
       map({name:("snet-"+.),provisioningState:"Succeeded",networkSecurityGroup:
         (if .=="aks" then null else {id:($base+"/networkSecurityGroups/nsg-"+.+"-"+$suffix)} end)}))}' > "$tmp/clean"
  cp "$tmp/clean" "$fixture"
}
check() {
  local expected=$1 status=0
  shift
  bash drift.sh "$@" > "$tmp/report" 2>"$tmp/log" || status=$?
  if [[ $status != "$expected" ]]; then
    cat "$tmp/log" "$tmp/report" >&2
    echo "Expected $expected, got $status for $*" >&2
    exit 1
  fi
}
build_fixture transfer qa-eus2-001 eastus2 10.30.0.0/16
check 0 qa
build_fixture aiops dev-eus-002 eastus 10.20.0.0/16
check 0 legacy
build_fixture aiops dev-eus-001 eastus 10.20.0.0/16
check 0 standard --json
jq -e '.mode=="LIVE" and .result=="match" and (.checks|length)==5 and .findings==[]' "$tmp/report" >/dev/null
check 2 standard --simulate --json
jq -e '.mode=="SIMULATION" and .simulation.restore_check=="PASS" and
  [.findings[].subnet]==["snet-remediation-test"] and .findings[0].status=="MISSING_NSG"' "$tmp/report" >/dev/null
check 2 standard --simulate
grep -q 'In-memory restore check: PASS' "$tmp/report"
cmp "$tmp/clean" "$fixture"
check 0 standard
jq '.subnets[0].networkSecurityGroup.id |= ascii_downcase' "$tmp/clean" > "$fixture"
check 0 standard
jq '.subnets[0].networkSecurityGroup.id |= sub("/demo/";"/elsewhere/") |
  .subnets[1].networkSecurityGroup=null | .subnets[4].networkSecurityGroup=.subnets[2].networkSecurityGroup |
  del(.subnets[2]) | .subnets+=[{name:"extra",provisioningState:"Succeeded"}]' "$tmp/clean" > "$fixture"
check 2 standard --json
jq -e '[.findings[].status]|sort==["MISSING_NSG","MISSING_SUBNET","UNEXPECTED_NSG","UNEXPECTED_SUBNET","WRONG_NSG"]' "$tmp/report" >/dev/null
check 1 standard --simulate
for change in '.id="wrong"' '.subnets=null' '.subnets+=.subnets' '.subnets[0].networkSecurityGroup={}' '.provisioningState="Updating"' '.addressSpace.addressPrefixes=[]'; do
  jq "$change" "$tmp/clean" > "$fixture"
  check 1 standard
  [[ ! -s "$tmp/report" ]]
done
cp "$tmp/clean" "$fixture"
fail_read=2 check 1 standard
[[ ! -s "$tmp/report" ]]
check 1 invalid
ARM_SUBSCRIPTION_ID=other check 1 standard
if grep -Ev '^(account show |group list |network vnet show )' "$calls"; then exit 1; fi
echo "Read-only subnet drift tests passed."
