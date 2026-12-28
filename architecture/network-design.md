# Network design and security rules

[Deployment runbook](../runbooks/new-environment.md) · [Terraform configuration](../terraform/main.tf) · [Naming and tags](../standards/operations.md)

The table records the original CLI and Terraform deployments. A [new Terraform sandbox](../runbooks/deployment-profiles.md) uses instance `001` in an empty group, the same subnet layout as the Terraform column and the selected profile’s address space. The original Terraform deployment keeps `002`.

The lab separates a management area, an application tier and a data tier. A larger range is reserved for a future Kubernetes exercise. A fifth subnet keeps recovery experiments separate. All five belong to one East US virtual network (VNet). No connection between the two lab VNets is configured.

| Property | Earlier Azure CLI exercise | Terraform exercise |
| --- | --- | --- |
| VNet | `vnet-aiops-dev-eus-001` | `vnet-aiops-dev-eus-002` |
| Address space | `10.10.0.0/16` | `10.20.0.0/16` |
| Ownership | Manual CLI commands | Terraform network state in Azure Blob Storage (shared setup) |
| Rebuilt by the runbook | No | Yes |

## Subnet inventory

CIDR notation describes a range of addresses. A /24 contains 256 addresses and a /20 contains 4,096 before reservations. The larger AKS range leaves room for future nodes and pods. Its final size depends on the cluster networking model. The ranges are lab choices. Check for overlap before connecting networks.

| Subnet | CLI range | Terraform range | Terraform NSG | Intended use |
| --- | --- | --- | --- | --- |
| snet-management | 10.10.1.0/24 | 10.20.1.0/24 | nsg-management-dev-eus-002 | Administrative clients |
| snet-application | 10.10.2.0/24 | 10.20.2.0/24 | nsg-application-dev-eus-002 | Application services |
| snet-data | 10.10.3.0/24 | 10.20.3.0/24 | nsg-data-dev-eus-002 | Database exercise |
| snet-remediation-test | 10.10.4.0/24 | 10.20.4.0/24 | nsg-remediation-test-dev-eus-002 | Isolated test target |
| snet-aks | 10.10.16.0/20 | 10.20.16.0/20 | nsg-aks-dev-eus-002 (unattached) | Reserved for Azure Kubernetes Service |

The **AKS NSG is deliberately unattached** and has no custom rules. Keep this subnet empty until cluster requirements are defined. The earlier Bash repair script expects a different NSG name and must stay scoped to its original CLI lab.

## Which connections can start?

The arrows represent the four inbound exceptions on destination subnets. They describe allowed paths, not deployed servers or verified connectivity.

```mermaid
flowchart TD
    M["Management"] -->|SSH 22| A["Application"]
    K["Reserved AKS range"] -->|HTTPS 443| A
    A -->|SQL 1433| D["Data"]
    K -->|SQL 1433| D
```

| Destination NSG | Priority | Rule | Source | TCP port |
| --- | ---: | --- | --- | ---: |
| Application | 100 | Allow-Mgmt-SSH | Management | 22 |
| Application | 110 | Allow-AKS-HTTPS | AKS range | 443 |
| Data | 100 | Allow-App-SQL | Application | 1433 |
| Data | 110 | Allow-AKS-SQL | AKS range | 1433 |

Each attached NSG also has a priority 4000 `Deny-All-Inbound` rule covering all protocols, addresses and ports. Lower numbers run first within each NSG. Management and remediation have no inbound exceptions. For example, a new SQL request from management to data would hit the deny rule. Replies to allowed connections are stateful. This lab defines no custom outbound restrictions. Review platform probes, private endpoint policies and access requirements before introducing services.

## Reviewing a change

Update the subnet map and allowed paths in [main.tf](../terraform/main.tf), this inventory, and the [mock tests](../terraform/tests/network.tftest.hcl) together. Document who needs access, which service receives it and why. Review the plan for address changes or replacements before applying. Keep the existing ranges if they are already in use.

[Azure NSG rule processing](https://learn.microsoft.com/en-us/azure/virtual-network/network-security-groups-overview) · [Private endpoint policies](https://learn.microsoft.com/en-us/azure/private-link/disable-private-endpoint-network-policy)
