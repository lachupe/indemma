# 0130 — Special side looks come from an explicit hand list; every other room keeps its walls
Status: superseded by 0499
Date: 2026-10-04   Decided by: the user
Tags: sides, readings, overlays   Tickets: FIX.69

## The user's words
> If needed we can just list all rooms with this speacial treatment, the others just get walls as always
> Rooms like 108298, 1368, 1367 should have a wall to the west, where it is due. Shoreline rule is a mistake and only exceptions should be treated differently.

## Context
FIX.69(a) opened 58 shore sides to the sea by a rule inferred from the rooms' words, water rooms and waterfronts. At the Gulf
of Lhun the user gave the list: 104383-104392, 110691, 110690, 110701, 110700, 110698, 110699, 110704, 110563.

## Decision
- A special treatment of room sides (open water, a cliff over the sea, a gap) comes from an explicit, extendable hand list
  (room, sides, treatment, in one data file); every other room keeps its normal walls.
- A rule is proposed only where the user asked for one. When a rule produces wrong cases the user points out, fall back to
  the list rather than tuning the rule.

## Why
The broad shoreline rule opened sides that should be walls.

## Sources
The coordinator's notes, 2026-10-04; FIX.69.
