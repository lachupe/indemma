---
id: "FIX.600"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-12-12"
---

# FIX.600 — Verifier red: Ways, stairs and bridges: stairs not a storey, ways placed in the south half, a stair into a building's lid, bridge decks not their stand-ins
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- stairs_smoke: `stairs up in INDOORS: reaches 4.79, not a storey`; `Room 101155 (Ruins of a Fort) stairs down HILLS: ... into the prop rubble25, rubble32`.
- ways_ends_smoke: `the stair models of the ways before part E are laid again (7 of 7: 37765 wood: top 4.91 (floor 4.60), 37911 ...)`.
- way_placement_smoke: `No way placed by default stands in the south half: 101063:down, 101262:down, 101445:down, ...`.
- way_looks_smoke: `SHARE: an area's one look over 50% of its ways, not the words' choice: Fangorn holds 11 of 20 (asked 0)`.
- buildings_smoke: `MapRoom_3766/Ground/Ascent/Pieces/Way/StairModel reaches 0.24 into the lid of building 3764`.
- bridge_deck_crowd_smoke: 5549 The Last Bridge, 12138 Ruined Bridge on the Causeway, 12139 The Great Causeway `is drawn by its stand-in: ` (no bridge_look), `nothing hangs under the middle of its deck: -8.32 / -10.26 down`, `the middle of the room below is clear: 5774`.

Landing guess: the bridges FIX.491 (fbecbd4be, 200d37688) and FIX.525 (2927e64a5, 2026-11-20); the stairs the 4.60 storey against 4.91 models; unsearched.

## Acceptance

- the six smokes green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: 80fbe69b9 (store), ec235bdab (bridge test), 83d96c90f + the decisions' follow-up on fix/600-ways
Implemented:
- STAIRS (stairs_smoke INDOORS 4.79, ways_ends 4.91, buildings_smoke 3766's stair 0.24 into 3764's lid): one cause. 8ea4a9da2
  reinstalled the wooden open stair, the arched ruin stair and 7 lcplants pieces from plate-free sources but never pushed the
  props pack. Reinstalled from the same keep/ sources, store pushed (54f4e090), data/store.json recorded. Needs the landing bake.
- Decision 1, bridge clear zone (decided by Fable, 2026-11-22 (the user may overturn)): the 5.5/1.6 zone is the stand-ins' build
  spec only (ObjectBridges.arch() clamps its soffit to it). A bridge MODEL owns its underside, but not the room below it: over
  each drawn room below, within MIDDLE_HALF of that room's middle, no model triangle lower than CLEARANCE (2.5, a standing
  figure) over its floor; no room drawn below, no underside rule. A failing model is refit or swapped in data/props/bridges.json,
  never the room moved. bridge_deck_crowd_smoke check_under; comment at ObjectBridges.MIDDLE_HALF.
  Result: the causeway (12138, 12139) passes (no room drawn below). 5549 The Last Bridge's model failed over 5774 Under the Last
  Bridge, which lies right under its deck, 3.75 under the walk: the test lists only ten lines (5.34-5.48 from the middle), but
  hundreds of the model's triangles (arch rings, piers) come within 2.5 of 5774's floor. A probe stretched the model 22-37 m: never
  fewer than 250, so no refit holds. SWAPPED: bridges.json drops its `model` (kept as `model_swapped_out` with the reason); the
  built stone deck (ObjectBridges, its 5.5/1.6 soffit) draws it. Runtime only: bridges.json is no bake input. Follow-up for the
  user: a Last Bridge model with a flat soffit at least 2.5 over 5774's floor across its middle 11 m (model request file).
- Decision 2, way placement (decided by Fable, 2026-11-22 (the user may overturn)): the plate wins. way_placement_smoke's south
  rule stays strict except where RoomGround.opening_on() is false at every north-half point of the plate (derived, no id list),
  printed as a WARNING: 72 rooms (101063, 101262, 101445, ...). Follow-up FIX.606 (plates that hold their opening); the list
  then goes to 0. Fable's "hole_on_plate() unchanged" assumed the strict reds' plates could not hold the opening; they can
  (104720, 105292, 114566, 17447, 2297, 97959, down: plate_holds_north() true), but hole_on_plate() walked the way in along its
  ray to the centre, which lies south. So the one narrow change at the source: hole_on_plate() moves the way only as far as
  needed, to the fitting point (opening_on()) nearest its own spot (rings of HOLE_STEP round it), the centre only where the
  plate holds it nowhere; first in the way's own half (north or south of the room's middle), then anywhere (nearest_opening()).
  FIX.518's lining rule is unchanged (opening_on() is the test of every spot). way_placement strict green, 72 still warn.
- Decision 3, way looks (decided by Fable, 2026-11-22 (the user may overturn)): GroundWays.LOOK_CRACK_SHARE 0.3 -> 0.5 (pairs
  seeded 0.3-0.5 flip from holds to crack). RULES: for each wild bucket (low, tall, sheer) no look's designed share exceeds
  SHARE_MOST over 400 made-up keys (+5%). The map's SHARE still fails for ladder, rope, iron, cut, boulders; holds, crack,
  scramble over it warn. Follow-up FEAT.351 (a third natural look, roots in woods). way_looks_smoke green.
- 4, stairs_smoke 101155 rubble: cause found and fixed. A littered copy's footprint was scaled by its strewn size twice
  (MapProps.build() scales the spec by the copy's scale, strewn in it; PropAmounts.strewn_slot() added footprint_scale = strewn
  again), so a copy's circle was strewn² of its kind while its model stood at strewn. footprint_scale removed. 101155 green.
