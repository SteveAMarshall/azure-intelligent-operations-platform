include "policies";
def decode: if type=="string" then try fromjson catch null else . end;
def policy_details:
  (.policies | decode) as $items |
  if ($items|type)=="array" then
    [$items[] | objects |
      (.policyDefinitionName // .policyDefinitionId // "" | split("/") | last) as $id |
      {id:$id,name:($id|policy_name),effect:.policyDefinitionEffect}]
  else [] end;

# Avoid publishing arbitrary provider text, resource IDs, claims or credentials.
def diagnosis:
  ([.error,.detail] | tostring | ascii_downcase) as $text |
  if ($text|contains("did not have permissions to get")) and
     ($text|contains("microsoft.network/networkwatchers")) then
    {class:"watcher_read_denied",reason:"Caller lacked permission to read Microsoft.Network/networkWatchers",
     action:"Check caller scope and the policy target group. Network Watcher availability is unknown."}
  elif ($text|test("authorizationfailed|forbidden|did not have permissions|not authorized")) then
    {class:"access_denied",action:"Check caller, operation and target scope with the administrator."}
  elif .category=="Policy" then
    {class:"policy_evaluation_failed",action:"Inspect the policy event and check the latest compliance state."}
  else
    {class:"resource_operation_failed",action:"Inspect the operation and verify current resource health before retrying."}
  end;
def event:
  {time,operation,status,level,category,correlation,
   resource:(.resource // "" | split("/") | last),policies:policy_details}
  + (if (.status // "" | ascii_downcase)=="failed" then diagnosis else {} end);

if type != "array" then error("Expected an event list") else . end
| length as $received
| map(select(.category=="Policy" or ((.operation // "") | test("^Microsoft\\.(Network|Storage)/"; "i"))) | event)
| sort_by(.time)
| map(select((.status // "" | ascii_downcase)=="failed")) as $failures
| map(select(.level=="Warning")) as $warnings
| {
    window:$window,returned_events:$received,possibly_truncated:($received>=1000),
    coverage:(if $received==0 then "empty" elif length==0 then "no_matching_events" else "observed" end),
    relevant_events:length,failed_events:($failures|length),warning_events:($warnings|length),
    by_operation:(group_by([.operation,.status]) |
      map({operation:.[0].operation,status:(.[0].status // "unknown"),events:length})),
    failure_classes:($failures | group_by(.class) |
      map({class:.[0].class,count:length,action:.[0].action,latest:.[-1].resource})),
    ungrouped_findings:map(select((.correlation // "")=="" and (has("class") or .level=="Warning"))),
    recent_failures:($failures|reverse|.[:5]),
    recent_warnings:($warnings|reverse|.[:5]),
    investigations:(group_by(.correlation) |
      map(select(.[0].correlation != null and .[0].correlation != "" and
        any(.[]; has("class") or .level=="Warning")) |
        {correlation:.[0].correlation,timeline:sort_by(.time)}))
  }
