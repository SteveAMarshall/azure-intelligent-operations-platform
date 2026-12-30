# AWS

Phase status lives in the [training tracker](../TRAINING_TRACKER.md). Tutors follow [AGENTS.md](../../AGENTS.md).

This folder holds AWS lab notes and sanitized evidence for W01–W07. Use a Pluralsight or A Cloud Guru AWS sandbox whenever the subscription allows it. Sandboxes expire after about four hours. Do not leave a personal EKS control plane running; that charge is about $73 per month before worker nodes. Use a personal paid account only with Steve's explicit approval and a cleanup plan.

## Exercises

| ID | Observable result |
| --- | --- |
| W01 | Check Pluralsight AWS sandbox availability, region, expiry and restrictions. Verify caller identity privately. Explain temporary roles and least privilege. Record only a sanitized environment label. |
| W02 | Sketch and create a VPC with two availability zones and public and private subnets. Verify routing and security groups. Explain which paths reach the internet and why. |
| W03 | Launch a sandbox compute instance with a restricted role. Test one allowed and one denied action against lab storage. Verify the evidence and terminate the instance. |
| W04 | Configure a lab load balancer and auto scaling group. Observe healthy targets, replace one instance and confirm recovery. Remove the resources. |
| W05 | Push the test image to private ECR. Verify its digest and pull it back. Explain registry permissions and image retention. |
| W06 | Run the image on ECS with Fargate. Check task status and CloudWatch logs. Recover from a bad task revision and verify service health. |
| W07 | Deploy the same workload to sandbox EKS if supported. Verify nodes, rollout, service response and teardown. Compare ECS, EKS and AKS for ownership, cost and failure modes. |

## Suggested resources

- [AWS cloud sandbox restrictions](https://help.pluralsight.com/hc/en-us/articles/24425443133076-AWS-cloud-sandbox)
- [Amazon ECS and Fargate getting started](https://docs.aws.amazon.com/AmazonECS/latest/developerguide/getting-started-fargate.html)

Confirm the current subscription entitlements in W01 before later AWS labs. If EKS is unavailable, record that constraint and keep W07 open.
