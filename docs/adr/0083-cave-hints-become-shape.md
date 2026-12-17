# 0083 — Cave structure hints become the shell's shape; no archway objects in caves
Status: accepted
Date: 2026-11-23   Decided by: the user
Tags: caves, doors, special-places   Tickets: FEAT.212

## The user's words
> there is no need to place an extra archway object. this is the goal of the cave system to take some hints about the cave structure and realize them

On an archway piece in a cave: "should like never be the case. Even for the door, i think we should generate an archway and then cover it with some rubble".

## Decision
Text hints about arches, openings and doors in the rock are realized in the cave shell's own geometry: plain cave exits are
openings carved by the shell; a shell room's door has no placed frame (the shell carves the arch, a shut door is rubble in
it). Real doors stay real (the dragon's boulder). When a text names a structure, add it to the shell's field, ceiling or
floor before reaching for a prop.

## Why
That is the cave system's job.

## Consequences
Limit (the user, 2026-11-23: "I don't remember such rule"): this covers arches, openings and doors, not formations such as
flowstone, stalactites or curtains, which are judged on fit and look.

## Sources
The coordinator's notes, 2026-11-23.
