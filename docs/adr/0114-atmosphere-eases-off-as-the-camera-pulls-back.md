# 0114 — Atmosphere eases off as the camera pulls back; it never costs the user the map
Status: accepted
Date: recorded 2026-09-22   Decided by: the user
Tags: rendering, camera, art

## The user's words
> gets darker when I zoom out in indoor rooms

And, on roofs: "get transparent as well when camera is close or so (similar to the walls)".

## Context
Indoor and under-rock rooms were lit dimly, with the distant map darkened to match, at every zoom level.

## Decision
- Any effect that dims or stands in front of something (indoor dimming, fog, weather, night, crowds) eases off as the camera
  pulls back: mood at room framing, gone by the time the view is a survey.
- An effect is not acceptable merely because it is faithful to how the place would look.

## Why
Pulling the camera back is how the user reads the map.

## Consequences
Refines [0012](0012-muted-tolkien-art.md) ("Lighting, mood and palette never obscure the readable map"). When a model fades
for the figure is decided by the newer [0092](0092-model-fades-only-when-it-covers-the-figure.md).

## Sources
The session notes, 2026-09-22.
