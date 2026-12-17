# 0069 — A landscape camera and a distance dial, measured from the figure
Status: accepted
Date: 2026-11-16   Decided by: the user
Tags: camera, scale, dial, rendering   Tickets: FEAT.104, FEAT.291, FEAT.294, FEAT.298

## The user's words
> 100 percent positive

(on the landscape camera.)

## Context
The scale discussion of 2026-11-16 replaced FEAT.104's outdoor scale idea.

## Decision
- Landscape camera: the orbit camera at a low tilt (about 13-20 degrees) with the horizon in view, possibly the main mode;
  third person indoors with a lid cutaway; camera-relative WASD.
- Distance dial: one value from the distance to the figure (the user chose the figure, not the camera) plus zoom; each kind
  of thing reacts its own way. Area things (trees, crops, scattered pieces, hedges, rock lines): few and big near, many and
  small far, by rank. Buildings about 0.8 of the room near, smaller far. Entrances, towers and miniatures keep more size.
  Land, roads, water, bridges, ships and gates are fixed; figures, mobs and loot keep a readable size. The ground is fixed
  in the dial. The playable area is the near end of the dial.

## Why
Not recorded beyond the test pictures.

## Alternatives considered
A 160-unit grid, one global shrink factor, and a second drawing of the room: all tried or discussed and rejected.

## Consequences
Detail is placed at scale 1.0 for now. Buildings on the dial (FEAT.297) go with the special objects and houses.

## Sources
The coordinator's notes, 2026-11-16 and 2026-11-17; docs/tasks/distance-dial/spec.md.
