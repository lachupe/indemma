---
id: "FIX.779"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.779 — Grey gap at a corner of the cave ceiling (Troll Warrens lair 6858)
## Goal and scope

In the Troll Warrens' lair (6858), a grey gap shows at a corner of the cave ceiling in first person: the background shows through
where the ceiling should close. Owned: bake/cave_shell/mesh.py (ceiling, roof_field, the cap and rim) or the draw's map/inside batches
(src/runtime/world/cave_shell_draw.gd).

## Acceptance

- No gap in a cave's ceiling in first person: the ceiling closes against the walls everywhere.

## Validation

Off-screen pictures of the same views before and after, through the laptop (the picture machine).

## Decisions and evidence

Found in the Caves session's pictures of the landed FEAT.453 A+B1 (2026-12-01); the user has seen them.
Picture: <storage>/caves/pictures-453-ab1/raw/warrens-6858-eyes-n.png (top right corner). Not yet known whether it is a hole in the baked mesh or a batch the
first-person view does not draw (HIGH, DARK).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: nothing yet
Validation: none
Next action: the Caves session, after FEAT.453 step 6 lands
Blockers / unverified: the cause
