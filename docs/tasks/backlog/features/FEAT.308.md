---
id: "FEAT.308"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.308 — Third person: the minimap shows where the camera looks

Type: task (small)
Area: hud/minimap
Depends on: FEAT.291 (view modes), on main
Related: FEAT.307 (mouse look), FEAT.292

## Goal and scope

The user, 2026-11-17: "minimap shall show the same pointer where the char is looking, when in third person."

In first person the minimap draws a pointer for the way the eyes look (`Minimap.heading`, `src/runtime/hud/minimap.gd`). In
third person nothing is given, so the map has no pointer. In third person the pointer shows the way the camera looks (the
orbit rig's yaw, the same direction the walking letters take as "ahead", FEAT.292), drawn exactly as the first-person one.
It turns as the camera turns (right-drag today, the mouse with FEAT.307) and is steady while walking. The high view shows
no pointer, as today.

## Acceptance

- Rule: in third person the minimap's pointer bearing equals the camera's yaw as a compass bearing; in the high view there is
  none; in first person it is as before.
- Rule: W (with "Letters follow the camera" on) walks toward the quarter the pointer lies in.
- By the user's eye in the game: the pointer and the view agree while turning.

## Validation

A rule test feeding rig yaws and view modes to the minimap's heading. `tools/quick_gate.sh`, `tools/handover_check.sh`.

## Decisions and evidence

- None yet.

## Handoff / resume

Updated: 2026-11-17
Commit: ticket only
Implemented: nothing
Validation: none
Next action: find who sets Minimap.heading in first person and give it the rig yaw in third person
Blockers / unverified: none

## Refresh 2026-12-22

The place is known: src/runtime/app/map_explorer.gd:897 gives the minimap `fps.bearing()` in first person and NAN otherwise. Give it the rig's yaw in third person.
