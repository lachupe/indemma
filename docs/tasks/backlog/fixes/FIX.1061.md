---
id: "FIX.1061"
kind: "fix"
status: "done"
priority: "P1"
area: "bake/edges"
renamed_from: []
owner: "unassigned"
landed: "40b442b0fe87 2026-12-11"
stage: "shots"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1061 — A hand-placed cave mouth's door leaf and cover stand at the side's middle, not in the mouth (5706 west mossydoor flying)
## Goal and scope

The user (MAPEDIT.1424, 2026-12-10, at Among the Ruins 5705): "mossdoor is flying, it has to be below, closing the entrance to the cave".
The way west of Forest under the Ridge (5706), a hidden mossy door into the-last-bridge-fortress, has its cave mouth at the hand's place
(layout_hand.json exit:west [-5.25, 5.25]; the Portal's `hand_front.along` 5.25, FIX.555), but the side row's window of that face stayed at
the side's middle ([-8.0, 0.0]): WayObject stands the leaf and the secret face's growth cover at window.at and reads the land there, the
ridge's top over the cave. Owned: bake/edges/way_sides.py face_of() (hand_along()).

## Acceptance

- A side row's face that is its Portal's face with a `hand_front.along` has its window at that along (clamped as
  LocalSpaceRoot.side_door_stand() clamps the mouth, 5.25), so leaf, cover and mouth stand in one place.

## Validation

tests/test_edges_sides.py (WhereTheWindowStands); after the next bake, 5706 west's leaf seen in the mouth from 5705.

## Decisions and evidence

storage/temple-doors-findings.md in the branch's worktree (fix/temple-doors-1210). Needs a bake (the edges stage) to show.

## Handoff / resume

Updated: 2026-12-10 (Europe/Berlin)
Commit: fix/temple-doors-1210
Implemented: window at the hand front's along.
Validation: test_edges_sides.py passes; quick_gate on the branch.
Next action: land, bake, look at 5706 west from 5705.
Blockers / unverified: the land at the side line in the mouth is assumed at the pocket's threshold (FIX.555's pocket at the hand along).

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (40b442b0fe 2026-12-10 Temple doors: a shut lid covers the whole drawn opening; a hand-placed); not re-verified by picture.
