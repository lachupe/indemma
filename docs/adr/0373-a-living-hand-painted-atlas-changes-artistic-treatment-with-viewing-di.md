# 0373 — A living hand-painted atlas changes artistic treatment with viewing distance
Status: accepted
Date: 2026-12-15   Decided by: the user
Tags: art, camera, rendering   Tickets: FEAT.624

## Evidence
Advanced Graphics, 2026-12-15. The user endorsed “a living, hand-painted atlas of Middle-earth” and “The renderer could progressively change its artistic treatment with camera distance.”

## Context
At street level a dark joint describes a stone. Hundreds of those same joints seen from above can obscure the road. Simplifying a mesh alone cannot settle that competition for attention.

## Decision
Compose each place at three scales. At close range show the craft and use of individual objects. In the neighbourhood view emphasise the shapes of buildings, clearings and paths. In survey views give the strongest contrast to geography, routes and known landmarks. Blend between these treatments as the view changes. Keep the same world, navigation and discovery state throughout.

## Why
A player should recognise the country they walked through when they pull back to plan the next journey.

## Consequences
Extend the figure-relative distance dial and zoom in [ADR 0069](0069-landscape-camera-and-distance-dial.md). Preserve its fixed geometry, [discovery](0011-discovery-hides-undiscovered.md) and [survey readability](0114-atmosphere-eases-off-as-the-camera-pulls-back.md). No distance thresholds, new effects or shader costs have been approved. See the [art direction and first experiment](../plan/living-atlas.md).
