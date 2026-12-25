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

Land that takes its height from a storey above the one shown is cut to that floor only where a room of the frame at or below the
level shown lies under it. Elsewhere it stands at full height, its side a face. One rule for every frame, in
`FrameLand.drawn_heights`.

## Why

Not recorded.

## Consequences

- Higher land may hide rooms behind it from some views; the pictures after the bake are where this is judged.
- No baked data changes. Water of a higher storey is still not drawn at a lower one.

## Sources

FIX.711; src/runtime/world/frame_land.gd; tests/frame_land_made_up_smoke.gd.
