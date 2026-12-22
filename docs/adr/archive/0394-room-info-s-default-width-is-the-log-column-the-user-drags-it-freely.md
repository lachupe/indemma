# 0394 — Room Info's default width is the log column; the user drags it freely
Status: superseded by 0491
Date: 2026-12-16   Decided by: the user (via the coordinator's question 7196e377dfe5)
Tags: hud, room-info, layout   Tickets: FEAT.27, FIX.1146

## Evidence
The coordinator asked which rule wins at 1280: FEAT.27's 80-character default or FIX.1146's width cap.
The user chose the FIX.1146 cap: "width limit at 1146 (i mean width default setting, allow the user to drag
it as he wants)".

## Context
FIX.1146 caps Room Info's default width at the log column (448 px at 1280) so windows clear the action
and status rows. FEAT.27 set the default to 80 monospace characters of prose, which no longer fits there,
so figure rows wrap at the default width and room_card_smoke failed. Restoring the wider default broke the
dialog and character-sheet fits at 1280.

## Decision
- Room Info's default width is `Hud.room_card_width()`: the 80-character prose width, capped at the log
  column's width.
- The user drags Room Info to any width they want; a dragged width is kept.
- A card at least 80 characters wide shows one line per list row; a narrower card wraps its rows.

## Why
The user wants the FIX.1146 layout as the default and keeps control of the width by dragging.

## Consequences
Revises FEAT.27's clause "Default room-card width should fit 80 monospace characters" and the Decisions
line "the card's default width is 80 monospace characters": 80 characters is now the width at which
rows stop wrapping, not the default. FEAT.27's "Respect deliberate resizing/saved size" stands.
Open: `Hud.window_width` and the saved-layout read clamp a dragged Room Info width to 0.45 of the screen;
whether that cap stays under "drag as he wants" is raised on the status board.

## Sources
FEAT.27, FIX.1146, status board question 7196e377dfe5 and reply 0bb9d0eaaff9 (2026-12-16),
`src/runtime/hud/hud.gd`, `tests/room_card_smoke.gd`.
