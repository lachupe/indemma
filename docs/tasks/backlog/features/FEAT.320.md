---
id: "FEAT.320"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-20"
---

# FEAT.320 — Forest rooms read: where the room ends and which exits are open (Mirkwood)
## Goal and scope

The user, 2026-11-19, after playing in Mirkwood the day before: "It is VERY hard to understand where the edges of the
room are, which exits are open and which are not :(".

In a dense wood every side looks the same: trees and undergrowth run on across the room's border, so the player cannot
see where the room ends, and an open exit looks like a closed side. Goal: in a forest room, standing in it at play
height, the player sees at a glance (1) the room's own ground, (2) every open exit as a way through, (3) every closed
side as a barrier.

Proposal (coordinator, to be judged on pictures):
- **Closed side between two wood rooms**: a dense band along the side: thicket, tangled undergrowth, fallen trunks,
  close trunks; darker under it. Reads as "no way". Uses the side's own kind where the readings name one (webs,
  thorns, a wall); a plain wood side gets the thicket.
- **Open exit**: a trodden way from the room's middle to the side and on into the next room, the band left open
  there, a few trunks lining it. A path the room's words name keeps its own look; else a faint trodden track.
- **The room's own ground**: a clearer, trodden floor in the room's middle, trees thinning toward it, so the room's
  extent reads; trees stand mostly in the band between rooms.
- Same per-side data as FEAT.306's soft sides (cover.bin edge bits, SideFalloff): one mechanism, the forest-forest
  case added (closed = thicket band, open = gap with track).

Related: FIX.496 (a side drawn open where the room has no exit, class over all rooms), FEAT.193 (Mirkwood webs that
engulf an exit), FEAT.306 (forest falloff toward open land), FEAT.141/155 (one transition per edge).

## Acceptance

- In a Mirkwood room at play height, each of the four sides reads as open or closed matching the room's exits, and the
  room's ground is distinguishable from its neighbours' (the user's look, several rooms, including a dense one).
- No closed side is drawn walkable-looking; no open exit is blocked by trunks or the band.
- Rule tests on synthetic input: a closed wood-wood side gets the band, an open one the gap.

## Validation

One preview bake with captures of 4-6 Mirkwood rooms (dense, with a path, with webs), before and after; then the rule
tests and `tools/quick_gate.sh`.

## Decisions and evidence

- 2026-11-19: filed from the user's play report; proposal above not yet seen by the user.

## Handoff / resume

Updated: 2026-11-19
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.306 step A lands, a worker builds the forest-forest case on its per-side data; pictures first.
Blockers / unverified: the user's OK on the proposal
