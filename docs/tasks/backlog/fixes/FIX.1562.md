---
id: "FIX.1562"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Laptops mume3d main sync"
review: {"reviewer": "fresh subagent a3e8ba589d319e64c", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "bcfa547739ae", "verdict": "land", "check": ["small_town_smoke"], "source": "review hand-back in the session of 2026-12-23, re-judged at the tip", "topic": {}, "recorded_by": "1f10acee-1e61-4d44-8c73-c32b8deb5c17"}
verification: {"scenario": "A start on the full map prints no 'does not fit its rooms' line and small_town_smoke finds no refused plan"}
topic_plan: "self"
fast_check: "small_town_smoke"
deep_check: "a look at Old East Road in Bree"
implementers: ["1f10acee-1e61-4d44-8c73-c32b8deb5c17", "Laptops mume3d main sync"]
stage: "baking"
branch: "fix/bree-houses-1223"
worktree: "mume3d"
stage_note: "package nb031f"
assignment: {"session": "1f10acee-1e61-4d44-8c73-c32b8deb5c17", "name": "Laptops mume3d main sync", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/bree-houses-1223", "started": "2026-12-23T14:12:30Z"}
---

# FIX.1562 — Twenty planned houses do not fit their rooms and are not drawn as planned (16 in Bree)
## Goal and scope

Request: the user, 2026-12-23, pasted the warnings from the laptop's start at main 0206afb274: "WARNING: the planned house of 117649 does not fit its rooms and is not drawn", twenty times.
Outcome: each of these houses stands as planned, or its plan is withdrawn on purpose, and the start says nothing.
The same twenty come in arch test logs of 2026-12-23 12:17 and 12:47, so it is main's state, not the laptop's files.

- Bree: 117649 Bill Ferny's House, 117650 Armour Shop, 117654 Fletcher's Workshop, 117657 Bazaar, 117658 Brightly Lit Bakery, 117660 Dainty Home,
  117681 Shaded Stone Building, 117682 Bree Official Planning Office, 117684 Clint's Small House, 117685 Poor House, 117690 A Small House,
  117693 Heavy Wool Marquee, 117703 Woodsman's Roofed Yard, 117705 White Timber House, 123195 Harpstone Haven
- 117716 Curlybraid's Beauty Salon (beside them), 119385 Cebol's Shelter, 119479 Scylhiun's Shelter (the Shire), 119754 Wrong-looking House, 119755 Theilthol's House (Lorien)

Fact and owner: the houses in use, `BuildingIndex.resolve()` (src/runtime/map/building_index.gd); the warning is FEAT.692's (249da1d275), so when they first failed is not known.
Cause (2026-12-23, probe on arch): `resolve()` compared the count of the cluster's `rooms` with the plan's. That list names a room once per cell it covers,
so each house larger than one cell (all twenty, enlarged by MAPEDIT.1490) counted as two to four rooms. Sizes, floors, roofs and `fits()` agree.
The placing (`LidPlacement.planned_transform()`) already takes the room's own centre. Runtime only, no bake.

## Acceptance

- A start on the full map prints no "does not fit its rooms" line.
- A test on the committed plans and the baked world is red for a drawn house whose plan is refused.

## Validation

Fast: BuildingIndex.refused() over the committed plans and the baked world. Deep: a look at the Bree streets.

Known gap (the review, not met by any plan today): `join_planned_rooms()` still refuses a plan over several building keys when one of its rooms covers more than one cell.

## Independent review 2026-12-23 · bcfa547739ae · fresh subagent a3e8ba589d319e64c

- reviewer: fresh subagent a3e8ba589d319e64c
- model: Claude Sonnet
- day: 2026-12-23
- sha: bcfa547739ae
- verdict: land
- check: small_town_smoke
- source: review hand-back in the session of 2026-12-23, re-judged at the tip
- recorded_by: 1f10acee-1e61-4d44-8c73-c32b8deb5c17