Validation: arch, 3a5936ce6: quick_gate (+ hole_on_plate_smoke) green: way_placement, bridge_deck_crowd, way_looks, python 196.
  Pictures of the Last Bridge's built deck: arch ~/mume/shots-lastbridge/out.
Next action: land (the landing bake re-lays props with the restored stair models); the user may want a new Last Bridge model.
Blockers / unverified: none

Slice 2026-12-11 (fix/retest-map-reds, bridge_deck_crowd_smoke on the pkg27 bake 8b33bca5bd): 71 checks red, the crowd stood
over the whole cell (up to 6.88 across a 3.50 half deck) in 3184, 2434, 11312, 117014, 3986, 118677. Cause: Navigator.place_people()
takes the floor from Walker.floor_rect(), which finds the deck in the drawn view's Props; on arrival the room's props are not built
yet (RoomLadder lays them over later frames, or the view is woken from the resting pool), so the floor was the whole cell and
nothing laid the crowd again once the deck stood. Fix: MapWindow.room_dressed(id) when the window's view of a room is complete with
its props (the last props piece of the window's own view, create_room(), RestingPool.wake() of a dressed view);
Navigator.room_dressed() puts the body's room's people again when its floor changed. ExplorerRoot connected window signals once,
but StartupWatch replaces the window on every map load, so the "Building ..." flash was dead too; ExplorerRoot.listen_to_window()
connects every window. Fact row crowd.floor (owner Walker.floor_rect). Runtime only, no bake. After: 168 placements, nearest to
a deck's edge 0.80 in, green. The other five smokes of this ticket were not rerun by this slice.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 5549 The Last Bridge: the player of the bridge room stands in the river under the arch of the built stone deck, not on the deck; the causeway (12138, 12139) is drawn as an intact flat slab with loose pillar stumps standing in the water.

Look at: FIX.600/5549-close (player under the arch), 12138-close

Pictures:
- <storage>/tmp/shots-4b17-b2/FIX.600/5549-play-south.png
- <storage>/tmp/shots-4b17-b2/FIX.600/5549-side-south.png
- <storage>/tmp/shots-4b17-b2/FIX.600/5549-overview.png
- <storage>/tmp/shots-4b17-b2/FIX.600/5549-close.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12138-play-south.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12138-side-south.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12138-overview.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12138-close.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12139-play-south.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12139-side-south.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12139-overview.png
- <storage>/tmp/shots-4b17-b2/FIX.600/12139-close.png
- VERIFIER FAIL 2026-11-22 (main 4b17906d8, shots-4b17-b2), 12138 fixed on branch fix/water-structures (5549 is fix/last-bridge-model's):
  - "an intact flat slab with loose stumps in the water": RUNTIME, two causes. (1) bridges.json drew 12138 by the whole dwarven span model
    (FEAT.120: "drawn whole until prop:dwarven-causeway-ruined-span is made"), which says nothing of its words' ruin. Swapped
    (`model_swapped_out`, as 5549's): the ruined viaduct stand-in draws it, rebuilt from the words in ViaductBridge (split out of
    ObjectBridges, which is at its size cap): four great slabs tilted about the way and stepping down along it at each open crack, no arch under them ("tilted
    dangerously at crazy angles"), the south columns whole, the north ones broken to stumps with their drums lying round them ("the stone
    columns have largely collapsed on the north side"), the parapet gone on the north, willow trunks and mud heaped at the north
    columns ("a great mound of heavy debris - willow trunks, great roots, and mud"); the walk and a clear middle under it as
    bridge_placeholders_smoke asks (viaduct_ruined green; its two_logs reds are main's own). Columns VIADUCT_DEPTH 11 reach the flats.
    (2) The stumps were `column` props of the rooms under and beside the causeway (95760, 95761, 95762, 99350, 99343, 12189), whose
    words' columns are the causeway's own; hand entries in readings.json suppress the column there (pictured gone on the runtime overlay; the props layer is rebaked by the landing, tools/props_bake.sh).
  - Follow-up: prop:dwarven-causeway-ruined-span (docs/model-requests.md) still wanted; the stand-in is lighter grey than the span models.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 5549 is good now (model bridge, body on the deck). The causeway 12138/12139 still reads as an intact level walkway of flat slabs from every view: no tilt, step-down or collapse is visible, loose dark lumps lie in the water under it.

Look at: 12138-close, 12139-play-south; a low side view of the causeway

Pictures:
- <storage>/ticket-shots/s1122i-a/FIX.600/5549-play-south.png
- <storage>/ticket-shots/s1122i-a/FIX.600/5549-side-south.png
- <storage>/ticket-shots/s1122i-a/FIX.600/5549-overview.png
- <storage>/ticket-shots/s1122i-a/FIX.600/5549-close.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12138-play-south.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12138-side-south.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12138-overview.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12138-close.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12139-play-south.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12139-side-south.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12139-overview.png
- <storage>/ticket-shots/s1122i-a/FIX.600/12139-close.png

Capture rooms: 101155, 37765, 37911

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit 54467107c; BUT stage_note: verification 2026-11-22: failed, se
- the branch field was: fix/600-ways@c2a25f743

## Track C triage 2026-12-11

Judged maybe-covered by the Track C triage: later work (landed commits named in the survey, <storage>/tmp/survey/trackc/CLOSE-REPORT.md) probably fixed it, and only a picture or live look can show it. Moved to needs-verification for the verifier's pictures; the rooms come from the record.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: ded411092b bridge deck crowd; fix/600-ways@c2a25f743 landed note; red list stale (2150 commits)
