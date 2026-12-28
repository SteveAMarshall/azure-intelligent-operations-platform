# Pure rules. Live collection calls prioritize("sandbox"; null) only.
def item($severity; $source; $resource; $title; $action):
  {severity:$severity, source:$source, resource:$resource, title:$title, action:$action};

# Optional, independently confirmed impact is an offline exercise.
def impact_item($impact):
  if $impact==null then empty
  elif $impact.confirmed!=true or (($impact.evidence_ref // "") | test("\\S") | not)
    then error("Confirmed impact requires an evidence reference")
  elif $impact.kind=="widespread_outage" then
    item("SEV1";"impact";"service";"Confirmed widespread outage";"Escalate immediately to incident command.")
  elif $impact.kind=="significant_degradation" then
    item("SEV2";"impact";"service";"Confirmed significant degradation";"Engage the on-call team urgently and verify affected workflows.")
  else error("Unknown impact kind") end;

def findings($env):
  . as $report |
  (.latest_compliance.noncompliant // []) as $states |
  ($states[] | select(.state=="NonCompliant") |
    item("SEV3";"policy_state";.resource;(.name // .definition // "Unidentified policy");
      ((if $env=="production" then "Request prompt security review. " else "Schedule review. " end) + .action))
    + {definition:.definition}),
  ((.investigations[].timeline[], .ungrouped_findings[]) |
    . as $event |
    if .class=="watcher_read_denied" then
      item((if $env=="production" then "SEV3" else "SEV4" end);
           "activity";.resource;"Network Watcher read denied";.action)
    elif .class then
      item("REVIEW";"activity";.resource;(.operation // .class);.action)
    elif .level=="Warning" then
      (if (.policies|length)>0 then .policies[] else {} end) as $policy |
      # Fold a matching historical warning into the latest confirmed finding.
      select(($event.resource != null and $policy.id != null and
        any($states[]; .state=="NonCompliant" and .resource==$event.resource and
            .definition==$policy.id)) | not) |
      item("REVIEW";"warning";.resource;($policy.name // $policy.id // .operation // "Unidentified warning");
           "Check current policy state and applicability before acting.")
      + {definition:$policy.id}
    else empty end),
  (if .coverage!="observed" or .possibly_truncated then
     item("REVIEW";"coverage";"Activity Log";"Limited activity evidence";"Check the window, filters and result cap.")
   else empty end),
  (["latest_compliance","current_user_rbac"][] as $key |
    select($report[$key].status=="unavailable") |
    item("REVIEW";"coverage";$key;"Diagnostic read unavailable";"Verify access with the environment owner."));

def prioritize($env; $impact):
  if $env!="sandbox" and $env!="production" then error("Unknown environment") else . end |
  [impact_item($impact), findings($env)] as $items |
  (if ($items|length)==0 and .coverage=="observed" and
      any(.by_operation[]; .status=="Succeeded") then
     [item("INFO";"activity";"Activity Log";"Successful operation observed";"Record the observation. Service health remains unverified.")]
   elif ($items|length)==0 then
     [item("REVIEW";"activity";"Activity Log";"No successful completion observed";"Verify operation outcomes.")]
   else $items end
   | unique_by([.severity,.source,.resource,.definition,.title,.action])
   | sort_by(.severity as $s | ["SEV1","SEV2","SEV3","REVIEW","SEV4","INFO"] | index($s))) as $queue |
  . + {triage:{environment:$env,advisory_only:true,
               service_impact:($impact.kind // "unknown"),queue:$queue}};
