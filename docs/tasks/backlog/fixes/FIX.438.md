---
id: "FIX.438"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.438 — From 11932 north towards 12079: no side, just transparent

## Goal and scope

The user, item 13: "Looking from 11932 north towards 12079: no side, no wall, just transparent."

## Acceptance

- The side between 11932 and 12079 is drawn from both rooms; nothing is seen through it that is not an opening.
- As a rule where one exists, not a per-room patch.

## Validation

The side's listing row (tools/side_drawer_census) before and after; an off-screen picture before and after; the smoke of the rule touched.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md); found without a ticket by the Fable review of 2026-11-11 (storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md, finding 4).
- 2026-11-11: scheduled as phase 1 of docs/current/plan-landscape-2026-11.md (bug fixes now, P2.2 block 2).
- 2026-11-10 (P2.2 block 2 worker, WIP, stopped for a priority change): 11932 (land, 251,-168) has no north exit; edge
  `11932:north|12079:south`: kind `closed` (no exit), closure_a hedge (land), closure_b stone (12079 "In the Small Cottage", INDOORS,
  bands path), coarse "" (coarse_why landmark). side_pieces.bin (main b800bb33b) lays 24 pieces on it, not city/interface/held, so
  SidePieces.drawer_of() answers `bake` and the old builders stand down. Yet the user sees nothing. Lead (unverified): 12079's map
  coordinate is 253,-162, not beside 11932 (251,-168), so the cottage is placed by the layout/landmark ("coarse_why landmark") away from
  the edge line; the 24 pieces probably stand on the edge's line where the cottage's south wall is not, or are a low hedge course
  where a house wall is wanted (closure_b stone). Next: read the 24 records' positions/roles against 11932's and 12079's rects.
- 2026-11-11 (FIX.438 worker, main 3e497cdca): the lead is wrong. 12079 (251,-167) stands directly north of 11932 (251,-168) in the layout (the
  250,-162 map cell is only MMapper's own; the layout cell is beside). The edge's 16 records (the 11-10 note said 24; 16 are on header edge 6488) (header edge 6488) are cottage kit walls (dungeonkit
  template-wall, role kit_wall), 2.1-2.3 high on the ground at 2.78, in a row along y=-167.5 from x=250.56 to 251.44: on the edge line, from
  wall to wall of the cell. Off-screen picture from 11932 looking north (storage/verify-shots-1111/fix438/11932-eyes0.png): a closed stone
  cottage wall with plinth and buttress posts, roof above; no see-through. So on main's bake the side is drawn. Remaining doubt: a dark band
  (roof underside) between the wall top (~2.2) and the eaves; it reads as shadow, not sky. Cause named: the user's 11-09 look predates the
  kit_wall pieces now on this edge (the edge had a stale drawer then); nothing to fix in game or tools code. Proposed for New Worker: none
  unless the user's re-look still sees through; then ask whether it is the band above the wall (raise kit wall to the eaves).
- 2026-11-11 count (town_wall bodies vs pieces, main shipped data): 23 sides have coarse `town_wall:*`; 21 are city sides (no pieces by design,
  the city draws its own walls); 2 lay pieces: 11214:west|11417:east (stone) lays 9 `wall` meshes 3.27 high, stone grey, and 86:south|515:north
  (palisade) lays 23 `post` meshes 2.5 high, brown. 0 of 23 lay scrub, hedge or bush. So the reported "thin low scrub on 11214 W" is not in
  the shipped bin; it may be a stale bake or the drawer's older output. No new FIX.

## Handoff / resume

Updated: 2026-11-11
Commit: fix/438-see-through
Implemented: findings only
Validation: decode of the edge pieces, capture eyes0
Next action: P2.2 block 2: name the drawer and listing row of the side first; bake causes go to P2.2 with that evidence
Blockers / unverified: none

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; rooms to shoot: 11932, 12079.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: ticket finding: shipped bin has no gap, stale bake; side stage rewritten (FIX.793/833)
