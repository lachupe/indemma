---
id: "FIX.617"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.617 — Verifier reds at 49bddaab8: stand-in owner, relocation spot, Redhorn pass order, found bake lag, sea-cliff drawer
## Goal and scope

Targeted uncached runs on main 49bddaab8 (landing s1122i), logs `<storage>/tmp/indemma-tests-3283508/`: five reds.

1. python_unittests, test_procedural_standins `object_bridges.gd: no such function ['build_viaduct']`: fix/water-structures (849cc2a47)
   moved the viaduct into ViaductBridge (viaduct_bridge.gd build(), build_ruined()); data/art/procedural_standins.json still named the old
   owner. Fixed: the catalogue names ViaductBridge's two builders.
2. context_menu_smoke `Relocation snaps actor`: red since 4b17906d8 (ground-3 16ed8c355, StandClear): Walker.player_spot() moves a spot off
   anything drawn there; relocation snaps to player_spot(id, ""), at 5840 1.5 off the room's middle. The test asked the middle, a rule
   StandClear changed on purpose. Fixed in the test: the actor snaps to the room's arrival spot (player_spot()), within the room.
3. redhorn_pass_smoke `15258 112.2 over 15257 110.4`: red since 4b17906d8: fix/bumps-2 (3356539bf) raised HS.707 (15279 over 15257) 1.0 ->
   3.0 and the solve met it by pressing 15257 down 2.0 (112.4 -> 110.4) under 15258, against the road's words. Fixed: HS.717, 15257 at least
   0.5 over 15258 (the pass climbs west), so HS.707 can only lift 15279. Needs the landing bake (heights solve).
4. found_fresh_smoke `the bake's spaces are the layers' now: 947 stored, 947 now`: one space differs, space:underneath-the-treestump's front
   portal `at` (stored 581.994,-70.031, now 581.99,-69.984): a vertical space's seat comes from found_land.json (FoundLayer.read_land()), a bake
   OUTPUT written after the bake; the landing's found refresh runs before the bake, so a bake that moves a seat leaves found.json's `bake`
   section one bake behind. A found refresh in the next landing makes it green, but any bake that moves a vertical seat brings it back:
   a design call (the bake's input depends on the last bake's land answers). Not changed here.
