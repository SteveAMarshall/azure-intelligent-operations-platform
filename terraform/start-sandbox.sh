#!/usr/bin/env bash
# A new sandbox needs storage before network initialization.
set -euo pipefail
umask 077
cd "$(dirname "$0")"
source ./sandbox.sh
existing=$(az resource list -g "$group" --query "[?type=='Microsoft.Network/virtualNetworks' || type=='Microsoft.Network/networkSecurityGroups' || starts_with(name, 'staiopstf')].name" -o tsv)
[[ -z "$existing" && ! -s ../bootstrap/terraform.tfstate && ! -f backend.tf && ! -s terraform.tfstate && ! -s .terraform/terraform.tfstate ]] || {
  echo "Existing deployment or state. See runbooks/shared-state.md before proceeding."
  exit 1
}
if [[ ! -e deployment.json ]]; then
  cp profiles/standard.json deployment.json
fi
source ./profile.sh
bash shared-state.sh bootstrap
bash shared-state.sh fresh
bash plan.sh
