# Lab 02 · Azure networking with Terraform

**[Open the complete beginner runbook](../runbooks/new-environment.md)** for sandbox access, tools, setup, plan review, deployment, troubleshooting and cleanup. Start in a browser. No software installation is required on your computer.

| File | Purpose |
| --- | --- |
| [main.tf](main.tf) | Existing group lookup, ten tags, subnet ranges, rules and associations |
| [versions.tf](versions.tf) | Terraform 1.7 to below 2.0 and AzureRM 4.x |
| [.terraform.lock.hcl](.terraform.lock.hcl) | Selected provider version and checksums |
| [plan.sh](plan.sh) | Checks the sandbox and prepares a saved plan without applying it |
| [tests/network.tftest.hcl](tests/network.tftest.hcl) | Two mock tests covering the network and group validation |

A clean deployment creates 23 managed objects. In the recorded sandbox exercise, both mock tests passed, Terraform added 23 objects with no changes or deletions, and the next plan reported no changes. The original CLI network remained in place.

**State is local.** Keep the working directory and Cloud Shell session open until cleanup. The provider lock file is separate from Terraform state. Never run the Lab 01 remediation script on this network.

## Check the code on a Mac

Use a local clone of the `lab/terraform-network` branch. Open the repository folder in VS Code, then choose **Terminal → New Terminal**. From the repository root, run the block below. If your prompt already ends in `terraform`, skip the first line.

~~~bash
cd terraform
terraform init -lockfile=readonly &&
terraform fmt -check -recursive &&
terraform validate &&
terraform test
~~~

The first initialization needs internet access to download AzureRM. The two tests use a mock provider. They do not need an Azure login or the Azure CLI. Expect **2 passed, 0 failed**. Keep actual deployments in the original Cloud Shell session while it holds the only state.

### Troubleshoot a provider checksum mismatch

The lock file covers Linux Cloud Shell (`linux_amd64`), Intel Macs (`darwin_amd64`) and Apple Silicon (`darwin_arm64`). Check `terraform version` for your platform. If your checkout predates the fix, use `git status` and, with a clean working tree on the lab branch, `git pull --ff-only`. Repeat the checks above.

When intentionally maintaining the supported platforms, run these commands from the Terraform directory.

~~~bash
terraform providers lock -platform=linux_amd64 -platform=darwin_amd64 -platform=darwin_arm64 &&
git diff -- .terraform.lock.hcl
~~~

Verify the expected HashiCorp signer and provider version. Review any additions before committing. An up-to-date checkout should need no change. If a checksum still fails, stop and investigate the provider source and cache. Never remove the lock file or disable verification to suppress a mismatch.

[HashiCorp provider lock reference](https://developer.hashicorp.com/terraform/cli/commands/providers/lock)

[Network design](../architecture/network-design.md) · [Operating standards](../standards/operations.md)
