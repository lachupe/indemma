# 0018 — Raise or lower an outdoor room by land or hand elevation, never by a storey
Status: superseded by [0203](0203-outdoor-up-down-rooms-that-are-truly-stacked-may-sit-on-a-storey.md) (only for truly stacked up/down rooms; land or hand elevation for height stands)
Date: 2026-10-16   Decided by: the user
Tags: heights, layout, land   Tickets: MAPEDIT.45

## The user's words
> Wtf happened with the ledge?

## Context
In MAPEDIT.45 round 4, rooms 8237-8239 put one storey up vanished when seen from the trail below, and the Ledge 8207
one storey down showed the whole world gone: the window draws the body's storey and those under it.

## Decision
To make one outdoor room higher or lower than its neighbours, never give it a storey (`at` z = 1 or -1). Use the land
(relief prominence/class, the bake) or a hand `elevation`. Storeys stay for real stacked places: towers, caves, a room
under a bridge deck.

## Why
The storey window hides other storeys, so an outdoor room off the ground storey disappears or blanks the world.

## Sources
The coordinator's notes, 2026-10-16.
