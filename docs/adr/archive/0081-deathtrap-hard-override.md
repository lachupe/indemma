# 0081 — A death-trap fall is a drop into a cavern; no death trap gets a red plate, city texture or road
Status: superseded by 0492
Date: 2026-11-22   Decided by: the user
Tags: deathtraps, rooms, land

## The user's words
> Death trap should be just hard override - drop into cavern or so. No city texture or road. No red hughlught.

> Well, not all death traps are drops, but this one for sure is

> keep the skull post! forever! ;)

## Context
Death-trap rooms (6587, 119692, 15252) were drawn as red-outlined brick floors, like a broken city tile in the land.

## Decision
No death-trap room gets a red plate, city texture or road. A room whose words are a fall (`bake/falls.py`, about 32 rooms)
is the hard override: the ground drops away into a dark cavern or pit. Other death traps are drawn as their words say. One
rule, not per room. The skull post stays on death traps.

## Why
The red brick plate looked like a broken tile.

## Consequences
Supersedes [0013](0013-deathtraps-warn-and-omit.md). Death-trap drops are deep ([0053](0053-land-follows-passability.md)).

## Sources
The coordinator's notes, 2026-11-22.
