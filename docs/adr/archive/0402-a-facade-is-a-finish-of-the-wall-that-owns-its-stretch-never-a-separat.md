# 0402 — A facade is a finish of the wall that owns its stretch, never a separate layer
Status: superseded by 0505
Date: 2026-12-16   Decided by: the Stabilization session, on the user's report
Tags: walls, houses, town, kits   Tickets: FIX.793, FEAT.612, FEAT.633, MAPEDIT.1453

## Evidence

The user, 2026-12-16, on MAPEDIT.1453 (Old Courtyard 5584): "Wtf is with this bree addition to the walls everywhere now? This does
not work!", and the same day: "The double walls and bree houses upper parts seem to be the biggest issue." The cause study
(<storage>/ticket-analysis-1216/double-walls-causes.md): TownFacades (FEAT.612, 2026-12-13/14) laid its own course of plinth, plaster,
timber, gable, slate and chimney at the side's line on 420 sides of 269 rooms across the map (tents, hide huts, orc keeps, Fornost's
market among them), decided by four runtime tests and never by the side's owner (fact side.stretch_owner); FEAT.612 had asked for
facades only where Bree's houses face streets.

## Decision

What dresses a wall's face (a half-timbered upper storey, a plinth, a gable) is a finish of the one piece that owns that stretch of side
(ADR 0234, FIX.793), chosen where the owner is decided. No runtime layer lays its own course on a side line. TownFacades and the upper
and gable windows RoomWindows added for it are deleted; the Bree upper storey comes back as the town house kit's finish of the owning
wall (FEAT.633), only on the faces the bake marks a town house's street face.

## Why

A second layer on a line it does not own is a double wall by construction, and runtime word tests cannot know the owner.

## Consequences

Bree loses its half-timbered upper bays until FEAT.633 lays them. RoomWindows keeps its ground-floor windows; the facts row
rooms.town_facades is removed.
