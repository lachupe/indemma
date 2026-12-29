---
id: "FIX.2228"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
---

# FIX.2228 — Beorn's stable and granary (9702, 9704) are logs outside and planks inside
## Goal and scope

Request: the user, 28 Dec, on the houses of Ingrove (FIX.2167): "Logs inside too / Inside walls become logs like the outside". Found by the worker on FIX.2167: 9702 and 9704 come from another generator (tools/house_lab/beorn_outbuildings.py), so that cure does not reach them.
Outcome: the inside walls of both rooms are round logs like the outside.
Measured: all four sides of both rooms are 100% board inside (rented run 1228-212534-3809680).
Constraints: the granary's way stays concealed until found (ADR 0504).

## Acceptance

- The inside walls of 9702 and 9704 are logs, with doors, windows and furniture free.
- The two rooms are no longer excepted by name in log_house_inside_smoke.

## Validation

log_house_inside_smoke without the exception, and one picture of each room.

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>
