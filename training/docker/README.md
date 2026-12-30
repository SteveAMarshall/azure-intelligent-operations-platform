# Docker and containers

Phase status lives in the [training tracker](../TRAINING_TRACKER.md). Tutors follow [AGENTS.md](../../AGENTS.md). Record commands, observed output, and the next step in the [session log](../SESSION_LOG.md).

This folder holds Docker lab notes, Dockerfiles, Compose files, and sanitized evidence for D01–D05. Leave the existing Azure project files unchanged.

Use one small test service throughout. Start with nginx, then build a mock equipment scorecard page with a version and health endpoint. Use synthetic data only.

## Exercises

| ID | Observable result | Status |
| --- | --- | --- |
| D01 | Confirm the local engine, run the official hello-world image with automatic cleanup and explain client, engine, image and container. Save the success line. | In progress |
| D02 | Run nginx on 127.0.0.1:8080, fetch HTTP 200, locate the request in logs, stop it, confirm the request fails and remove the lab container. | Pending |
| D03 | Build scorecard:v1 and v2 from a Dockerfile. Verify different responses and restore v1. Explain why a version tag and digest differ. | Pending |
| D04 | Run a web service and a database with Compose. Verify internal DNS and that a synthetic row survives container recreation using a named volume. Keep database ports private. | Pending |
| D05 | Diagnose a port conflict or bad startup command from logs and inspection. Rebuild from written instructions and document cleanup. | Pending |

## D01 preflight

No Docker output is recorded yet. Start with the read-only block in the tracker's Resume here section. Check the server section of `docker version` and the active context before running a container. If the Mac cannot run Docker, use a disposable Docker lab and record the substitution.

## Intel Mac notes

Steve's Mac previously reported `x86_64`. Confirm with `uname -m`. If the Docker client is missing, check About This Mac and OS compatibility before selecting the [Mac installer](https://docs.docker.com/desktop/setup/install/mac-install/). Use a local engine. Stop if the context points to a remote host.

## Suggested resources

- [Docker Deep Dive on Pluralsight](https://www.pluralsight.com/courses/docker-deep-dive-update)
- [Official Docker workshop](https://docs.docker.com/get-started/workshop/)

No cloud account is required for D01.
