# Kubernetes operations

Phase status lives in the [training tracker](../TRAINING_TRACKER.md). Tutors follow [AGENTS.md](../../AGENTS.md).

This folder holds manifests, lab notes, and sanitized evidence for K01–K07. Start after D05 is complete unless the tracker records a different next step.

## Exercises

| ID | Observable result |
| --- | --- |
| K01 | Create a disposable local cluster or browser lab. Confirm context, nodes and a dedicated lab namespace. Explain control plane and worker responsibilities. |
| K02 | Deploy three replicas from YAML. Delete one lab pod and observe a replacement with a new UID. Explain desired state. |
| K03 | Expose a ClusterIP Service and test it from inside the cluster. Break and repair a selector. Verify endpoints and explain the external ingress path. |
| K04 | Load a ConfigMap and a dummy Secret. Mount a persistent volume and demonstrate a test file surviving pod replacement. Keep sensitive values out of Git. |
| K05 | Add readiness and liveness probes plus resource requests and limits. Cause a readiness failure, observe endpoint removal and restore service. |
| K06 | Roll out a nonexistent image tag. Diagnose ImagePullBackOff using events, undo the rollout and verify all replicas and HTTP responses recover. |
| K07 | Enable metrics if supported, generate bounded local load, observe horizontal scaling and recovery. If metrics are unavailable, document manual scaling separately and leave automated scaling open. |

## Suggested resources

- [Managing Kubernetes with Kubectl](https://www.pluralsight.com/labs/aws/managing-kubernetes-with-kubectl)
- [Kubernetes Basics](https://kubernetes.io/docs/tutorials/kubernetes-basics/)
- [Killercoda Kubernetes playground](https://killercoda.com/playgrounds/scenario/kubernetes)

Prefer a local cluster or Killercoda before a paid managed control plane. On an Intel Mac, install `amd64` builds of `kubectl` and the local cluster tool.
