# Lab 02 · Rebuild the network with Terraform

Start in Azure Cloud Shell (Bash) in the Pluralsight sandbox. Use Terraform 1.7 or newer within the 1.x series. From this directory run `bash plan.sh`. It checks the subscription name, selects the single playground resource group, initializes the locked provider, validates configuration, runs mock tests and saves a plan. It never runs apply.

## Read the plan

Expect **23 to add, 0 to change, 0 to destroy** on a fresh run. Stop on unexpected changes or name collisions. The existing resource group is a data source. The original CLI network and its NSGs remain outside this Terraform state.

| Resource | Count | Purpose |
| --- | ---: | --- |
| Virtual network | 1 | East US, 10.20.0.0/16, suffix 002 |
| Subnets | 5 | Management, application, data, AKS and remediation test |
| Network security groups | 5 | One per subnet, including an unattached AKS group |
| Inbound rules | 8 | Four narrow TCP allows and four deny rules at priority 4000 |
| Associations | 4 | All except AKS, pending cluster design |

Look for the ten tags on the VNet and all five security groups. ManagedBy is Terraform. AutoShutdown is only a label. The resource group retains its own tags. The AKS range is reserved and should stay empty. The original remediation script targets different NSG names, so do not run it against this network.

## After review

Use the same session and directory. Confirm the subscription again. The shell script exports variables only to its children. For follow-up Terraform commands set them in your shell.

```bash
export ARM_SUBSCRIPTION_ID=$(az account show --query id -o tsv)
export TF_VAR_resource_group_name=$(az group list --query "[?ends_with(name, '-playground-sandbox')].name" -o tsv)
```

Only after checking the plan, use `terraform apply lab.tfplan` to deploy. A saved plan applies immediately. Run `terraform plan` again and expect no changes. Keep local state until cleanup. In this ephemeral lab, review `terraform plan -destroy` and run `terraform destroy` before closing Cloud Shell. Never commit state or plan files. If state is lost, do not blindly recreate or import existing resources.
