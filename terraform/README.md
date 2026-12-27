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

[Network design](../architecture/network-design.md) · [Operating standards](../standards/operations.md)
