---
id: "FIX.1695"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Both smokes pass on main on the rented machine"}
topic_plan: "self"
fast_check: "map_report_smoke, overlay_provenance_smoke"
deep_check: "landing gate"
---

# FIX.1695 — Two smokes are red on main: map_report_smoke counts two doubly claimed cells, overlay_provenance_smoke finds no baked looks
## Goal and scope

Request: found by the Bugfixing session on 2026-12-25 while comparing FIX.937 with main; not a report of the user.
Outcome: both smokes tell the truth about main again: the fault behind each is cured, or its outdated part is deleted with the reason. No expected number is raised without knowing the second place.
Constraints: tests guard rules, never today's map state; outdated tests are deleted, not repaired (the user, 2026-11-08).

Fact and owner: none found yet for the doubly claimed cells; the looks are written by the rooms step (rooms.json.gz `look`).

## Acceptance

- The two places that claim a cell twice are named, and either the map fault is cured or the check no longer counts today's map.
- overlay_provenance_smoke resolves a room's look from the baked data, or the part that expects a field the bake no longer writes is gone.
- Both smokes pass on main on the rented machine.

## Validation

map_report_smoke, overlay_provenance_smoke.

## Decisions and evidence

- 2026-12-25, main 2b2f4c53c2, rented machine, storage/rented/results/tmp-937-main-1225-1225-035808-3589193: map_report_smoke fails with "Total claimed_twice_warned is 1: 2", in the total and in the tool's own report.
- Same run: overlay_provenance_smoke fails with "MapOverlay.resolve: no baked looks (rooms.json.gz `look`): run the bake" and then "resolve() names a terrain or region stage: ["rule"]". Not known: whether the rented machine's data lacks the field or the bake no longer writes it.
- FIX.937's branch shows the same lines, so it is not the cause.

## Handoff / resume

Updated: 2026-12-25 (local time)
Implemented: nothing
Next action: read which second place is claimed twice, and look for `look` in the rooms.json.gz of a fresh bake.

## Note 2026-12-25

In work since 2026-12-25 04:25: branch fix/1695-red-smokes-1225, a worker of the Bugfixing session.
