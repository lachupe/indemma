---
id: "FEAT.391"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed on main: 3b4b80374 (2026-11-28) names it; nothing reopened it (ticket cleanup 2026-12-01)"
---

# FEAT.391 — Show package attempts and the next resume action

Type: task
Depends on: FIX.680, FIX.671
Rollout: [Batch recovery](../../batch-resume/spec.md)

## Goal and scope

Give a fresh session one read-only command showing the named package, attempts in order, failed phase and check, branch/revision, available evidence, and the next supported command. Read existing package logs and phase markers. Preserve earlier attempt logs where retries overwrite them.

## Acceptance

- A failed-then-resumed package shows both attempts and points to the failure evidence for each.
- Old packages with only one surviving log display what is known and identify missing history. A running or interrupted attempt cannot appear as a completed landing.
- Reading status does not fetch, sync, recover, consume a cursor, or change a file. Reuse the planner for any freshness statement.

## Validation

Exercise failed, running, resumed, landed and legacy package directories in fixtures. Verify the directory contents are identical before and after status.

## Decisions and evidence

`tools/land_package.sh` appends `steps.log` but replaces `land.log` on retry. FEAT.326 already provides the resume command.

## Handoff / resume

Implement after the two recovery fixes so the instructions reflect the actual recovery path.

## Done

`tools/package_status.py NAME [--json]` reads `steps.log`, the phase marker, the land logs and the job record (same test as `job.sh job_state`) and prints attempts, failed phase and check, merged branches, revisions, evidence files and the next command. `land_package.sh` now keeps a replaced `land.log`/`publish.log` as `land.attempt-N.log`/`publish.attempt-N.log`; older packages show which history is missing. It prints nothing about freshness (`bake/stale.py` stays the planner). Tests: `tests/test_package_status.py`.
