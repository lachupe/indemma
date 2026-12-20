# 0439 — House kit prototype uses one building plan and measured supports across views
Status: accepted
Date: 2026-12-20   Decided by: the user
Tags: houses, walls, terrain, doors, instances   Tickets: FEAT.633, FIX.1291, FIX.1292, FEAT.689, FIX.1293, FEAT.690, FEAT.691, FEAT.692

## Evidence

House Kit decision, 2026-12-20, accepting the root cause plan. “Keep everything on the prototype branch until I have checked it again.”

## Context

Bree repeated wall and doorway decisions in the visible house and the playable room. A floor offset and grouping adjacent roofs also changed what the player saw on entry. A local fixture missed the error after placement.

## Decision

Use the owning side stretches and actual ways to describe one building across exterior, interior and cutaway. Give each wall face its own finish. Respect explicit grouping under ADR 0434 and the one wall rule in ADR 0402. Use measured ground, threshold and endpoint heights in the active space to support buildings and special structures. Judge final transformed geometry and return visits.

## Engine scope clarified on 2026-12-20

The user in the House Kit chat said “This is not about the buildings everywhere, this is about the engine, the mechanics of the game.” They asked for “Terrain in instances, doors and houses working together” and “Different parts make decisions about the same house. This is the root cause.”

Apply this to the shared engine. Treat each test location as evidence. Resolve the real way, its wall and the occupied rectangle before selecting art. Use the same dimensions, floor and owner across terrain, wall, moving leaf, room and exterior. Exercise game commands in both directions. Keep one visible owner per active frame and synchronize cached views through the existing game state.

## Ground and wall ownership clarified on 2026-12-20

The user asked for the building to “sit” in a socket and clarified “For both indoors and outdoors inner walls”. They then asked for “the same fiding and flattening the place for the house, then deciding and placing the basement, then our calculations on top.”

Use the special-object footprint and ground survey approach of ADR 0146. Locate the site and entrances, prepare the ground and supports, then derive each storey’s walls, partitions and openings from the plan. Terrain can change the depth of support. It must not move one wall away from the floor or roof.

## Consequences

Start with Bree in [goal 9](../plan/house-kit-track.md#prototype-roadmap). Preserve the Fornost approach. Keep the old representation on unverified sites, including miniature sockets. Remove legacy house rendering only after coverage is demonstrated. This decision authorizes local prototype work only.
