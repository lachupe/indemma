# 0117 — Letter keys are for play; camera, view and interface functions go in menus
Status: superseded by 0483
Date: 2026-09-23; named letters 2026-09-25   Decided by: the user
Tags: ui, hud

## The user's words
> They should not be hotkeys

(of the letter keys for the room view F, the whole map R, facing north H, see-through walls C and the projection P.)

## Context
Those letters and Tab (pinning the menu) were bound to view functions; they were removed and the functions moved to the Map
menu and a clickable Pin box.

## Decision
- A camera, view, display or interface function goes in the edge menu or another clickable control, never on a letter key or
  Tab, unless the user names the letter.
- The user's named exceptions: M (large map) and I (inventory), 2026-09-25, each also in a menu; V (first person) kept "for
  now".
- If it is unclear whether a new function counts as play, ask the user before giving it a letter.

## Why
The letters and the keypad are the player's hands on the game: movement now, combat actions later.

## Sources
The session notes, 2026-09-23 and 2026-09-25; docs/decisions/current-project-decisions.md "Readability, discovery and figures".
