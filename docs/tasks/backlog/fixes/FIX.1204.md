---
id: "FIX.1204"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"visual": "120512 shows no field of identical grey cones", "scenario": "the dressing field variety rule check passes: no dense field repeats one model past the stated share unless the words name it"}
topic_plan: "self"
fast_check: "test_dressing_field_variety"
deep_check: "capture of 120512 after landing"
implementers: ["9ede0b25-0325-42b0-b190-0bb62d02a354"]
stage: "fixing"
branch: "claude/fix-1204-1205-greenway-e7ae5f"
assignment: {"session": "9ede0b25-0325-42b0-b190-0bb62d02a354", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T08:18:43Z"}
---

# FIX.1204 — Dressing props repeat one identical model in dense fields (the grey cones at Greenway): find their source and give the field the variety and count the room's words ask
## Goal and scope

Request: request de023230bdde834165d6e9763aeff632 (2026-12-16 22:13, the user's install), room 120512 Greenway: "Please, get rid of this horse. And check where the cones come from. Why so many, why exactly the same ones". Picture: <keep>/finds/request-pictures/de023230bdde834165d6e9763aeff632.webp (a field of dozens of identical grey low-poly cones over the grass behind a horse and cart). The horse is the map edit (filed beside this ticket); this ticket is the cones.
Outcome: find which drawer lays the cones (props, dressing, foliage or rock scatter) and why one model repeats in a dense field; the field gets the count and the variety the room's words ask, from the one owner of that dressing.
Depends on: none known.
Constraints: ADR 0212; tests guard the rule (no dense field of one identical model unless the words ask it), not today's counts.

Fact and owner: to look up (tools/facts.py who) when work starts.

## Acceptance

- The drawer of the cones is named, with why it lays so many of one model.
- A rule check: a dressing field never repeats one model past a stated share unless the words name it.
- 120512 shows no field of identical cones.

## Validation

The rule check; a picture of 120512 after landing.

Named checks: a new test: test_dressing_field_variety.py (to be written by the fix: a dressing field never repeats one model past a stated share unless the words name it).

## Decisions and evidence

Filed 2026-12-17 by the Stabilization session (request intake). Duplicate check: "same cones", "identical props repeated", "120512": no hit.

## Handoff / resume

Updated: 2026-12-17 CET
Commit: none
Implemented: nothing
Validation: none
Next action: name the drawer (headless room_nodes_probe on 120512)
Blockers / unverified: none

## Capture

Capture rooms: 120512
Look from the south at the field of grey cones.
