# 0558 — A cave opening is a rock hole of its own height, held by the people's posts and beam
Status: accepted
Date: 2026-12-25   Decided by: the user (openings, square exits, orc piece); the session (table by people, one support an opening)
Tags: caves, doors, ways   Tickets: FEAT.754, FIX.1676

## The user's words
> Openings - do it

> I placed some tickets about square entrances and exits of the caves. … I for example am ok with adding some sort of mine equipment holding the square exit. THis will make it look more natural.

> I don't know about supports. Probably for now everywhere, later replaced by local versions. Align with the House kit sessions

> Neither timber model we have fits: … Then do orcish special edition model

## Decision
- The cave shell closes the rock round every way to the way's own width and height, from both rooms. Rooms of different heights meet at the lower opening, not in a slot to the higher roof.
- Such an opening is held by two posts and a beam: one support an opening, never where a kit frame is drawn, never where the shell closes no rock.
- The pieces come from one table by people (`supports` in data/props/wall_kits.json). Default: a plain timber post. Orc caves: their own post and skull beam. Dwarven: none until their kit brings a piece.
- A hidden way shows neither opening nor support until it is found (ADR 0504).

## Why
The square cut exits looked built by nobody. Timber makes them a mine's work, and natural rock everywhere else.

## Consequences
Revises ADR 0083 in part: posts and a beam may stand in a cave opening. Its ban on archway objects and carved frames stays.

## Sources
The user's messages of 2026-12-25 to the Orcish caves session and on the board.
