# 0566 — A room's containers stand where the room puts them, not where the player looks
Status: accepted
Date: 2026-12-27   Decided by: the user
Tags: rooms, containers, runtime   Tickets: FIX.1967

## Evidence
The user's map request of 2026-12-26 from the Goat Paddock: "crate or checst in a room does not remember its place".

## Context
The observed containers of a room (MMapper.Room.Contents) were placed from the player's spot and facing: a chest
stood ahead of the player, and a chest prop behind them was moved into view. Each visit from another side moved it.

## Decision
Where an observed container stands is a function of the room and its listing only, never of the viewer. A chest the
room's words placed is never moved. Containers that stay (chest, crate, furniture) are placed before those that come
and go (a carried bag, a corpse), so a dropped bag moves nothing.

## Why
A thing in a room has one place; the player must find it where it was.

## Consequences
A container may stand behind the player or the camera. The rule that nobody stands behind the player (0090's line
in the standing summary) keeps holding for people, not for containers. Replaces the placing of FIX.709's checks.

## Sources
FIX.1967, src/runtime/features/container_view.gd, tests/containers_smoke.gd.
