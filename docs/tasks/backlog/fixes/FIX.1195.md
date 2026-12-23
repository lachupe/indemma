---
id: "FIX.1195"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
landed: "74d760c5b58f 2026-12-23"
stage: "live"
stage_note: "Missing to close: an independent review; camera unclear: the text of FIX.1195 names FIX.793; say whose request it is with task_index.py set FIX.1195 --request=ID, or --drop-request=ID --note=WHY where it is only quoted; a named check (a test_*.py, *_smoke or indemma-libs:TestName that proves it) \u00b7 name the builder with ticket_review.py attribute FIX.1195 --session=ID"
---

# FIX.1195 — A doorway's arch is centred on the one wall of its stretch, not on the side line
## Goal and scope

Request: the user, 2026-12-16: "The double walls and bree houses upper parts seem to be the biggest issue." FIX.793's one-wall slice (branch fix/793-one-wall-1216, cause C2) lays one structural module per slot from the owner face, and the other room's side becomes a lining on the line. The doorway's arch (side_kits.way_piece(), depth 1.4) stays centred on the side line, so it stands about 0.64 proud of the lining face instead of 0.2. For a house the lining side is the street side, so every house door's frame would stick out from a flat front (independent review, 2026-12-16).
Outcome: a doorway's arch, its leaf and the gap stand centred on the one wall's real thickness (owner module plus lining), equally proud on both faces; the leaf (RoomDoors / WayObject) hangs in the arch's middle.
Depends on: FIX.793 one-wall slice (C2), ADR 0402.
Constraints: ADR 0234 (one course a stretch); WayObject is the one drawer of a way's leaf (FIX.794); footing and seat() read the arch's anchor.

Fact and owner: side.stretch_owner (bake/side_pieces/side_stretches.py:plan) for the wall; the way's leaf position: to look up (tools/facts.py who) when work starts.

## Acceptance

- A rule test: for every laid doorway the arch's middle across the line equals the middle of the wall's laid depth (owner module + lining) within 0.05, and the leaf's hinge stands inside the arch.
- A Bree house's street door and a cave|cave doorway show the frame standing out equally on both faces.

## Validation

Unit test in tests/test_side_kits.py on synthetic edges; pictures of the two doorways after the package bake.

## Decisions and evidence

Filed 2026-12-16 by the Stabilization session from the independent review of fix/793-one-wall-1216 @ c2ebe83cc7 (finding 2). Also open from that review: whether the exterior face should own a building-against-land wall (chosen_face gives it to the inside). Duplicate check: task_index.py find "doorway arch proud", "door frame centred wall": no hit.

## Handoff / resume

Updated: 2026-12-16 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after the one-wall slice lands, move the arch and the leaf's hinge across by half the depth difference
Blockers / unverified: the one-wall slice must land first

## Reconciled 2026-12-18 (Stabilize)

Not started: the user's stop on new tickets 2026-12-18 ("finish the tickets you work on and do not start any new"). Status open, no stage, owner unassigned. Its blocker, FIX.793's one-wall slice, has landed (70a2129752).

## Refresh 2026-12-22

Ready. The one-wall slice it waits for is on main (70a2129752, 2026-12-17); both "must land first" lines are over.

## Check 2026-12-22 (House kit)

Checked at f2ebdd82b3: still real, the gate piece is centred on the line and the wall is not, 0.35 m proud. Taken with FIX.1221 on fix/kit-wall-depth-1222.
