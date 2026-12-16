# 0395 — Prop kinds with a spacing choose their slot before a room's other loose props
Status: accepted
Date: 2026-12-16   Decided by: the user via the coordinator
Tags: props, lamps, bake   Tickets: FIX.184, FEAT.612

## Evidence
The coordinator asked on 2026-12-16: "should lamps choose their spot before a room's stalls, crates and barrels,
so they always stay 8 m from the next room's lamp?" The user answered: "Lamps first".

## Context
FIX.184 keeps a street lamp `spacing` (8.0) from the lamps of the rooms round it. Since FEAT.612's market stall rules
(4bf46961f7) a market room's stall, counter, crates and barrels chose their slots before its lamp and could take
every slot far enough from the neighbours' lamps; the lamp then fell back to a slot 7.25 from the next room's lamp
(lamp_spacing_smoke).

## Decision
Of a room's loose props (those without a pinned `at`), every prop kind whose kind spec has a `spacing` greater than
0 chooses its slot before the kinds without one. Pinned props still come first, then the spaced kinds, then the rest,
each group in the room's item order. The order is one rule, `PropPlan.spaced()` / `PropPlan.spaced_first()`
(src/shared/rooms/prop_plan.gd), read by the window's prop builder (MapProps.build) and by the bake's static prop plan
(bake/room_tiles/room_emit.gd prop_plan), so both lay the props in the same order.

## Why
A spaced kind is bound across rooms; the other props are bound only within their room and can go elsewhere.

## Consequences
Props move in every room that has a spaced kind (the street lamps) and other loose props: the lamp keeps its spacing
and the others fill round it. Baked prop plans change: the change lands with a bake. Refines FIX.184.

## Sources
FIX.184, FEAT.612, tests/lamp_spacing_smoke.gd, the coordinator's notes, 2026-12-16.
