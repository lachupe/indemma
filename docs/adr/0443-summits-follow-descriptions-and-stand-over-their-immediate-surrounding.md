# 0443 — Summits follow descriptions and stand over their immediate surroundings
Status: accepted
Date: 2026-12-20   Decided by: the user
Tags: land, hills, heights   Tickets: FIX.798

## Evidence
The user on FIX.798, 2026-12-20, “Use the room descriptions and compare each summit to its immediate surroundings.”

## Context
The previous trial treated the highest room around an entire connected hill group as the neighbour of every summit.
It also promoted a slope to a summit whenever the group had no stated top.

## Decision
Classify the summit from the room's own words. A name can fill a gap when the words are silent (ADR 0211).
Compare each summit with its immediate surroundings. Keep exits walkable and the existing lift cap.
Following ADR 0053, adjacent rooms on the same top stay level unless their words describe a climb or descent.

## Why
A range can contain many separate peaks. A distant pass is a poor measure of a particular hilltop.
For example, the frozen basin at Atop a Whispering Mountain is in the summit area, and the path climbs east to Howling Mountain.

## Consequences
The full perimeter comparison in the original FIX.798 proposal is superseded. The lift and the final ground
verification must use the same local neighbours. Preserve vertical exits and named blockers.
