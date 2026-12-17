# 0377 — The atlas keeps the height of the 3D world
Status: accepted
Date: 2026-12-15   Decided by: the user
Tags: art, camera, rendering, heights   Tickets: FEAT.624

## Evidence
Advanced Graphics, 2026-12-15. “Height, the atlas has to keep height!”

## Context
[Progressive art direction](0373-a-living-hand-painted-atlas-changes-artistic-treatment-with-viewing-di.md) gives geography more emphasis at a distance. A colour treatment of a recorded view cannot demonstrate what happens behind the next ridge when the camera turns.

## Decision
Keep the [one baked height field](0017-one-baked-height-field.md) and the existing 3D camera throughout the blend. At an identical camera pose switching the art treatment must leave elevations, silhouettes, depth occlusion and picking unchanged. No flattening or vertical exaggeration as a function of atlas strength. Allow slope shading, colour and detail to change. A pass stays lower than its shoulders, a bridge spans the channel and a waterfall still drops between two levels.

## Why
A player must be able to read the shape of the country from above and see the same shape in profile.

## Consequences
At a fixed zoom compare atlas off, partway and full from overhead and from both sides of a ridge. Check the same terrain hits and foreground occlusion, including during rotation. A loss of relief common to both views belongs to the terrain detail system. The [world-only trial and zoom range](0376-try-the-atlas-beyond-the-aerial-view-in-the-open-world.md) remain proposed. See the [implementation plan](../plan/living-atlas.md#keeping-the-atlas-in-3d).
