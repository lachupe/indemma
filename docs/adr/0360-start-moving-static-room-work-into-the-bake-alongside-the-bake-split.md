# 0360 — Start moving static room work into the bake alongside the bake split
Status: accepted
Date: 2026-12-14   Decided by: the user
Tags: bake, perf, rooms   Tickets: PERF.36, PERF.108

## The user's words

> Ok, start planing, aligning with the bake session and working on the actual transition of additional things to bake.
> I recall props, sides or edge and apparently screating scene nodes?
> This should be the main goal.

## Context

The earlier performance plan deferred the work until the bake split was complete. A player in Bree saw lamps
replaced minutes after arrival. Room builds still decide placements, read individual wall modules and construct props.
The bake session is measuring how far a one-room edit reaches.

## Decision

Start the static room work now, in isolation and in agreement with Bake reshaping. Prioritize props and the side
and ground data they use. The performance track owns the migration and its client readers.

## Why

The user wants the detail delay addressed at its source. See the measurement split in the room build plan.

## Consequences

The first branch adds an index to the existing export. Keep the current package and one-room comparison separate.
The client still attaches live scene objects. How many objects can be replaced by precomputed instances depends
on how they are picked, hidden, animated and lit. Measure that separately from load time.

## Sources

[Room build plan](../plan/room-build-track.md), PERF.36 (streamed room tiles), PERF.108 (ground and sides),
performance and bake sessions on the board, 2026-12-14.
