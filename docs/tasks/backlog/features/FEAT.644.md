---
id: "FEAT.644"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.644 — Workers page shows the running workers: ticket, live progress, session to open and its transcript
## Goal and scope

Request: the user, 2026-12-16: "the page called Workers show anything but the actual workers, with their actual work
and session when i could click on to join and see the transcript".
Outcome: the Workers page leads with the workers: each running or recent run with its ticket and topic, what it is
doing now, elapsed time and estimate, and a link that opens its session and its transcript. Settings and account
limits move below.
Depends on: none
Constraints: ADR 0368 (durable status), ADR 0397 (limit), FEAT.620 (Workers page); the transcript is read from the run's
private log, never posted into message history.

Fact and owner: worker runs: `tools/status_workers.py` ledger; page: `tools/status_worker_ui.py`.

## Acceptance

- The first thing on Workers is the list of running workers, then queued, then finished runs of the last day.
- Each row: ticket and title, topic, provider and model, state, what it is doing now, elapsed and estimate.
- Clicking a run opens its session (where the harness can be joined) and shows its transcript so far.
- Finished runs link their report and changes.

## Validation

test_status_workers / test_status_page: a running run renders first with its ticket, state and a transcript link; the
transcript view reads the run's log.

## Decisions and evidence

Needs refinement (indemma-refine) for how to "join" a headless run: Claude `-p` runs and Codex `exec` runs have no
interactive session to attach to today; the transcript is in the run's stream log, which the runner does not keep yet
(only stderr is written to the run log).

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: none
Validation: none
Next action: refine the join question, then build the page.
Blockers / unverified: none
