#!/usr/bin/env bash
# A new sandbox needs storage before network initialization.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
source ./sandbox.sh
existing=$(az resource list -g "$group" --query "[?ends_with(name, '-dev-eus-002')].name" -o tsv)
[[ -z "$existing" && ! -s terraform.tfstate && ! -s .terraform/terraform.tfstate ]] || {
  echo "Existing deployment or state. See runbooks/shared-state.md before proceeding."
  exit 1
}
bash shared-state.sh bootstrap
bash shared-state.sh fresh
bash plan.sh
