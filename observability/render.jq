# Keep terminal output single-line per record, even for external labels.
def clean: gsub("[\\x00-\\x1F\\x7F-\\x9F]"; " ");
def class_label:
  ({"watcher_read_denied":"Network Watcher read denied",
    "access_denied":"Access denied",
    "resource_operation_failed":"Resource operation failed",
    "policy_evaluation_failed":"Policy evaluation failed"}[.class] // .class);
def policies: [.policies[] | .name // .id // "unresolved policy"] | join(", ");
def line:
  "  \(.time // "?")  \(.status // "?") / \(.level // "?")  \(.resource // "?")  \(.operation // "?")"
  + (if (.policies|length)>0 then "  | \(policies)" else "" end)
  + (if .class then "  | \(.reason // .class)" else "" end);
def limit_rows:
  if $format=="summary" and length>5 then .[:5][], {more:(length-5)} else .[] end;
def compliance:
  if .latest_compliance==null then "Compliance and roles    Not requested. Add --diagnose."
  elif .latest_compliance.status!="queried" then "Compliance    Unavailable. Check Policy Insights access."
  else .latest_compliance.noncompliant as $rows |
    "Latest policy state    \($rows|length) noncompliant records",
    ($rows | limit_rows |
      if .more then "  + \(.more) more. Use --format detailed."
      else "  \(.resource)  | \(.name // .definition // "Unknown policy")",
        (if $format=="detailed" then "    \(.time // "?")  \(.definition // "?")" else empty end),
        "    \(.action)" end)
  end;
def roles:
  if .current_user_rbac==null then empty
  elif .current_user_rbac.status!="queried" then "Current user roles    Unavailable. Check directory and RBAC read access."
  else .current_user_rbac.assignments as $rows |
    "Current user roles    \($rows|length) visible assignments",
    ($rows | limit_rows | if .more then "  + \(.more) more. Use --format detailed."
      else "  \(.role // "Unknown role")  | \(.scope | gsub("_"; " "))" end)
  end,
  (.current_user_rbac.interpretation // empty);
def priorities:
  "Recommended order  |  \(.triage.environment)  |  Service impact: \(.triage.service_impact)",
  (.triage.queue | limit_rows |
    if .more then "  + \(.more) more. Use --format detailed."
    else "  \(.severity)  \(.title)  |  \(.resource // "?")", "    \(.action)" end);
def details:
  "", "Operations by status",
  (.by_operation[] | "  \(.events)  \(.status)  \(.operation)"),
  (.investigations[] | "", "Correlation \(.correlation)", (.timeline[] | line)),
  (if (.ungrouped_findings|length)>0 then "", "Findings without a correlation ID",
     (.ungrouped_findings[] | line) else empty end);
(
  "Azure lab diagnostics  |  \(.window)  |  Read only",
  "Activity    \(.relevant_events) matching / \(.returned_events) returned    \(.failed_events) failed    \(.warning_events) warnings",
  (if .coverage=="empty" then "No events returned. Check the sandbox, time window and ingestion delay."
   elif .coverage=="no_matching_events" then "No matching network, storage or policy events." else empty end),
  (if .possibly_truncated then "Incomplete coverage possible. Repeat with shorter windows." else empty end),
  "", priorities, "",
  (if $format=="detailed" then
     (.failure_classes[] | "  \(class_label) (\(.count))  |  Latest resource: \(.latest // "?")"),
     compliance
   elif .latest_compliance.status=="queried" then
     "Latest policy state    \(.latest_compliance.noncompliant|length) noncompliant records"
   else compliance end),
  roles,
  (if $format=="detailed" then details else empty end)
) | clean
