---
id: "MAPEDIT.1849"
kind: "mapedit"
status: "open"
priority: "P1"
area: "geometry/presentation"
renamed_from: []
owner: "ABR caves"
topic_plan: "self"
fast_check: "Check directed contacts, clearance, storeys and overlap for 118708 119357 119328 119329"
deep_check: "Inspect hidden drop, flooded ceiling, beach approach and closed sides after shared bake"
verification: {"visual": "The shore ascent reaches the hovel, the hovel leads south to the table cave, and the wall against the low passage remains closed."}
stage: "handed-over"
branch: "mapedit/abr-lake-0101"
worktree: "mume3d-abr-lake"
stage_note: "Applied via place_by_hand. Four room entries and no other layer edits. All seven watched positions match. 0 lost, stale, clashing or disconnected lines and 0 drift. Reusable baked dump and 9 fingerprints remain unchanged until shared found refresh and bake. Inspect concealed drop, sealed wall, shore landing and furnishings then. Gate and final review pending."
assignment: {"session": "01a2cdfa-5f28-7241-b456-a11daeb1c7a7", "name": "ABR caves", "machine": "archalpha", "worktree": "mume3d-abr-lake", "branch": "mapedit/abr-lake-0101", "started": "2026-12-31T23:21:43Z"}
implementers: ["01a2cdfa-5f28-7241-b456-a11daeb1c7a7", "ABR caves"]
review: {"reviewer": "lake_final", "model": "GPT-6.3-Codex", "day": "2027-01-01", "sha": "246fcf0398b6", "verdict": "land", "check": ["hand_edits_hold_smoke", "test_specs_apply.py", "test_cave_shell_ways.py"], "remaining": "Check shore landing, wall, props and concealed drop from the rebuilt world.", "source": "storage/readings/abr-design/lake-review.md and storage/jobs/abr-place0101.log", "topic": {}, "recorded_by": "01a2cdfa-5f28-7241-b456-a11daeb1c7a7"}
---

# MAPEDIT.1849 — Ancient Broken Road: reconstruct the submerged lake and south way out of the hovel

## Request

> Start with major layout reconstruction where needed and then continue with fixes

The Ancient Broken Road study in knowledge, proposals/abr-design-2026-12-31/audit.md, found the special south exit from the hovel goes northeast in plan. Reconstruct the four rooms over and under the shore.

## Acceptance

- The hidden drop from 118674 reaches 119328, the shore 119329 lies east and the ascent reaches the hovel 119357. South leads to 118688 without a return command.
- The ceiling band in 118708 remains accessible from west and east. Keep its rock closed against 119357. Preserve discovery and hold all outside neighbours fixed.

## Validation

Capture rooms: 119357 119329 118708
Inspect the shore ascent, the south exit and the shared sealed side from inside each room. Include the whole room and both mouths. No player camera supplied.

## Edit and acceptance

Author in the local road frame using tools/place_by_hand.py. The new positions and footprints are proposals until tested. Revert only the four new room entries and their spec to undo. No movement command changes.

## Result and handoff

The coordinator refreshes found before a future shared bake. No current package change.

## Independent review 2027-01-01 · 246fcf0398b6 · lake_final

- reviewer: lake_final
- model: GPT-6.3-Codex
- day: 2027-01-01
- sha: 246fcf0398b6
- verdict: land
- check: hand_edits_hold_smoke, test_specs_apply.py, test_cave_shell_ways.py
- remaining: Check shore landing, wall, props and concealed drop from the rebuilt world.
- source: storage/readings/abr-design/lake-review.md and storage/jobs/abr-place0101.log
- recorded_by: 01a2cdfa-5f28-7241-b456-a11daeb1c7a7
