# 0092 — A model turns see-through only while it really covers the figure
Status: accepted
Date: 2026-11-24   Decided by: the user
Tags: rendering, camera, models   Tickets: FIX.624

## The user's words
> The dome should not be see through all the time.

## Context
Durin's Tower's snowy dome on the Peak of Zirakzigil (38005) was faded in every view from the summit, because the figure stood inside the box of the model's wide skirt.

## Decision
The see-through fade applies only when the line from the camera to the figure's middle crosses the model's own triangles. Standing inside a model's bounding box beside it does not fade it.

## Why
A landmark seen half-transparent all the time looks broken.

## Consequences
PortalIcon keeps the box as a quick test, then ModelSight.covers() decides.

## Sources
The coordinator's notes, 2026-11-24; FIX.624.
