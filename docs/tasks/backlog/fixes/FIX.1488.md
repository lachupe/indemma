---
id: "FIX.1488"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "lighting_smoke walks between two roofed rooms of one house and matches entering each directly"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_file_sizes"
deep_check: "lighting_smoke after review"
---

# FIX.1488 — Walking between two rooms of one house keeps the first room's sky, haze and fog
## Goal and scope

Request: found by the review of [FEAT.712, daylight](../features/FEAT.712.md), 2026-12-22 (`<storage>/topics/light712/review-half.md`, finding 5). Not asked for by the user.
Outcome: walking from a roofed room with a door to the open into a roofed room of the same house without one, and back, each room gets its own background, horizon, exposure and fog. Today the first room's stay while the hour and weather hold still.
Constraints: The cached skies stay: the light is not worked out again every frame.

## Acceptance

- Both rooms show their own values after the walk, in both directions, at a settled hour.

## Validation

lighting_smoke walks between two such rooms and compares with entering each directly.

## Decisions and evidence

Cause, read in code: `target()` in `src/runtime/render/map_lighting.gd` reads `outside_seen` for a roofed room in an instance, and the key of `_skies()` does not hold it. Not seen in the game yet.

## Handoff / resume

Updated: 2026-12-22, Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build it when the Bree plan allows
Blockers / unverified: none
