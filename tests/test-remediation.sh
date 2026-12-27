#!/usr/bin/env bash
# Offline tests. The script under test sees only the temporary az stub.
set -eu
cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ln -s "$(command -v date)" "$tmp/date"
cat > "$tmp/az" <<'MOCK'
#!/bin/bash
set -eu
echo "$*" >> "$LAB/calls"
case "$*" in
  "network nsg show "*)
    [[ $CASE != missing-nsg ]] || exit 3
    echo /mock/nsg ;;
  "network vnet subnet show "*)
    [[ $CASE != read-error ]] || exit 4
    if [[ -f $LAB/attached ]]; then
      echo /MOCK/NSG
    elif [[ $CASE == conflict ]]; then
      echo /mock/other
    fi ;;
  "network vnet subnet update "*)
    [[ $* == *"--name snet-remediation-test --network-security-group /mock/nsg "* ]] || exit 7
    [[ $CASE != write-error ]] || exit 5
    if [[ $CASE != mismatch ]]; then : > "$LAB/attached"; fi ;;
  *) exit 6 ;;
esac
MOCK
chmod +x "$tmp/az"
check() {
  local rc=0 writes
  : > "$tmp/calls"
  if [[ $1 != repeat ]]; then rm -f "$tmp/attached"; fi
  PATH="$tmp" CASE="$1" LAB="$tmp" RG=mock VNET=mock /bin/bash scripts/network-remediation.sh > "$tmp/log" 2>&1 || rc=$?
  writes=$(grep -c '^network vnet subnet update ' "$tmp/calls" || true)
  if [[ $rc != "$2" || $writes != "$3" ]] || ! grep -qF "$4" "$tmp/log"; then
    echo "FAIL $1"; cat "$tmp/log" "$tmp/calls"; exit 1
  fi
  echo "PASS $1 (exit $rc, updates $writes)"
}
check repair 0 1 'Configuration restored'
check repeat 0 0 'No action required'
check conflict 1 0 'Unexpected NSG'
check missing-nsg 1 0 'Target: snet-remediation-test'
check read-error 1 0 'Target: snet-remediation-test'
check write-error 1 1 'Remediation failed'
check mismatch 1 1 'Verification failed'
