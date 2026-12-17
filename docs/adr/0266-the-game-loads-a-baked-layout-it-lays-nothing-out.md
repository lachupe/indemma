# 0266 — The game loads a baked layout; it lays nothing out
Status: accepted
Date: 2026-12-05   Decided by: the user (via the coordinator)
Tags: bake, architecture, layout   Tickets: none

## The user's words
> 4. The game stops laying out the map live at startup; it loads a baked layout (per room and per space pieces/binary files written by the bake).

> "1, 2, 3 yes on all" (decisions 1-3), and earlier the same day: "i.d prefer to keep decision making in bake, completelly separated from the runtime code. And keep the pretty drawin code in runtime"; "it is NOT HAPPENING IN TWO PLACES. Rip out first, move after."

## Context
Every start of the game ran LayoutPipeline.load(): the spaces, the placements, the elevation solve, the paths and the water, the
same code the bake's Godot steps run. An overlay change or an editor step laid the map out again in the game.

## Decision
- The bake writes the layout the game draws: data/world/layout.json and its binary twin layout.var (BakedLayout.state_of(), written by
  the found tool's land verb, release step 8; bake/godot_variant.py twins it). It is a world-pack output and a piece of the found_land step.
- The game reads it into MapLayout's holders (BakedMapLoad, BakedLayout.fill()). It never lays out: no LayoutPipeline, no space rules,
  no seat_vertical, no relayout on an overlay change.
- LayoutPipeline and its rules (SpaceRules*, SpaceRulesLoad, SpaceElevation, RulesHash, LayoutSpaces) live under bake/layout;
  tests/test_bake_runtime_separate.py forbids src/runtime to reach them. The map-edit ops (GeometryOps) are tools (tools/edit).
- A room or a position change the bake has not seen waits for the next bake (decision 2): an overlay changes looks only.

## Why
The user's words above: decisions in the bake, drawing in the game, nothing in two places.

## Consequences
- A map without a baked layout of its room count does not load; tests on a made-up map lay it out with the bake's pipeline first.
- Discovery mode no longer moves the spaces entered by a way up or down: the bake seats them with every exit known.
- Still shared, the next cut: RoomPositions, LayoutPlacement, SpaceEntries, LayoutLand's placing, WaterFlow.solve, PathRules,
  ReliefScale.apply, Storeys.prepare_vertical and MapLayout.seat_vertical / realise: the game reaches them but no longer runs them at start.

## Sources
storage notes LAYOUT-CONTRACT.md (worker L), branch feat/baked-layout.
