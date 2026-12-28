include "priority";
def check($condition; $message): if $condition then . else error($message) end;
def ranks: [.triage.queue[].severity];
def rejected($env; $impact): try (prioritize($env; $impact) | false) catch true;

# Synthetic lab scenario. Include repeated warnings and a later success.
. as $report |
(.recent_failures[] | select(.class=="watcher_read_denied")) as $watcher |
(.latest_compliance.noncompliant[0]) as $storage |
{resource:$storage.resource,level:"Warning",policies:[{id:$storage.definition}]} as $warn |
.latest_compliance.noncompliant=[$storage,($storage + {definition:"network-rule",name:"Network rules"})] |
.ungrouped_findings=[$warn,$warn] |
.investigations=[{timeline:[$watcher,.recent_warnings[0],{status:"Succeeded"}]}] |
check((prioritize("sandbox";null) | ranks)==["SEV3","SEV3","REVIEW","SEV4"]; "sandbox order or duplicate warning") |
check((prioritize("production";null) | ranks)==["SEV3","SEV3","SEV3","REVIEW"]; "production visibility gap") |
check((prioritize("production";{kind:"widespread_outage",confirmed:true,evidence_ref:"synthetic-1"}) | ranks[0])=="SEV1"; "outage") |
check((prioritize("production";{kind:"significant_degradation",confirmed:true,evidence_ref:"synthetic-2"}) | ranks[0])=="SEV2"; "degradation") |
check(rejected("production";{kind:"widespread_outage",confirmed:false,evidence_ref:"test"}); "unconfirmed impact") |
check(rejected("production";{kind:"widespread_outage",confirmed:true}); "missing evidence") |
check(rejected("invalid";null); "unknown environment") |
check(($report.triage.advisory_only and $report.triage.service_impact=="unknown" and $report.triage.environment=="sandbox"); "live defaults") |
check(($report|ranks|all(.!="SEV1" and .!="SEV2")); "escalated from logs alone") |
.latest_compliance.noncompliant=[] | .investigations=[] | .ungrouped_findings=[] |
.by_operation=[{status:"Succeeded"}] |
check((prioritize("sandbox";null)|ranks)==["INFO"]; "success") |
check((.coverage="empty"|prioritize("sandbox";null)|ranks)==["REVIEW"]; "empty data") |
check((.possibly_truncated=true|prioritize("sandbox";null)|ranks)==["REVIEW"]; "partial data") |
check((.latest_compliance={status:"unavailable"}|prioritize("sandbox";null)|ranks)==["REVIEW"]; "unavailable compliance") |
true
