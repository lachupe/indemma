---
id: "FIX.369"
kind: "fix"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# FIX.369 — River ends walled at the edge of the mapped rooms: a closed bank raised across every river running out of the map

Area: bake: bake/water_verdict.py closed_sides(), bake/water_bake.py closed_side_banks(), bake/closed_sides.py rule 0
Depends on: built with FEAT.197
Owner: unassigned

## Goal and scope

water_verdict.closed_sides() closes every side of a room of water that has no exit that way and no water, bridge or dock
across it; water_bake.closed_side_banks() then raises the land CLOSED_BANK (2.4 units) over the water along it, and the
side is C, so a face is drawn. A river that runs out of the mapped rooms has no exit downstream (MUME has no room there),
so its end gets a bank wall straight across: the "block" where the rivers end (the user, 2026-11-04; MAPEDIT.212 item 4,
the cliff at 104303's water end). Census: 369 water room sides close onto an empty cell with water behind them (rough:
also underground streams and some lake and marsh edges): River Lhun 12, Brandywine 10, Nan Duin 9, the Water 7,
Withywindle 7, Tributary of the Bruinen 7.

The rule: a side of a room of water open to the outside (no room of any kind across it on its level, under the open
sky) where the water runs on (a room of water behind it on the same line, or a hand course of rivers_hand.json leaving
through it) is an open river end, not a closed side: no bank, no face; its water runs on to the side's edge. Underground
and indoor water keeps the closed rule.

## Acceptance

- No bank or face across an open river end; the water reaches the side and stops under the land only where FEAT.197's
  course or the outside water takes it on.
- water_verdict R6 asks the new rule (one decider: closed_sides()); the ratchet counts do not rise without the user's
  yes in game terms.
- Lake shores, underground streams and the sea keep what they have.

## Validation

bake/water_verdict.py census on the release bake before/after; off-screen captures at 104303 and at two Brandywine
ends; the water and bake python tests; quick_gate.

## Decisions and evidence

Study 2026-11-04 (ThinkPad): storage/edge-continuity/STUDY.md beside the checkout on arch, with the off-screen captures cap/all, cap/nodistant (River Lhun 104303), zoom/ (four zoom levels with --baseline), river_gaps.json and river_ends.json. Linked: MAPEDIT.212 (the Lhun's edge).

## Handoff / resume

Updated: 2026-11-04 CET
Commit: none (record only)
Implemented: none
Validation: none
Next action: build it after FIX.368 (Sonnet, about 3-5 h plus a release bake on arch)
Blockers / unverified: how the water looks at an open end until FEAT.197 gives it a course on (a short taper into the valley is the fallback)

## Decision 2026-11-04 (the user)

"Yes, with courses": a river end opens only where a hand-drawn course (rivers_hand.json) carries its water on; FIX.369
and FEAT.197 are built together. Why: the first FIX.369 trial (fix/369-river-ends 5cd2df1b6, bakes in
storage/fix369 on arch) opened ends with nothing beyond, so the water ended over a drop at some ends: R1 133 -> 142,
R1 ledge 85 -> 96, R2 ledge 21 -> 22, R8 124 -> 125 (R6 bank 433 -> 423), and a new 2.9 hollow south of the pool under
the Waterfall (8195/8196). Order: a pilot on the River Lhun (one course, its fit point, its end opened), then the other
big rivers. Pools and waterfall places keep their banks.

Capture rooms: 104303

## Verification 2026-12-01: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> UNSURE: at 104303 no tall bank wall is visible across the water's north end, but the water sheet stops in a hard edge against the dark land water paint to the north-east instead of running on, and the note says the fix is record only, not built.

Look at: 104303 water end to the north-east: does the river run on as water past the room's side, or end in a cut against the land paint; check other river ends (River Lhun, Brandywine) for a bank wall.

Pictures:

## Closed (2026-12-17)

Done on main as the user decided it on 2026-11-04 ("Yes, with courses"). The rule is built at its one decider:
bake/water/water_verdict.py closed_sides() asks bake/water/water_ends.py open_river_end() for every side, so a side a hand
course (rivers_hand.json) leaves through, under the open sky with no room across, is no closed side (no bank, no face), and a
closed side beside such an end is joined to it (no taper, `open`); R6 is measured on the same answer. Underground, enclosed
and natural water and the sea keep the closed rule. Rule tests: tests/test_water_verdict.py
test_an_open_river_end_is_no_closed_side and test_the_bank_beside_an_open_river_end_is_measured_without_the_corner_it_joins.
The pilot (FEAT.197, the Brandywine at 2590) was accepted by the user ("Looks good").
What is left is not this rule: the courses for the other rivers are FEAT.197's steps 1-4 (without a course an end stays
closed, by the user's decision). The 2026-12-01 verifier's hard water edge at 104303 is the River Lhun's sea reach, which
the pilot found needs no course (the ME-GIS Lune starts within one cell); it is not this rule's, and is FIX.1220's
(MAPEDIT.212 item 4, which is closed and sent the item here).
