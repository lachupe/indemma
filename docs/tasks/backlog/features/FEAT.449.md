---
id: "FEAT.449"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.449 — coordinator_status.sh prints the current coordinator (holder line, --claim)
## Goal and scope

From the organization review of 2026-12-01 (`<storage>/reviews/2026-12-01/orga.md`, finding 1): who lands, and from where,
is not answerable from the files. ADR 0200 lets either machine host the coordinator, the workspace AGENTS.md names a dated
holder, and the per-machine `ROLE` key is read by no landing script.

One place holds the current holder: a line `coordinator: <session name> on <role of machine> since <date>, by <the user or
the previous coordinator>` in a file under `<storage>/` on the test machine, written by `tools/coordinator_status.sh
--claim`, and printed first by `tools/coordinator_status.sh`. Owned paths: `tools/coordinator_status.sh`, docs/COORDINATOR.md.

## Acceptance

- `tools/coordinator_status.sh` prints the holder line first (or "coordinator: none claimed").
- `--claim "SESSION"` overwrites the line; run from the edit machine it writes the test machine's file over ssh (`TEST_HOST`).
- Decide in the same ticket: `land.sh`/`land_package.sh` refuse when `ROLE != integrator`, or the ROLE key and the
  "(`ROLE=integrator`)" words go (review finding 1, third edit).

## Validation

A tools test of `--claim` and the printed line; text only otherwise.

## Decisions and evidence

- Review: `<storage>/reviews/2026-12-01/orga.md` finding 1. Doc half landed on branch docs/rules-1201 (COORDINATOR.md).

## Handoff / resume

Updated: 2026-12-01
Next action: implement on a tools branch.
