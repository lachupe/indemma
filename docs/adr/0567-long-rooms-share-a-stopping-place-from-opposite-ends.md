# 0567 — Long rooms share a stopping place from opposite ends
Status: accepted
Date: 2026-12-27   Decided by: the user
Tags: layout, movement   Tickets: FIX.1990

## Evidence

On 27 December 2026 the user said “It is better to use this connector roads.” For retained long rooms, “the person entering from south and from the north should still land in about the same spot.”

## Context

An offset in the arrival room's coordinates grows with the length of the room. A path through Rivendell's covered courtyard also leads away from the straight walking line when the geometric centre lies well beyond the crossing.

## Decision

Prefer compact rooms and connector roads. A room stretched along a route should have a common safe stopping area for players entering from opposite ends. Preserve doorways and the path taken to reach that spot. At a junction the common stop should follow the actual crossing.

## Why

Different stopping positions in the same room make the routes in Rivendell and Moria hard to understand.

## Consequences

Check both directions, including stops on the return route. Keep stairs, roofs, constrained thresholds and the walkable floor safe. The rule sets no numerical ratio. The implementation and its tests define which shapes use it automatically.

## Sources

FIX.1990, the player's report at 114373 and discussion of Rivendell and Moria, 27 December 2026.
