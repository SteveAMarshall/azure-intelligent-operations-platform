# Automation, reliability and interviews

Phase status lives in the [training tracker](../TRAINING_TRACKER.md). Tutors follow [AGENTS.md](../../AGENTS.md).

This folder holds later work for P01–P08. Existing Azure Terraform stays in [`terraform/`](../../terraform/README.md) and [`bootstrap/`](../../bootstrap/main.tf). P02 belongs in an isolated practice repository, not as an unsolicited change to this lab's validation workflow.

## Exercises

| ID | Observable result |
| --- | --- |
| P01 | Recreate the AWS network in Terraform using a reusable module and separate lab state. Review plan, apply in sandbox, verify a clean second plan and clean up. |
| P02 | Build a GitHub Actions workflow in an isolated practice repo. Demonstrate failed and successful validation. Explain approval gates and short-lived cloud authentication. |
| P03 | Package the service with Helm. Render and lint the chart, install two versions and roll back. Verify the response after each step. |
| P04 | Sync a test namespace with Argo CD. Introduce harmless drift and observe reconciliation. Revert a bad Git change and verify recovery. |
| P05 | Scrape application metrics with Prometheus and graph request rate, errors and latency in Grafana. Define a measurable availability SLO and calculate its error budget. |
| P06 | Trigger an alert with controlled errors. Measure detection and recovery time. Write a short incident review covering customer impact, evidence, owner and preventive action. |
| P07 | Restore synthetic data from backup into a separate target. Measure recovery time and data loss against stated objectives. Estimate monthly cost and identify the largest cost driver. |
| P08 | Rebuild the service from the runbook. Present a five-minute architecture review and answer three interview questions about deployment risk, outage response and AWS platform choice. Record gaps and repeat weak sections. |

Search Pluralsight for Terraform on AWS, GitHub Actions, Helm, Argo CD, Prometheus and Grafana. Use the module matching the current exercise.

Never commit Terraform state, saved plans, cloud credentials, or kubeconfig files.
