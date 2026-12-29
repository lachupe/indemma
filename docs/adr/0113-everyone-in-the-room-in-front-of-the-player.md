# 0113 — Everyone in the room stands in front of the player; nothing is placed or told relative to the player's back
Status: accepted
Date: recorded 2026-09-23   Decided by: the user
Tags: figures, camera, ui

## The user's words
> there is no such thing as 'someone arrived behind you' in the game. Unless its a sneaky backstabber
> So view spot and spots where the others are placed are important

## Context
A first-person view was being added and the player's figure ended each step with its back to where it came from.

## Decision
- The viewpoint and the placement of others are one design: everyone MUME lists stays in front of the player and inside the
  first-person camera's view.
- The player stands just inside the side they came in by, facing into the room; everyone else fills rows ahead, faces the
  player and stays inside the walls. Hand-placed spots in the overlay editor win.
- Arrivals come through the doorway MUME names and walk to a place in front; departures leave the same way.
- Events are never phrased relative to the player's facing ("behind you", "to your left"); relative keys in first person are
  only an input convenience, converted to compass words before anything is sent.
- The one exception worth allowing is a backstab.
- 2026-12-29 (MAPEDIT.1769): "in front of the player and inside the view" applies from room entry, no longer from a change of
  view. The user: "We should fix NPCs, they shouldn't all turn around and to you as soon as you turn on FPS mode". Going
  into or out of first person moves and turns nobody in the room, in view or not; only one standing inside the camera steps
  aside, without turning. Whoever arrives afterwards takes a place by the rules, and those standing keep theirs.

## Why
In MUME everyone in the room is listed and seen, and directions are compass directions.

## Consequences
Refines [0012](0012-muted-tolkien-art.md) ("Everyone in the player's room stays visible").

## Sources
The session notes, 2026-09-23; docs/decisions/current-project-decisions.md "Readability, discovery and figures".
