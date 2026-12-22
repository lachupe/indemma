---
id: "FIX.437"
kind: "fix"
status: "done"
priority: "P2"
area: "rooms/sides"
renamed_from: []
owner: "unassigned"
closed: "2026-11-11"
---

# FIX.437 — 11214's west side is missing: the exit is fully open

## Goal and scope

The user, item 11: "11214: its west side is missing; the exit is fully open (no side at all)."

## Acceptance

- 11214's west side is drawn: a closed side where there is no way, or a doorway where there is one.
- As a rule where one exists, not a per-room patch.

## Validation

The side's listing row (tools/side_drawer_census) before and after; an off-screen picture before and after; the smoke of the rule touched.

## Decisions and evidence

From the user's in-game look, 2026-11-09 late (storage-notes/coordinator/USER-LOOK-2026-11-09.md); found without a ticket by the Fable review of 2026-11-11 (storage-notes/reviews/fable-bugs-mapedits-bake-2026-11-11.md, finding 4).
- 2026-11-11: scheduled as phase 1 of docs/current/plan-landscape-2026-11.md (bug fixes now, P2.2 block 2).
- 2026-11-10 (P2.2 block 2 worker, WIP, stopped for a priority change): 11214 has no west exit, so its west side is a closed side.
  Edge `11214:west|11417:east`: edges.json.gz kind `closed` (kind_by "no exit"), closures hedge/hedge, coarse `town_wall:213.-187.0`.
  side_pieces.bin (main b800bb33b) lists it in the header's `interface` (the strip beside a city, here Tharbad's north gate approach)
  with 0 pieces, so SidePieces.drawer_of() answers `city` and old_builder() OLD_CITY; but the city (Tharbad) draws only its own walls,
  gates and entrances, not 11214's side on the land. Nothing draws it: the census does not list it as client-drawn because `city` is
  in OWNED. Cause (bake): bake/side_city.py's interface list hands a land room's closed side to the city, which has nothing for it.
  Class: 799 interface edges, 584 of them kind `closed` (2 with a coarse town_wall mark); each is a candidate for the same gap
  (not yet checked which a city icon/miniature actually covers).

- 2026-11-11 recheck (P2.2, after the user's correction: Tharbad is 2 rooms, 11214 W does not touch the city): the outline is NOT
  stale. Tharbad's footprint (bake/side_city.py footprint()) is the current miniature: world.json doors.list `space:tharbad`, icon
  town, entered from 11214 south, cells (247,-173) and (248,-173). 11214 is the cell north of them (247,-172). Its west side runs
  from (246.5,-172.5) to (246.5,-171.5) in cells: its south end touches the corner of cell (247,-173). near_keys() takes every land
  side within MARGIN = 17 units (more than a cell, 16) of any footprint square, by the nearest point; a side meeting the city only
  at a corner, at right angles to it, is distance 0 and listed. So the cause is the interface rule, not the outline: it lists sides
  around the city in every direction, a cell deep, including sides that run away from it. The user's intent (2026-11-05, "this bush
  south of Bree is not required, the city has walls") is the sides ALONG the city's walls. Fix (FEAT.210 step 3, OLD_* deletion):
  an interface side is one that runs along the footprint's outline (parallel to a footprint square's side and within the margin
  of it), never one that only meets it at a corner or runs away from it; every other closed side near a city leaves the list and
  gets the bake's own course. Recount the 584 closed interface edges under that rule.

- 2026-11-11 (P2.2 block 2, evidence on main 5534a4434 + 1be8ba376 "FIX.437 along rule"): fixed on main. side_city.near_keys() now takes only sides ALONG a
  city's walls (along_dist()). Drawer row for `11214:west|11417:east` (side_pieces.bin header + records): before: in `interface`, 0 pieces,
  drawer `city`; after: not in `interface`/`city`, body town_wall:stone, 9 pieces laid by the bake (drawer `bake`). Capture from the player's
  side: storage/verify-shots-1111/fix437/11214-play.png and 11214-wide.png (west of 11214: the bake's low scrub/hedge pieces, no open gap
  beside the city wall; the sparse look is the bake's own course, not a city gap). Counts: interface edges 209 (header), of them closed 154 (+21
  one-sided keys), kind opening 29, drawn 4, void 1; the ticket's old 584 closed fell to 154. Spot checks (along_dist in units, margin 17): 103030:west 8.0
  beside city cell (160,-85); 104826:west 0.0 beside (499,-75); 14959:north 16.0 beside (363,-160), 3037:east 16.0 beside (190,-80): each runs along a footprint wall.

## Handoff / resume

Updated: 2026-11-11
Commit: see git log on fix/67-block2 (this record; code landed earlier as 1be8ba376 on main)
Implemented: nothing new; the along rule on main fixes it
Validation: side_pieces.bin header/records read; capture 11214 on main's bake; 154 closed interface edges recounted, 4 spot-checked
Next action: none
Blockers / unverified: none; the user may judge the look of the bake's hedge course on 11214's west in play
