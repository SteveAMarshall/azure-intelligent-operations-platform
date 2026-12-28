include "policies";
. + {
  latest_compliance: (
    if $states[0]==null then {status:"unavailable"}
    else {status:"queried",noncompliant:[$states[0][] |
      {resource:(.resource|split("/")|last),time,definition,name:(.definition|policy_name),state,
       action:(if .definition=="6edd7eda-6dd8-40f7-810d-67160c639cd9" then "Review private endpoint and DNS routing before restricting backend access."
         elif .definition=="2a1a9cdf-e04d-429a-8416-3bfb72a1b26f" then "Verify allowed networks and Terraform access before changing firewall rules."
         else "Review the definition and resource with its owner." end)}]}
    end),
  current_user_rbac: (
    if $roles[0]==null then {status:"unavailable"}
    else {status:"queried",assignments:[$roles[0][] |
      {role,scope:(if (.scope|ascii_downcase|endswith("/resourcegroups/"+($group|ascii_downcase))) then "sandbox_group"
        elif (.scope|test("^/subscriptions/[^/]+$";"i")) then "subscription" else "other" end)}] }
    end)
}
| if any(.recent_failures[], .investigations[].timeline[]; .class=="watcher_read_denied") then
    .current_user_rbac.interpretation = (
      if (.current_user_rbac.assignments|length)>0 and all(.current_user_rbac.assignments[]; .scope=="sandbox_group")
      then "Only sandbox group assignments visible. Check for a separate NetworkWatcherRG or policy override."
      else "Verify the original caller's Network Watcher read permission at the target group." end)
  else . end
