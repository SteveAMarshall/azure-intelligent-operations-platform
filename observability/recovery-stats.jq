# Pass only completed incident.json reports. A repair never changes the original outcome.
map(select(.mode=="run" and (.verified_success|type=="boolean"))) as $runs |
($runs|length) as $total |
($runs|map(select(.verified_success))|length) as $passed |
{evaluated_runs:$total,verified_runs:$passed,escalations:($total-$passed),
 verified_success_percent:(if $total>0 then 100*$passed/$total else null end),
 verified_manual_repairs:(map(select(.mode=="repair" and .verified_success==true))|length),
 excluded_reports:(length-$total)}
