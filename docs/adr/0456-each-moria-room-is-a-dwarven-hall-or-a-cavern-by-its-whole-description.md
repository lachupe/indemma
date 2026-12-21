# 0456 — Each Moria room is a dwarven hall or a cavern by its whole description and terrain
Status: accepted
Date: 2026-12-22   Decided by: the user
Tags: caves, culture, dwarves, kits, readings   Tickets: FIX.1407

## Evidence
> It's a mix, i guess. Some rooms are dwarven halls for sure, some are caverns. We need to read the whole description and use terrain data to decide

The answer to the conflict between [0150](0150-moria-built-rooms-keep-the-dwarven-kit.md) (passages and tunnels keep the dwarven kit)
and [0229](archive/0229-in-a-place-that-states-its-walls-a-hall-keeps-the-kit-and-a-passage-or.md) (passages and mines hewn or dug are cut rock).

## Context
0150 set one answer for all of Moria's built rooms. 0229 splits halls from passages and mines by the room's name.

## Decision
- No single rule covers Moria. Each room is a dwarven hall or a cavern on its own evidence.
- The evidence is the room's whole description, not its name alone, together with its terrain.

## Why
The user: some rooms are halls for sure and some are caverns.

## Consequences
- Revises 0150 and 0229 in part, for Moria only: neither a default for the whole place nor the room's name decides alone.
  0229 stands for the other places that state their walls. A hand's masonry on a room still wins.
- FIX.1407 reads the rooms and applies the result. Until it lands the game draws Moria by 0229's code.
- Open, not decided here: what decides when description and terrain disagree. 0229 notes that MMapper's terrain does not tell halls,
  roads and tunnels apart in Moria.

## Sources
The user's answer in the documentation session, 2026-12-22; FIX.1407.
