#!/usr/bin/env bash
# Inspect the network without touching Terraform state or changing Azure.
set -euo pipefail
cd "$(dirname "$0")/../terraform"
usage() {
  echo 'Usage: bash drift.sh standard|legacy|qa|deployment [--simulate] [--json]' >&2
  exit 1
}
case ${1:-} in
  standard|legacy|qa) selected="profiles/$1.json" ;;
  deployment) selected=deployment.json ;;
  *) usage ;;
esac
shift
simulate=false
format=text
if [[ ${1:-} == --simulate ]]; then simulate=true; shift; fi
if [[ ${1:-} == --json ]]; then format=json; shift; fi
[[ $# == 0 ]] || usage
[[ -f $selected ]] || { echo "Missing profile: $selected" >&2; exit 1; }

# Stage a private copy for the same profile validator used during provisioning.
# Never replace an operator's deployment.json or use an implicit legacy profile.
umask 077
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/settings"
cp settings/catalog.json "$tmp/settings/"
cp "$selected" "$tmp/deployment.json"
root=$PWD
cd "$tmp"
source "$root/profile.sh" >&2
cd "$root"
source ./sandbox.sh >&2
started=$SECONDS
az network vnet show --subscription "$lab_id" --resource-group "$group" \
  --name "$expected_vnet" --output json |
  jq -se --arg subscription "$lab_id" --arg group "$group" --arg vnet "$expected_vnet" \
    --arg suffix "$suffix" --argjson simulate "$simulate" \
    --slurpfile config "$tmp/deployment.json" --slurpfile mapping settings/associations.json \
    -f ../observability/drift.jq > "$tmp/report" || exit 1

jq --argjson elapsed "$((SECONDS-started))" --arg at "$(date -u +%FT%TZ)" \
  '. + {checked_at:$at,scan_seconds:$elapsed}' "$tmp/report" > "$tmp/result"
if [[ $format == json ]]; then
  cat "$tmp/result"
else
  jq -r '
    "\(.mode)  |  \(.vnet)  |  Read only  |  \(.checked_at)",
    (.checks[] | "\(.status)  \(.subnet)  expected=\(.expected // "none")  observed=\(.observed // "none")"),
    "Result: \(.result)   Findings: \(.findings|length)   Scan: \(.scan_seconds)s",
    (.findings[] | "\(.severity)  \(.subnet)  \(.action)"),
    (if .simulation then "In-memory restore check: \(.simulation.restore_check). Azure was unchanged." else empty end)
    | gsub("[\\x00-\\x1f\\x7f-\\x9f]";" ")' "$tmp/result"
fi
if jq -e '.result=="drift"' "$tmp/result" >/dev/null; then exit 2; fi
