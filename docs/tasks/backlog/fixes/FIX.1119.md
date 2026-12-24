---
id: "FIX.1119"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "4249cb7e7845 2026-12-19"
requests: ["fe1fb12acd407c53afd20a5e0947c15b"]
visual_proof: {"landed": "4249cb7e7845 2026-12-19", "scope": "4ae0b6e3ec6ee576a82a888c2b2eae91db66420cb42514157b0ffa6b79c4358e", "cameras": ["2043|1410.15:35.67:900.28:329.8:31.4"], "pictures": ["<keep>/finds/after-pictures/FIX.1119/2026-12-24-2043-player.png"], "condition": null, "head": "8cbc59f499b7aeb78846c4bc0c247c001f502750", "reason": "yes: 2043-player, from the same camera as the request picture at Far Downs (2043), shows the open field covered evenly in fine low grass with no square blocks of tall grass and no grid; the request picture's blocks are gone across the whole field round the player."}
user_word: {"quote": "Close the tickets that passed verification.", "day": "2026-12-24", "source": "the user to the verification session, after its report of the tickets that passed the screenshot check", "recorded_by": "98eadd96-ad25-5797-8023-ee0843e66119"}
closed: "2026-12-24"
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

## Round 2 (2026-12-19, Laptop stabilization)

Why the first fix missed: ADR 0339 only let grass up to 0.3 stand thinned on the ways. The land's tall grass (fine_tall 0.5-0.9)
and fine grass above 0.3 still kept off every open room's walking area and ways. Neighbouring rooms' ways join into straight
lanes along every row and column of cells, so the tall grass still stood in squares between them (the request picture shows
fine_tall blocks over thin short grass).
Fix: the land's grass is ground, not a piece. CoverPlan.plan_grass_cell asks ActiveArea.grows() (kept off a walled room's door
only) instead of allows(); every other piece keeps the 0.3 rule. ADR 0431 (refines 0339), facts row dressing.player_area.
Commit: 4d87fb8e9e on claude/fix-1119-1120-growth-df1d6c.
Validation: cover_plan_smoke (check_clear: an open room's area and ways leave the land's grass exactly as it grows; none at a
walled door), active_area_smoke, distance_dial_smoke, play_zone_smoke pass on the test machine; quick_gate see hand-over.
Unverified: no capture of Far Downs (2043). Heath tufts, marsh blades, weeds and crops still take allows(), so a wide heath may show lanes.

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-12. Judged SHA: 0164239f6c. That is older than what landed: the landed commit 4249cb7e78 was made on top of it. Verdict: LAND, remaining items not blocking. Original: <storage>/reviews/neon/fix-grass-squares-1119.md.

## Request link 2026-12-22

the request's words, room and day are this ticket's own; the intake held it for this ticket (requests fe1fb12acd407c53afd20a5e0947c15b)

## Verification 2026-12-24: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FIX.1119/2026-12-24-2043-player.png

## Closed by the user, 2026-12-24

> Close the tickets that passed verification.

Source: the user to the verification session, after its report of the tickets that passed the screenshot check. Recorded by 98eadd96-ad25-5797-8023-ee0843e66119.
