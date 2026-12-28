if type != "array" then error("Expected an event list") else . end
| length as $received
| map(select((.operation // "") | test("^Microsoft\\.(Network|Storage)/"; "i")))
| . as $events
| map(select(((.status // "") | ascii_downcase) == "failed")) as $failures
| {
    window: "1h",
    returned_events: $received,
    possibly_truncated: ($received >= 1000),
    relevant_events: length,
    failed_events: ($failures | length),
    by_operation: (group_by([.operation,.status]) |
      map({operation: .[0].operation, status: (.[0].status // "unknown"), events:length})),
    recent_failures: ($failures | sort_by(.time) | reverse | .[:5] | map({time,operation}))
  }
