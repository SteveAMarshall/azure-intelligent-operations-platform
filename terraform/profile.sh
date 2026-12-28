# Source from the network directory. No subscription changes or Azure writes.
profile=profiles/legacy.json
if [[ -f deployment.json ]]; then profile=deployment.json; fi
# Check the fields before interpolating names into Azure queries or opening state.
identity=$(jq -er --slurpfile catalog settings/catalog.json '
  $catalog[0] as $c |
  select((keys == ["address_space","application","environment","instance_number","region","tags"]) and
    (.application | test("^[a-z][a-z0-9]{1,19}\\z")) and
    (.instance_number | test("^[0-9]{3}\\z") and . != "000") and
    (.address_space | test("^10[.](0|[1-9][0-9]?|1[0-9]{2}|2[0-4][0-9]|25[0-5])[.]0[.]0/16\\z") and . != "10.10.0.0/16") and
    (.tags | keys == ["Application","BusinessUnit","CostCenter","Owner"] and
      all(.[]; type=="string" and test("[^[:space:]]") and length<=256)) and
    $c.environments[.environment] and $c.regions[.region]) |
  [.application,.environment,$c.regions[.region],.instance_number] | @tsv
' "$profile") || { echo "Invalid deployment profile: $profile" >&2; exit 1; }
[[ $identity != *$'\n'* ]] || exit 1
read -r app env_code region_code instance <<< "$identity"
suffix="$env_code-$region_code-$instance"
expected_vnet="vnet-$app-$suffix"
key="$env_code/$app/$region_code/$instance/network/terraform.tfstate"
if [[ $expected_vnet == vnet-aiops-dev-eus-002 ]]; then
  key=dev/network/terraform.tfstate
fi
echo "Target: $expected_vnet / $key"
