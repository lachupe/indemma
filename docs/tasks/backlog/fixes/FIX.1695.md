---
id: "FIX.1695"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Both smokes pass on main on the rented machine"}
topic_plan: "self"
fast_check: "map_report_smoke, overlay_provenance_smoke"
deep_check: "landing gate"
landed: "94e170bc65d2 2026-12-25"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "ab706a2e74", "verdict": "land", "check": ["map_report_smoke", "overlay_provenance_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-1695.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "94e170bc65d2 2026-12-25"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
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

## Independent review 2026-12-25 · ab706a2e74 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: ab706a2e74
- verdict: land
- check: map_report_smoke, overlay_provenance_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1695.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
