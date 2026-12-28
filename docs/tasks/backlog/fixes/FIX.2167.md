---
id: "FIX.2167"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.2167 — Beorning houses show plank insides through their doorways; make the insides logs
## Goal and scope

Request: asked "Should the insides seen through Ingrove's doorways be logs too, not boards?", the user answered "Yes, make them logs" (2026-12-28, in the session on the Homestead map edits).
Request, second source: relayed by the session "Mapedit tickets from Cloudflare", which asked "What should show inside the Homestead log houses, seen through their doorways?"; the user's answer, verbatim: "Logs inside too / Inside walls become logs like the outside; goes into a later bake".
Scope check: the 11 log houses (rooms 9549, 9552/103304, 9553/9554, 9555, 9557, 9560, 9561/9562, 9564, 9565, 9567, 9568) all lie in the Homestead; no house outside it changes.
Outcome: every plank wall panel of a Beorning log house carries log courses on its inner face. Posts in corners are unchanged.
Depends on: none
Constraints: ADR 0568 (Beorning walls are log walls).

Fact and owner: the look of a Beorning house's walls, tools/house_lab/log_houses.py.

## Acceptance

- A doorway or open side of a Beorning house shows logs inside, not flat boards, seen from 9548 and 9569.

## Validation

tests/test_log_houses.py (test_the_inside_of_every_log_wall_is_logs_too), tests/test_ingrove_i3_i4.py (furniture still stands clear of the walls), pictures from the rented machine.

## Decisions and evidence

The inner courses are kit logs of the same size as the outer ones, set back so only their face stands proud of the panel, which keeps furniture clear. A first version 0.14 deep drew as flat slabs (no kit piece takes that size); the review found it.
Follow-up, not this ticket: two short outer log stubs on main are under the kit's smallest log and draw as plain boxes.

## Handoff / resume

Updated: 2026-12-28
Commit: f433243486 (claude/log-houses-inside-1228)
Implemented: inner log courses in the generator, 11 houses regenerated.
Validation: log house tests passed on the rented machine; pictures and landing gate pending.
Next action: gate, review, hand-over.
Blockers / unverified: the Vale miniature's fingerprint hashes log_houses.py, so `vale_small.py --check` will call vale_ingrove stale until it is rebuilt (House kit's model).
