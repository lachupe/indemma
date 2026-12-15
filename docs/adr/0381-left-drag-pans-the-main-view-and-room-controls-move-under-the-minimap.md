# 0381 — Left drag pans the main view and artwork sits under the minimap
Status: accepted
Date: 2026-12-15   Decided by: the user
Tags: ui, camera, hud   Tickets: FEAT.628

## Evidence

The user requested “Left mouse click + hold + move -> pan the view. Same as minimap does.”
For the room mode button the final instruction was “Actually just hide it.”

## Decision

Pan the main view on a primary drag by default. Keep normal clicks and offer Reset view as a quick action.
Place room artwork directly below the right edge of the minimap. Keep room mode selection in the gear menu.

## Why

The main view and minimap should respond to the same drag gesture.

## Consequences

The primary gesture keeps its own click semantics. The existing camera reset restores follow.
ADR 0117 still applies to keyboard shortcuts.

## Sources

FEAT.628, user request of 2026-12-15.
