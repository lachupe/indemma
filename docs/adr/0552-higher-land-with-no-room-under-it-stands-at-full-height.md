# 0552 — Higher land with no room under it stands at full height

Status: accepted
Date: 2026-12-25   Decided by: the user via the coordinator
Tags: land, rendering   Tickets: FIX.711

## Evidence

2026-12-25, asked: "may higher ground with no room at or below the shown level under it stand at full height with a rock face"
(it may hide rooms behind it, and the rule changes everywhere). Answer: "Yes". To be judged on pictures after the bake.

## Context

The frame land was cut to the floor of the storey shown wherever its height came from a higher storey. A column with no room at the
level shown, beside a lower room, was lowered too: flat ground, no face, nothing to see of the higher land.

## Decision

Under the open sky, land that takes its height from a storey above the one shown is cut to that floor only where a room of the
frame at or below the level shown lies under it. Elsewhere it stands at full height, its side a face. One rule for every frame,
in `FrameLand.drawn_heights`. With the figure in a room that is not under the open sky the land is cut to that floor everywhere,
as before.

A way up that is drawn out of a room of a drawn storey keeps its cut through the raised land. A way drawn as an arrow
only, or out of a storey that is not drawn, cuts nothing.

The raised land never hides the figure's own room: the camera takes it as land in its way (`SightLand`) and lifts or moves in.

The limit to the open sky was set by the coordinator, not asked of the user (2026-12-25).

## Why

Not recorded.

## Consequences

- Higher land may hide other rooms behind it from some views; the pictures after the bake are where this is judged.
- Stepping from an open room into a roofed one of the same space lowers the raised land.
- The raised land keeps the arrays it was built from in memory, so the sight reading never reads it back from the GPU. Its
  triangles are made at the first reading that reaches it.
- The ways up are looked up once for each storey of a space, until the map, the window origin or what has been found changes.
- No baked data changes. Water of a higher storey is still not drawn at a lower one.

## Sources

FIX.711; src/runtime/world/frame_land.gd; src/runtime/rooms/land_holes.gd; tests/frame_land_made_up_smoke.gd; tests/land_holes_smoke.gd.
