#!/usr/bin/env bash
# Run from the sandbox in Azure Cloud Shell (Bash).
set -euo pipefail
cd "$(dirname "$0")"
source ./sandbox.sh
if [[ ! -f backend.tf ]]; then
  echo "Shared backend required. Use start-sandbox.sh for a new sandbox or see runbooks/shared-state.md."
  exit 1
fi
ALLOW_INITIAL_PLAN=yes bash shared-state.sh verify
terraform fmt -check -recursive
terraform validate
terraform test
terraform plan -lock-timeout=30s -input=false -out=lab.tfplan
