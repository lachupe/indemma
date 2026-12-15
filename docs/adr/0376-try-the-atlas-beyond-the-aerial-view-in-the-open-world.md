# 0376 — Try the atlas beyond the aerial view in the open world
Status: proposed
Date: 2026-12-15   Proposed by: the user
Tags: art, camera, rendering   Tickets: FEAT.624

## Evidence
Advanced Graphics, feedback on the first film, 2026-12-15. “Like a bit later then birds flight.” “Also, this is an instance. I get the point, but this likely has to be available only in the big world.”

The user continued, “The atlas may also rely on the actual terrain of the rooms much more.” The first study was “a bit too washed out, but quite artistic”. The [interactive map reference](https://swordcoastmap.com/middle-earth) came with the qualification “But not as much ink and paper though, or with greater detail.”

## Context
The first film pulled back inside the local space of Bree. It illustrated the visual language but exposed the limits of an instance. A high camera over a town can still be a view for play. A regional survey serves a different purpose.

## Decision
Trial the cartographic treatment only in the main world. Keep ordinary 3D lighting, surfaces and shadows throughout street and bird’s-eye views. Begin the blend beyond the aerial view and strengthen it as routes between places become readable. Pitch alone never activates it. Keep normal distance filtering and detail management at every scale.

Check the active coordinate frame. A town visible as a landmark in the world may be drawn on the atlas. Entering that town’s local space must clear the effect immediately even if the zoom was retained. Treat an unknown or changing frame as ineligible. Re-evaluate the current zoom on return. Preserve discovery and label visibility.

Derive the map from the game’s terrain and connected routes. Strengthen roads, distinguish trails, join wet ground into water bodies and let neighbouring rooms reinforce the character of plains, woods, hills and settlements. Keep colour, detail and relief. Use ink sparingly and keep paper texture faint. Refer to the [author’s explanation of drawing from geographic layers](https://github.com/bburns/Arda/issues/5) for context. Use Indemma’s own data and artwork.

## Why
A local space lacks the continuous surrounding landscape that gives meaning to cartography. A traveller should still be able to inspect a town from high above in ordinary 3D.

## Consequences
This is a trial under [ADR 0373](0373-a-living-hand-painted-atlas-changes-artistic-treatment-with-viewing-di.md). Its artistic direction stands. Test at the [Old East Road](../plan/living-atlas.md#open-world-trial) with the Pony as the instance control. The Nearby view is a test reference. Neither a final threshold nor a shipping effect has been chosen.
