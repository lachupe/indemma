# 0435 — Game windows move and resize, and keep their place between starts
Status: superseded by 0491
Date: 2026-12-19   Decided by: the user
Tags: hud, ui, windows, layout, settings   Tickets: FEAT.684

## Evidence
The user, 2026-12-19: "Lets make all dialog windows used in game (at least the main playable time) resizable
(from certain min size) and movable. Rememner sizes and positions for the next start."

## Context
Game windows were placed by their own placers (`WindowPlace` for popups; the group window, Settings, the log's
settings, the loot dialog and Room Details by themselves). Only Room Details could be resized (its size kept for the
session) and only Field Intel could be moved (its offset saved), each with its own code.

## Decision
- Every game window (each popup placed by `WindowPlace`, and the group window, Settings, the log's settings, the
  loot dialog, Room Details and Field Intel) moves by dragging its title or free background, and resizes from its
  right edge, bottom edge and bottom-right corner (the same grips as the room card and the log).
- A window never shrinks below 240 × 140 or below what its content needs at that size (scroll bodies shrink first).
- The place and size the user left a window at are kept per window in the HUD settings (`hud.windows`) and used
  on the next start; a kept place outside a smaller screen is brought inside it.
- Double-clicking a window's free background forgets its kept place: it goes back to its own place and size.
- One owner: `WindowFrame.settle()` (src/runtime/hud/window_frame.gd) applies the kept place after a placer's
  default; no window keeps its own drag or size code.

## Why
The user wants control over where windows stand and how big they are, kept across starts.

## Consequences
Room Details' session-only dragged size and Field Intel's own offset (`intel_offset`, `intel_custom_pos` in the
HUD settings) are replaced; an earlier Field Intel offset is not carried over. Cards tied to a point (examine,
thing card, hover card), the room card and the log (resized by their own grips, ADR 0394) are not windows here.

## Sources
FEAT.684, src/runtime/hud/window_frame.gd, src/runtime/hud/window_place.gd, tests/window_move_resize_smoke.gd.
