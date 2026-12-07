---
id: "FIX.978"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "3a1e0c92f741 2026-12-07"
proven: "e26be87220b1 2026-12-07 test_verify_tickets.py"
---

# FIX.978 — Ticket pictures come out at the machine's clock: night or dusk shots of tickets that name no hour
## Goal and scope

The shots catch-up of 2026-12-07 (batch v1) found pictures meant for noon taken at night or dusk (FIX.582, FIX.615,
FIX.645, FIX.669, FIX.689, FIX.703): the capture sets an hour only when a ticket's words name one (`setups_of`), and
`RESETS` puts the clock back to 12.5 only after such a set-up, so a ticket that names none is drawn at whatever the
game's clock says at that moment. The verifier could not read colour on those and failed FIX.615, FIX.689, FIX.703 on
form alone; the coordinator moved them back to retake.

Owned: tools/verify_tickets.py (plan_capture), tests/test_verify_tickets.py.

Fact and owner: none new (a capture's set-up is the planner's).

## Acceptance

- Every capture's view list begins with `@hour 12.5` before the warm-up view, so a ticket naming no hour is drawn at noon.
- A ticket that names an hour keeps its own set-up and is put back to noon after it.

## Validation

tests/test_verify_tickets.py (the planned view list starts `@hour 12.5`, warmup); a real capture of one ticket drawn at noon.

## Decisions and evidence

- Cause: no default hour in the plan; the first set-up that names an hour and its reset were the only `#hour` lines.
- The retakes of FIX.615, FIX.689 and FIX.703 are shot again after this lands.

## Handoff / resume

Updated: 2026-12-07
Commit: claude/shots-camera-hour branch
Implemented: the `@hour 12.5` first line.
Validation: tests/test_verify_tickets.py
Next action: land, then re-shoot FIX.615, FIX.689, FIX.703.
Blockers / unverified: a real noon capture
