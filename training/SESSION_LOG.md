# Session log

Append-only handoff for Steve Marshall's cloud engineering training. The tutors are Mira (ChatGPT) and Grok (Cloud & GitOps Trainer). Add a new entry at the end of each checkpoint. Do not rewrite earlier entries except to fix a factual error, and then note the correction in a new entry.

Read the latest entry together with [TRAINING_TRACKER.md](TRAINING_TRACKER.md) before teaching. Follow [AGENTS.md](../AGENTS.md).

## Template

Copy this block to the bottom of the file. Fill every field. Use `none` when a field does not apply.

```markdown
## YYYY-MM-DD / revision · Tutor · Exercise ID

- Tutor: Mira | Grok
- Working directory / branch / commit:
- Target:
- Last safe command:
- Sanitized result:
- Unresolved errors:
- Resources still running:
- Cleanup:
- Exercises marked complete:
- Blockers:
- CURRENT POSITION:
- NEXT STEP:
- Tracker revision:
- Commit: Grok records the commit. Mira writes "not committed" if she cannot save to the repository.
```

## Original Mira log

Preserved from revision 001 of Mira's downloadable `Cloud_Training_Tracker.md`.

| Date / revision | IDs | Evidence and result | Remaining work or cleanup | Next |
| --- | --- | --- | --- | --- |
| 2026-12-29 / 001 | A01–A05 | Prior session evidence plus repo README. Dec 27 Mac deployment, Dec 28 fresh rebuild and live drift match. | Historical results only. No current sandbox verified. | D01 preflight |

## Entries

## 2026-12-29 / 001 · Mira · A01–A05

- Tutor: Mira
- Working directory / branch / commit: historical Azure lab evidence in this repository
- Target: completed Azure foundation
- Last safe command: live subnet drift check for A05
- Sanitized result: Prior session evidence plus repo README. Dec 27 Mac deployment, Dec 28 fresh rebuild and live drift match.
- Unresolved errors: none recorded
- Resources still running: none verified; no current sandbox assumed
- Cleanup: historical results only
- Exercises marked complete: A01, A02, A03, A04, A05
- Blockers: none known
- CURRENT POSITION: Last verified A05. Docker had not started.
- NEXT STEP: D01 preflight
- Tracker revision: 001
- Commit: not applicable; this row predates the GitHub tracker

## 2026-12-29 / 002 · Grok · Tracker migration

- Tutor: Grok
- Working directory / branch / commit: this repository, training-tracker branch
- Target: shared tracker in GitHub
- Last safe command: none; documentation migration only
- Sanitized result: Mira's revision 001 tracker and the Grok teaching prompt were moved into this repository. Exercise IDs, names, statuses and D01 preflight instructions were kept from Mira's tracker. Downloadable files are no longer the handoff path.
- Unresolved errors: none
- Resources still running: none assumed
- Cleanup: none
- Exercises marked complete: none in this session; A01–A05 were already complete
- Blockers: Docker, kubectl and AWS CLI availability still need checking
- CURRENT POSITION: Last verified A05. Active D01 Docker preflight on Steve's personal Mac. No Docker output recorded yet.
- NEXT STEP: In Mac Terminal run the D01 read-only preflight block in the tracker. Check the server section of `docker version` and the active context before running a container.
- Tracker revision: 002
- Commit: recorded on the training-tracker pull request
