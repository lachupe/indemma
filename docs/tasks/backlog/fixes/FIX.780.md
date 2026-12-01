---
id: "FIX.780"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.780 — Cave way-down openings drawn as flat dark straight-edged rectangles on the floor (Troll Warrens hall 6860)
## Goal and scope

In the Troll Warrens' hall (6860), the openings of the ways down are drawn as flat dark rectangles with straight edges on the floor,
like slabs, not as holes or shafts going down into the rock. Owned: src/runtime/world/cave_shell_draw.gd (cut_holes, the floor holes of
cave_shell_top.gdshader), the way models (ladders, stairs) under them.

## Acceptance

- A way down in a cave floor reads as an opening into the rock below (its rim and shaft), not as a flat dark slab; its edge not ruler-straight.

## Validation

Off-screen pictures of the same views before and after, through the laptop (the picture machine).

## Decisions and evidence

Found in the Caves session's pictures of the landed FEAT.453 A+B1 (2026-12-01); the user has seen them.
Pictures: <storage>/caves/pictures-453-ab1/raw/warrens-6860-eyes-n.png, raw2/warrens-6860-trix.png.

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: the Caves session, after FEAT.453 step 6 lands
Blockers / unverified: the cause
