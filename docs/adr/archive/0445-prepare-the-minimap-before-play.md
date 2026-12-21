# 0445 — Prepare the minimap before play
Status: superseded by 0469
Date: 2026-12-20   Decided by: the user
Tags: perf, hud, start-up   Tickets: PERF.145

## Evidence
The user on 2026-12-20 requested “Preload the minimap and its data before we let the player in.”

## Context
Building room colours, roads and exit symbols on first sight spread the arrival map over as many as 30 frames.

## Decision
Play waits for the minimap. Prepare the room data the active map mode permits across all levels and fill the
starting view during startup. Preserve the character's discovery rules.

## Consequences
The client retains prepared room data for travel. The visible tiles still follow the viewport and zoom.
A change of character knowledge must refresh affected data. Shader compilation may still continue after entry.

## Sources
PERF.145, ADR 0404, src/runtime/app/startup_watch.gd, src/runtime/hud/minimap.gd
