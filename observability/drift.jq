def require($ok; $message): if $ok then . else error($message) end;
def lower: ascii_downcase;
def segment: split("/") | last;
def valid_subnet:
  (.name | type=="string" and length>0) and .provisioningState=="Succeeded" and
  (.networkSecurityGroup==null or
    (.networkSecurityGroup.id | type=="string" and
     test("^/subscriptions/[^/]+/resourceGroups/[^/]+/providers/Microsoft[.]Network/networkSecurityGroups/[^/]+$";"i")));

"/subscriptions/\($subscription)/resourceGroups/\($group)/providers/Microsoft.Network" as $base |
$mapping[0] as $rules |
def compare:
  (map({key:(.name|lower),value:.}) | from_entries) as $actual |
  [$rules | to_entries[] |
    ("snet-"+.key) as $name |
    (if .value then "nsg-"+.key+"-"+$suffix else null end) as $expected |
    $actual[$name] as $subnet |
    $subnet.networkSecurityGroup.id as $id |
    {subnet:$name,expected:$expected,observed:($id | if . then segment else null end),
     status:(if $subnet==null then "MISSING_SUBNET"
       elif $expected==null then (if $id==null then "PASS" else "UNEXPECTED_NSG" end)
       elif $id==null then "MISSING_NSG"
       elif ($id|lower)!=($base+"/networkSecurityGroups/"+$expected|lower) then "WRONG_NSG"
       else "PASS" end)}] +
  [.[] | select((.name|lower) as $n | [$rules|keys[]|"snet-"+.] | index($n)==null) |
    {subnet:.name,status:"UNEXPECTED_SUBNET",expected:null,observed:(.networkSecurityGroup.id|if . then segment else null end)}];

require(length==1; "Expected a single VNet response") | .[0] |
require((.id|lower)==($base+"/virtualNetworks/"+$vnet|lower) and
        (.location|lower)==$config[0].region and
        .addressSpace.addressPrefixes==[$config[0].address_space]; "Profile and Azure network do not match") |
require(.provisioningState=="Succeeded" and (.subnets|type=="array") and
        all(.subnets[];valid_subnet) and
        ((.subnets|unique_by(.name|lower)|length)==(.subnets|length));
        "Incomplete, duplicate or pending network data. Retry after verification.") |
require(($rules|length)>0 and all($rules[];type=="boolean") and $rules["remediation-test"]==true;
        "Invalid association baseline") |
.subnets as $live |
($live | compare) as $baseline |
(if $simulate then
   require(all($baseline[];.status=="PASS");"Existing drift. Inspect the live report before simulating.") |
   $live | map(if (.name|lower)=="snet-remediation-test" then .networkSecurityGroup=null else . end)
 else $live end) as $sample |
($sample|compare) as $checks |
[$checks[] | select(.status!="PASS") |
  {subnet,status,severity:(if .status=="UNEXPECTED_SUBNET" then "REVIEW" else "SEV3" end),
   action:(if $simulate then "Simulated only. Restore the expected link in memory."
     elif .status=="MISSING_NSG" then "Review Terraform plan for the missing association. Verify NSG rules first."
     elif .status=="WRONG_NSG" then "Compare full NSG IDs and review effective rules before replacement."
     else "Confirm ownership and intended design. Review Terraform plan before any change." end)}] as $findings |
{mode:(if $simulate then "SIMULATION" else "LIVE" end),vnet:$vnet,advisory_only:true,
 result:(if ($findings|length)>0 then "drift" else "match" end),checks:$checks,findings:$findings} |
if $simulate then
  ($live[]|select((.name|lower)=="snet-remediation-test")) as $original |
  ($sample|map(if (.name|lower)=="snet-remediation-test" then .networkSecurityGroup=$original.networkSecurityGroup else . end)) as $restored |
  require(($findings|length)==1 and $findings[0].status=="MISSING_NSG" and
          $findings[0].subnet=="snet-remediation-test" and ($restored|compare)==$baseline;
          "Simulation did not isolate and restore the expected association") |
  .simulation={live_baseline:"match",restore_check:"PASS"}
else . end
