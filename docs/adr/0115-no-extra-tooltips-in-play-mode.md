# 0115 — No extra tooltips in play mode; explanations belong in the editor
Status: accepted; superseded in part by 0226 (tooltips that name are allowed in play)
Date: recorded 2026-09-24; exceptions 2026-10-01, 2026-10-06   Decided by: the user
Tags: ui, hud

## The user's words
> No need for extra tooltips in non-editor mode.

## Context
Ground cover work listed as unfinished "a tooltip saying whether a room's snow was seen there or lent it".

## Decision
- When a feature has something to explain (where a value came from, how sure it is, what state lies behind a look), it gets
  no tooltip in play mode, and a missing one is not listed as unfinished work. If worth showing, it goes in the overlay
  editor (F6) or its panels.
- Exceptions the user asked for: hover cards for a mob's known stats and an inventory item's stats (2026-10-01, TODO 12.7),
  and the zone name when the mouse is over a zone on the map (2026-10-06, FEAT.6). Further exceptions only on the user's word.

## Why
Not recorded beyond the quote.

## Consequences
Goes with restrained on-screen text ([0116](0116-screen-text-small-constant-short.md)).

## Sources
The session notes, 2026-09-24; TODO 12.7; FEAT.6; docs/decisions/current-project-decisions.md "Readability, discovery and figures".
