---
id: "FIX.1119"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0164239f6cfa 2026-12-12"
stage: "fixing"
branch: "main"
stage_note: "Laptop stabilization round 2, 2026-12-19"
assignment: {"session": "60a59fa4-9e14-4e7b-9232-08bcdf18b42f", "machine": "dmitrijs-barbarins-thinkpad-t14", "started": "2026-12-19T10:02:54Z"}
---

# FIX.1119 — Grass cover drawn in square blocks over the fields at Far Downs (2043), new
## Goal and scope

No grid in the grass of open country. Owner: ActiveArea.allows (facts row dressing.player_area), src/runtime/rooms/active_area.gd.

Fact and owner: dressing.player_area, src/runtime/rooms/active_area.gd:allows.

## Acceptance

- Low grass (up to 0.3) grows thinned on a room's ways as on its walking area; nothing taller on either; nothing at a walled room's door.
- No straight bare lanes through open fields.

## Validation

tests/active_area_smoke.gd (check_low_on_ways and the dressing check); distance_dial_smoke, play_zone_smoke, cover_plan_smoke; quick_gate.

## Decisions and evidence

Cause: ADR 0315 (7ec46680da, 2026-12-10) made ActiveArea.allows() the one keep-clear rule and kept grass up to 0.3 off every way.
In open country each room's ways run from its middle to each exit (RoomArea.doors_of: every side with a target), 2 units wide, so
the near grass (CoverClutter's clear_of over every room) and the rooms' low dressing left straight bare lanes through every cell,
tall grass only in the squares between. The baked ground field (decoded ground_field.bin round 2043) and CoverPlan's cell scatter
are smooth and not the cause. The user chose "Low grass everywhere": ADR 0339.

## Handoff / resume

Updated: 2026-12-12
Implemented: ActiveArea.allows(): low pieces thinned on ways as on the area; at_door() keeps a walled room's door clear; ADR 0339; facts row.
Validation: active_area_smoke, distance_dial_smoke, play_zone_smoke, cover_plan_smoke 4 of 4.
Next action: hand over.
Blockers / unverified: the look in game (no capture made).

## Request (the user's install, 2026-12-12)

| request | room | words | picture |
|---|---|---|---|
| fe1fb12acd407c53afd20a5e0947c15b | 2043 Far Downs | "strange square pattern. this is new" | `<keep>/finds/request-pictures/fe1fb12acd407c53afd20a5e0947c15b.webp` |

Arrived 2026-12-12T10:38:04Z, install 10947ad3, client 0.2.0. Picture: high view over grassland; the tall grass cover stands in square and rectangular patches with straight edges and bare ground between them, a grid over the whole field.

## The user, 2026-12-12 (after the triage)

"I didnt notice the grid, i guess. I'd like it to change": the grid may not be new; it is to go either way. Analysis so far: the baked
ground field's tall_grass weight round 2043 is smooth (decoded ground_field.bin), and CoverPlan.plan_grass_cell scatters over the whole
cell box, so neither makes the gaps; next a full-map probe tagging the grass instances at 2043 by source (room dressing scatter in
RoomArea.dressing_of, the player-area rule 7ec46680da, PERF.36 dressing rows 95ff6270e8).

## Acceptance 2026-12-16: broken

The user's words (tools/accept.py, 2026-12-16-1754-2.json):

> obviously still in blocks
