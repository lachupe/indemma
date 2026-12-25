---
id: "FEAT.186"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted land, water, doors list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.186 — A horizontal exit that climbs or drops several storeys (the trail west of NOC, the Slagpit run): draw it as a switchback or ladder trail
## Goal and scope

The user, 2026-11-03 (not urgent, a TODO): the trail west of NOC, from the Slagpit: south, east, north and then all west.
Some rooms are fine, but about two of them climb or drop about three storeys on a plain east-west exit. The placement,
the room names and the descriptions all justify the height, so the heights are right; it just looks unlikely to walk
a level exit that falls three storeys. Wanted: draw such an exit as what it must be on the ground, a switchback
(serpentine) trail or a ladder-like stepped path down the slope, cut into the side between the two rooms.

Make it a rule, not a one-place fix (AGENTS.md principle 1): a horizontal exit whose two floors differ by more than a
walkable slope over the distance between them gets a switchback or stepped way, chosen by the steepness and the words
(trail, path, stairs, ladder, ledge). It belongs to the edge record of the borders and edges work (FEAT.67, the edge
kind OPEN with a steep profile; DESIGN.md in storage borders-design-2026-11-03, the "profile" modifier and R3) and the
ways code (RoomWays, ground-and-ways).

## Acceptance

- Every horizontal exit steeper than the walkable limit is drawn as a switchback or stepped way that a figure walks
  without floating or sinking; the two rooms' floors are unchanged.
- The Slagpit trail west of NOC reads as a plausible mountain path (the user's look).

## Validation

A rule smoke over synthetic steep exits (a switchback is placed, the walked line stays on the ground, its grade is
under the limit); the user's look at the Slagpit trail. First step: a census of horizontal exits by height difference
over distance, to find the trail's rooms and every other case.

## Decisions and evidence

Source: the user, 2026-11-03, in the borders discussion ("Just add this to a TODO list, this is not urgent").
Rooms: start from 101262 A Slag Pit in adra.xml and follow S, E, N, then W.

## Handoff / resume

Updated: 2026-11-03 CET
Commit: none
Implemented: nothing; filed.
Validation: none.
Next action: the census of steep horizontal exits, when the edges work reaches the profile modifier.
Blockers / unverified: which rooms exactly; "NOC" as the user names it.

Epic: FEAT.272 (exits down and up), 2026-11-17

Stale 2026-11-29: dated 2026-11-03; its level-exit case (the trail west of NOC) predates the way rewrite. FEAT.272 S1 re-checks it; not deleted.

## Closed by the user, 2026-12-25

> close

Source: in chat to Orga Small, 2026-12-25 (pasted land, water, doors list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
