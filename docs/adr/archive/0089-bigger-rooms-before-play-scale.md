# 0089 — Great halls and caverns get bigger rooms first; a scaled play zone is the fallback
Status: superseded by 0479
Date: 2026-11-24   Decided by: the user
Tags: scale, caves, blue-mountains, layout   Tickets: FEAT.268

## The user's words
> props in the room will increase in size. This becomes overly complicated

> I do not like this solution [play scale] much in general ... bigger rooms

## Context
The scaled play zone (FEAT.268) shrinks figures in huge halls; props in that room and the rooms nearby then change size.

## Decision
Bigger rooms (a hand size, the level re-placed, caverns grown into free cells) are the primary answer for huge halls and
caverns; the play scale is the fallback where rooms cannot grow. Where the play scale is used, props at the room's scale are
decided in the bake, wall props are scaled and kept on their walls.

## Why
Play scale makes the props of a room and its neighbours change size, which is overly complicated.

## Sources
The coordinator's notes, 2026-11-24.