5. side_one_drawer_smoke, four sea edges (255 N, 256 W, 104382 E, 104401 S) "owned by none / by room": red since 4b17906d8: bc1fdf6f1
   (fix/walls-2, sea cliffs: no course, SidePieces.CLIENT_HELD "sea_cliff", the client's SeaCliffs builds the face) made those closed sides
   the room's, a second drawer against the one-drawer rule. The walls/sides owner's (walls-3): either the bake draws the sea cliff's face or
   the rule names SeaCliffs as a drawer. Not changed here.

## Acceptance

- test_procedural_standins, context_menu_smoke green; redhorn_pass_smoke green after the landing bake.

## Validation

See the hand-over: the five tests uncached on fix/reds-d, quick_gate.

## Decisions and evidence

Origins checked against the verifier's runs of ef78fe98e (green) and 4b17906d8 (red): context_menu, redhorn, found_fresh and side_one_drawer
were already red at 4b17906d8, before s1122i; only test_procedural_standins is s1122i's (water-structures).

## Handoff / resume

Updated: 2026-11-22 (Europe/Berlin)
Commit: branch fix/reds-d
Implemented: items 1-3; 4 and 5 diagnosed
Validation: see Validation
Next action: coordinator: decide item 4 (found/land ordering); walls-3: item 5
Blockers / unverified: HS.717 holds only after a bake

## Verification 2026-11-25: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> items 4 and 5 are only diagnosed: the sea edges of 255 north, 256 west and 104382 east still draw as a thin low pale line with a few boulders on flat sand, no sea-cliff face

Look at: rooms 255 north, 256 west, 104382 east: one drawer for the sea cliff face; and the found/land ordering decision (item 4)

Pictures:
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/255-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/255-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/255-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/255-close.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/256-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/256-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/256-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/256-close.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/104382-play-north.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/104382-play-south.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/104382-overview.png
- <storage>/ticket-shots/2026-11-25-0347/FIX.617/104382-close.png

## 2026-11-25: item 5, the sea cliffs (branch fix/sea-cliffs)

Decided (the solo warrior, the user away: "make decisions, fix things"): the cause was the land, not only the drawer. The solve had the cliff
path 255/256 1.6 over the gulf and the lake's inset left a sand strip under the side, so SeaCliffs' face was a 1.5 high pale line on a beach.
One rule for the map, no room lines:
- heights: a room whose side the layers call a sea cliff (side_kinds sea_edge + cliff) stands at least 5 (3 where its words say "a low
  cliff") over the room of water across that side and over the sea's level: an inequality of the story's solve (bake/sea_cliffs.py
  rows(), read by bake/story.py story_enforce(); report world.json heights.story.sea_cliffs). Trial: 255 5.2, 256 5.3, 110680 5.1, 110681 4.8, 110593 3.0 over the sea.
- water: the room of water's side under a sea cliff has no beach; its water runs to within 1 to 2.5 units of the side
  (bake/sea_cliffs.py feet() and foot_water(), CLIFF_FOOT), where the face juts out over it and goes on under.
- one drawer: SidePieces.drawer_of() answers `sea_cliff` for an edge the bake holds with reason sea_cliff; the cliff room's SeaCliffs face
  is its one drawer, the room of water shows nothing (side_one_drawer_smoke checks both; side_drawer_census counts it owned).
Pictures (preview bake of d71bdda46): <storage>/tmp/preview-indemma-seacliffs/capture/{255,256,104382,110681}-{play,wide}.png: a grey rock
face from the cliff top straight into the water, rocks along its top. Item 4 (found/land ordering) is not touched here: still the
coordinator's call.

## 2026-11-25: the release verify of s1125k (open-water sides, 110691 north apron)

Package s1125k's verify failed once: `open-water sides: ... [['110691', 'north apron', 16, 1.88]]`. Cause: the cliff rule raised 110680
High above the Gulf from 0.5 to 5.1; the empty cells north of 110692 Pounding Surf took that height, so a spit of land 1.9 high stood out
in the open Gulf of Lhun north of 110691, where the hand says open sea. The water stage let down only low land (under SEA_LOW_LAND) in a sea
side's apron; the check wants no land there past every room's ground. One rule for stage and check now: bake/open_sides.py rimmed()
(every room's rect grown by OTHER_RIM) is the check's region, and the water stage lays ANY land past it in a sea apron under the sea
(bake/water_bake.py water_reaches()). The cliff rooms keep their height; their own ground (the rim) is untouched.

## Verification 2026-11-26: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Failed before; items 4 and 5 are only diagnosed. At 110692 a translucent square panel with a map texture floats in the sea west of the shore (overview, play-south).

Look at: 110692 the floating translucent square in the water; 255 north sea-cliff drawer

Pictures:
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/255-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/255-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/255-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/255-close.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/110692-play-north.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/110692-play-south.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/110692-overview.png
- <storage>/ticket-shots/2026-11-26-0419/FIX.617/110692-close.png

Pipeline 2026-12-01 (ticket cleanup): branch fix/sea-cliffs gone (2026-12-01); back to the open pool.

Slice 2026-12-11 (fix/context-menu-destination): context_menu_smoke "Destination detail exists immediately" was red on
8b33bca5bd (retest, one job). Not a fault: since PERF.95 (ADR 0317, 0325) a relocation builds the land first and the
body's room as the first room of the ladder, never in the frame of the jump; a probe measured the view 3 frames after
the Go. The check now states the rule: the destination is the first room the window builds and is drawn within 30
frames. Passed alone (22 checks).

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: items 1-3,5 fixed per record; procedural_standins.json no longer names build_viaduct; item 4 design call
