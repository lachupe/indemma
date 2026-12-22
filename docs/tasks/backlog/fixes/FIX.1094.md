---
id: "FIX.1094"
kind: "fix"
status: "done"
priority: "P0"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-18"
---

# FIX.1094 — borders_smoke checks 0 room views: a built view no longer holds room_build, so border_place reads {}
## Goal and scope

borders_smoke printed "Many room views were checked: 0". A finished room view drops `room_build` (MapRoomView, end of the build), and
`RoomBands.side_facts()` read the edge facts only through it, so `RoomBorders.border_place()` returned "" for every built view and
`visit()` skipped all of them. Owned paths: `src/runtime/rooms/room_bands.gd`, `src/runtime/rooms/room_borders.gd`,
`tests/borders_smoke.gd`. The readers take an optional catalogue, as `RoomBorders.cliff_side()` already does; the smoke passes its own.

Fact and owner: the side's border facts (place, accent), read from BakedEdges; owner RoomBands.side_facts

## Acceptance

- borders_smoke judges many real views (not 0) and passes.
- No check loosened.

## Validation

`tools/quick_gate.sh borders_smoke` on the edit machine; the other readers of BakedEdges are in the gate list below.

## Decisions and evidence

Probe at 8209, 114495, 114296, 12407: every non-miniature, surfaced view skipped with `room_build == null`; edges.json rows were fine.

## Handoff / resume

Updated: 2026-12-11
Commit: see branch fix/borders-smoke-views
Implemented: optional catalogue in side_facts and border_place; the smoke passes app.catalogue.
Validation: see the hand-over line.
Next action: land
Blockers / unverified: none

## Check 2026-12-17

Verdict: done. Landed as 6458e4bfa8 (merge 259509fff0): side_facts/border_place take the catalogue. tests/borders_smoke.gd passes on
main with 865 room views checked and 0 bad.

## Reconciled 2026-12-18 (Stabilize)

Verification (review owed), not closed. Test only: landed as 6458e4bfa8 (merge 259509fff0). The 2026-12-17 check
(<storage>/ticket-analysis-1216/oldbugs-25-results.md) ran borders_smoke on main: green, 865 room views, 0 bad. No independent review
on file, so it is not closed: a fresh reviewer reads the check and closes it. Nothing to picture.

## Closed 2026-12-18 (Stabilize)

Independent review: <storage>/ticket-analysis-1216/review-tools3-1218.md, verdict CLOSE (tools/tests only, landed on main, nothing visible to judge).
