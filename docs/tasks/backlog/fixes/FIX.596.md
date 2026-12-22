---
id: "FIX.596"
kind: "fix"
status: "superseded"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
covered_by: "FIX.792"
superseded_by: "FIX.792"
closed: "2026-12-12"
---

# FIX.596 — Verifier red: Ground and heights disagree: room_ground() against resolve(), piers off the grid, water floors, road steps, hulls on nan ground, miniatures off the land
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- ground_build_smoke: `room_ground() from the overlay's data is resolve()'s and road()'s for all 29991 rooms: 26 differ [60190, 60191, 60192, 60196, ...]`.
- height_invariants_smoke: `every room stood on the world's land reads its drawn floor on the grid: 15 off of 20463` (1.46 at 110713 Narrow Pier, 0.98 at 17243 A Landing, 709 On a Dock, 9739 Abandoned Jetty, ...).
- water_level_agreement_smoke: `a water room's floor is its reach's level (4 differ: 9619, 17143, 105885, 118302)`.
- redhorn_pass_smoke: road steps 9.8, 13.8, 14.4 over rough_step_max 4.6 (116223-15248, 15248-15247, 15268-15267); 15257's bush +0.23 over its ground.
- ship_moorings_smoke: under the hulls at the Grey Havens and the coastal path ground_y and water_y are nan, kind land; Below Decks' surround has sea_y nan.
- miniature_ground_smoke: `Miniatures stand on the land: 134` off, A018 and the mess hall among them.

Landing guess: the piers and landings point at the deck/ramp change of FIX.525 (2927e64a5, bake/bridges_under.py, water_verdict.py) or FEAT.298's fine ground; the rest unsearched. May be several causes: split once the first is found.

## Acceptance

- the six smokes green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-21 CET (third worker, branch fix/596-ground: the canyon rim count)
Commit: see the branch tip
Done by the first worker (a89afb1e8): ground_build (Dunland cave roads), height_invariants docks/piers, water_level_agreement,
miniature_ground pins (see git log). This worker:
- height_invariants, 4951 Crown of Weathertop: neither value is wrong. gem.weathertop-crown puts 4951 ATOP the gem: socket_bed.lay()
  floors it at the bed (16.5156) plus lift_of() = gem floor 2.38 less its sink 1.9 = 0.48 -> 17.0 (float16), where the game stands it on
  the crown's flagstones. The check read every room on the bare land; tools/height_invariants.py now reads a room atop a laid, drawn gem
  at the drawn land plus socket_bed.lift_of() (surface.json `sockets`), as it reads a dock on its deck. Provable on today's bake.
- ship_moorings: decided by Fable, 2026-11-21 (the user may overturn): FIX.69/FIX.77 win for vessels. A ship's frame gets NO frame land,
  so its surround keeps its sea; every other frame keeps FEAT.231 as written. Reason: FEAT.231 is for storeys on terraced earth; a ship's
  storeys stand on its hull and its sea level comes from the parent's quay (SeaLevel.sea_level(), ship_children()), which the frame-local
  bake cannot know. Built: FrameGeometry.of() marks a ship's frame `vessel` (SeaLevel.is_ship()), bake/frame_land.py make_all() skips it
  (tests/test_frame_land.py: a vessel frame of two storeys gets no land, a house beside it does); SurroundSea.sea_at_world() in a frame
  with a land answers from FrameLandFile.body_at() (window point to lattice as FrameLand.window_x/z turned round; water_y the body's
  level less the window origin's storey, ground_y less the header's bed): the hulls at the Grey Havens read nan before and read open
  water now (gate on today's bake: the-white-ship-2 and the fishing boat at -1.2). LEFT: the-white-ship moored at 1802 in
  space:the-coastal-path still reads nan: that frame's land (storeys [0, 3]) has NO body at all, so the quay's sea is missing from
  frame_land.bin (sea_fronts() found no sea front there); a frame-land sea-front cause of its own, not traced.
  InstanceSurround._window is public as map_window (the private_reach rule; the file is at its size cap). The Below Decks part needs the
  bake (edges + frame_land.bin). Not added: a "no ship-icon space in frame_land.bin" check in frame_land_made_up_smoke (a fast, made-up
  smoke with no map: it cannot see spaces); the Python rule test holds it.
- redhorn_pass 15248 / 15267: cause is NOT FIX.544 but FEAT.227's canyon bodies (tools/land_trench.py, bake/landform_field.py
  canyon_sinks()). land_trench makes each a one-room canyon (15248 "crevice", depth 4.6, walls e/w; 15267 a ravine, depth 7.8, walls
  n/w). canyon_clamps() holds the road rooms outside (the user's rule 2026-11-12: "the canyon wins over a walk out"), so the member alone
  sinks and both its road steps break rough_step_max. 15248: its west wall's rim is 15167 (98.9), a LOWER lane of the serpentine, so it
  sinks to rim - depth, capped at 2 x depth under its solve (106.1 - 9.2 = 96.9). 15267: its north side faces 15285, a TUNNEL room not
  in the solve, so the side is "free" and its rim is its own floor: it sinks its full 7.8 though its west rim (the crest 15266, 129.7)
  already stands 15 over it. HS.42's faces (side facts up 12 on both sides) are as the statement says (15248 faces e and w) and do not
  set the floor. Design call, not built. Proposal: in _canyon_rules()/canyon_sinks(), (a) a room across standing lower than the
  member's solved floor is no rim (a rim is above the bed; the lower lane is the plain), and (b) a free side (no room across in the
  solve) asks nothing of a member that already stands its depth under a real rim. Both 15248 and 15267 would then not sink; no map-wide
  count made yet (needs a bake census of canyon sinks before/after). Alternative: a canyon member on a ROAD whose ways out are walks
  ramps to them (as an unwalled member does). The tree +1.84 at 15257: not traced (15257 is no canyon member; it may be the
  neighbours' ground moving): re-measure after the canyon call.
- canyon rims, the count (third worker, 2026-11-21): the call "a rim stands above the bed" (decided by Fable, 2026-11-21, the user
  may overturn: (a) a walled side whose room across stands LOWER than the member's solved floor is a free side; (b) a free side asks
  its depth only when no real rim already stands the member's depth over it; no road rule) was counted BEFORE building, and NOT built:
  it changes more than the ~30 members allowed and touches the pictured Bruinen gorge. No per-member pre-sink solve is saved, so the
  count is an estimate from arch's last bake (world.json heights.canyons `short`, heights.json floors, landform_groups.json,
  room_land.json.gz; 321 walled members): (a) certain (rim under the member's height at the census) 18: 107805 110755 110809 111336
  111448 113149 113151 115159 14720 15196 15667 16824 5038 5039 6584 6945 6969 7845; (a) likely (rim under the estimated solve floor)
  31 (+107790 112027 114171 115226 116680 118877 119702 119703 120689 2165 6791 6793 7865); (b) estimated 13: 110400 111336 113149
  113151 119225 14996 15267 7197 7845 7897 7946 8076 8764 (upper bound 52: a free side and a real rim). Together about 40, an
  undercount (a capped member's solve floor is underestimated: 15248's real solve 106.1 puts it in (a)+(b) though the estimate missed
  it). 6969 (Bruinen gorge, FEAT.227's picture): its west rim 6968 (12.6) stands under its floor at the census (18.2), so its west
  wall turns free and asks floor-6 instead of 6.6 (unless the water beside holds it anyway). The canyon at 115325 is unchanged (one
  free side, no rim). Needs a narrower call (e.g. (a) only within solve noise, or (b) alone) or a real before/after bake census.
- catacomb_entrance 101155 LEAVES FIX.596 (coordinator, 2026-11-21): it and the 4574 cellar red go to a new sockets-track
  ticket the coordinator files; the notes stay here for it: the catacomb is a room way model (way_models down, WayHead, scale 2.79, 6.5 x 5.4 units) set by
  ModelFooting's lean on 101155's own plate, which is tilted (-0.06, 0.145) on a hill `crown` landform (hill_lift 2.48): the lean takes
  the plane, the dome's curve leaves -1.39..1.14. No bake stage levels land under a way model; by docs/tasks/sockets/design.md ("a gem
  never lies on whatever land is there, the land is made for the gem") this is a gem. Proposed row (gems_hand.json):
  {"id": "gem.catacomb-101155", "socket": "land", "gem": "object_model", "piece": "ruined_catacomb_entrance",
   "rooms": {"mume:<101155's key>": "on"}, "cells": [1, 1], "turn": 0, "base": "sunk", "share": "auto", "replaces": ["props"],
   "request": "FIX.596"}; it needs a `gem` block on the piece (tools/meshy_kit/install.py: size at the way model's scale, floor, sink by
  its ground line) and GemStand must take over the WayHead for that room (one drawer, not two). The ELEVEN catacomb rooms are the class;
  the call is whether all way models become gems. Not built. (The same log also fails 4574 "cellar-of-a-citadel has the catacomb": a
  separate fault, not in this ticket's list.)
Validation: see the gate note on the task index (stage gate)
Next action: a narrower canyon rim call (redhorn; the Fable call counted ~40 members and 6969, not built); Weathertop and the ship frames need only the landing bake
Blockers / unverified: ship_moorings' Below Decks and the vessel frame need the bake; redhorn waits on a narrower rim call (101155 left for the sockets track)

- re-run on main 52f6d13ec (2026-11-22, branch fix/verifier-doors-ground, arch, map from map.conf; `./run.sh --headless --script
  tests/NAME.gd -- --map=$(tools/store_paths.py map)`): GREEN ground_build, height_invariants, water_level_agreement,
  miniature_ground. RED redhorn_pass and ship_moorings only; Below Decks and the vessel frames now pass (the landing bake carried them).
  - ship_moorings: only `space:the-white-ship` at 1802 (space:the-coastal-path) is left, ground_y/water_y nan, kind land. Cause traced
    (read-only on data/world/edges.json.gz): the frame has NO sea side at all. 1802's south side (the way to the ship, edge
    1708:north|1802:south) is closure kind none, `sea` false, and no other room of the frame has a sea closure, so sea_fronts() finds
    nothing. Tried and dropped (not committed): a side whose room across is aboard a vessel frame counts as a sea front (a mooring),
    kept whatever the mask holds. It finds 1802 south, but make() still lays no sea: the column south of 1802 is owned by 1809 and 1808
    (storey 2, frame rows (26.5, -91.5) and (27.5, -91.5)), so no open point near 1802 lies south of it; the land there is the footing of
    Avallone's upper storey. The ship is moored into the upper town's column: a layout clash, not a frame-land rule. Next: a hand fix for
    this one place (move the mooring model `1802:south` or the upper rooms in the coastal path's layout), the mooring rule above only with
    it; both need the bake to verify.
  - redhorn_pass on 52f6d13ec: orders "116223 109.7 over 15247 107.5", "15269 124.1 over 15270 123.4"; step "116223-15248 6.1" (15267's
    step no longer fails); "15257's props ... tree +1.76". All still wait on the narrower canyon rim call above (needs a before/after
    bake census; not built: no bake on this branch). The tree is re-measured after it.

- HAND FIXES (2026-11-22, branch fix/verifier-doors-ground, the coordinator: "hand fix, not a rule"); they ride the next landing bake:
  - White Ship at 1802: Avallone's upper storey stood south of the quay in the ship's column. Words put it north, on the cliff top (1802
    "the dark walls of the cliff behind ... the crests of waves upon the sea"; 1808 "along the top of the cliff overlooking the harbour
    below"; 1810 "follows the south-facing cliff"). tools/place_by_hand/avallone_mooring.json (applied with --force over TODO 2.23's lines):
    1804-1807 and 1808-1813 three cells north, to MMapper's own cells (court row y -87, path row -88; quay -90), storeys kept. And
    bake/frame_land.py HAND_FRONTS {"space:the-coastal-path": {"1802": ["south"]}}: a hand sea front kept whatever the world's sea mask
    holds (Valinor is off it; the way to the ship is an exit, no sea closure). Decided by Fable, 2026-11-22 (the user may overturn).
    Offline proof (in-memory frame_land.make() on edges.json.gz rows moved the same way): one sea body at -1.2 (the ship's seat),
    water from 1802's south side to the land's edge across the quay's width; the upper path stands 9.2 over a cliff row at quay level.
    tests/test_frame_land.py HandFront (3 tests). Waits for the bake: the layout (edges.json.gz rows), frame_land.bin, then
    ship_moorings_smoke. The sea is one cell wide (the quay's width): HAND_SEA could widen it later if the picture wants it.
  - redhorn_pass: heights_hand.json HS.698 (15247 >= 116223 + 0.5; HS.695 then lifts the crevice 15248 with it), HS.699 (15270 >= 15269
    + 0.1, the ridge "rises only for a moment"), HS.700-702 (15271, 15268, 15267 each at most 4.5 under the room before: the descent after
    the ridge stays walked). Offline proof: bake/hand.py keep_statements() on the 52f6d13ec floors gives 15247 110.25, 15248 106.06,
    15270 124.25, 15271 119.75, 15268 115.25, 15267 110.75: every ORDERS pair holds and every road step <= 4.6 (largest 116221-116223
    4.6 as today, 15267-15275 4.45). Waits for the bake (the story solve may move the inputs).
  - 15257 tree: readings.json mume:16224941 suppress ["tree"] (the firs "dot the view"; the reading's one tree stood on the steep
    trail and MapProps.seat() lets a prop down only part of its height). Decided by Fable, 2026-11-22. Waits for the props layer
    (tools/props_bake.sh, run by the landing: land_package.sh step 5b or the world bake); until then test_props_layer_fresh is stale.

## Map edits of this class (intake 2026-11-20, linked 2026-11-21)

MAPEDIT.1117, MAPEDIT.1121, MAPEDIT.1131: the floor is broken (ground defects). Fixing the class should close them; check each room when this lands.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> 17243 A Landing: the dock deck lies on dry grass before a smial whose turf hill hangs out over the river as a flat translucent sheet; 110713 Narrow Pier is a wide square raft standing over the water with a translucent box in the water north of it. Redhorn and the White Ship are not pictured.

Look at: 17243-play-north (the turf sheet over the river), 110713-play-north / close

Pictures:
- <storage>/tmp/shots-4b17-b1/FIX.596/110713-play-north.png
- <storage>/tmp/shots-4b17-b1/FIX.596/110713-play-south.png
- <storage>/tmp/shots-4b17-b1/FIX.596/110713-overview.png
- <storage>/tmp/shots-4b17-b1/FIX.596/110713-close.png
- <storage>/tmp/shots-4b17-b1/FIX.596/17243-play-north.png
- <storage>/tmp/shots-4b17-b1/FIX.596/17243-play-south.png
- <storage>/tmp/shots-4b17-b1/FIX.596/17243-overview.png
- <storage>/tmp/shots-4b17-b1/FIX.596/17243-close.png
- <storage>/tmp/shots-4b17-b1/FIX.596/709-play-north.png
- <storage>/tmp/shots-4b17-b1/FIX.596/709-play-south.png
- <storage>/tmp/shots-4b17-b1/FIX.596/709-overview.png
- <storage>/tmp/shots-4b17-b1/FIX.596/709-close.png
- VERIFIER FAIL 2026-11-22 (main 4b17906d8, shots-4b17-b1), fixed on branch fix/water-structures:
  - 17243 A Landing, "the dock lies on dry grass": BAKE cause. The dock's water (water_verdict.dock_decks()) was its own footprint only: its
    plate stands 1/8 cell west of the Brandywine's (17244) rect, so dock_water.toward() (flush sides only) gave nothing, and the two rooms'
    facing edges stayed a ridge of land (5.8-8.4 over the 5.73 level); the dock's east side then read as a land side and the ramp kept its
    east edge dry: a pool alone under the planks, grass all round. Fix: dock_water.water_reach() (a gap of at most GAP_MOST 0.5 cell) and
    dock_water.join(), called first in dock_decks(): the land from the dock's footprint to its room of water's middle is that water
    (labelled its reach, SHEET_BED under the level), but a land plate's stand or a built cell other than the dock's own. Offline proof on
    the baked arrays (in memory, nothing written): 17243's pool joins the river (16 + 13 points), 9 docks of 10 gain 8-29 points, 161 in
    all; water_verdict.faults() R1 157, R2 31, R4 0, R8 82, R9 0 unchanged, R10 narrow 35 -> 34. Needs the landing bake for its picture.
    tests/test_dock_water.py (the reach across a gap, flush, a cell apart, a corner).
  - 17243, "a smial's turf hill hangs over the river as a flat see-through sheet": RUNTIME. The Fish Farm (17240, 17241; "a wooden
    structure very much like a small shed has been built on the River itself", "some sort of storage shed") is two rooms in the Shire
    with no house word, so Smial.is_smial() drew it as a hobbit-hole's turf hill over the river. smial.HOUSE_WORDS gains sheds?|storage:
    it is a building with a kit roof now (pictured; walls are the town kit's grey, a wooden shed look would be a model of its own).
  - 110713 Narrow Pier, "a wide square raft high over the water": RUNTIME, two causes. (1) Every plank pier was 12 wide
    (ObjectBridges.WATERFRONT_WIDTH); a pier its reading's quote calls narrow ("This pier is much narrower than the one to the east",
    PropLooks.narrow_of(), word list prop_looks.NARROW_DECK) is now NARROW_WATERFRONT 6 wide along its way, its people on that width.
    (2) The pier is stacked over 110704 Shallow Shoreline (its way down), and MapTerrain.build() laid the deck's own water sheet, a
    dark 16x16 square 1.2 under the planks, the "raft"; a waterfront's deck stacked over a room of water (RectIndex.below()) lays none,
    as a bridge over its river's room. Pictured: a narrow pier on pilings standing high over the sea ("standing high above its
    surface"). Left: its way down is a stone flight in a shaft under the planks (the way's own look; a ladder would suit a pier).
  - 110713, "a see-through box in the water north of it": NOT the pier. It is space:shallow-gulf, the underwater wreck rooms (110683,
    UNDERWATER), drawn in place as its glass box of water at the sea's surface (MapTerrain.build_water_over()). How an underwater room
    shows from above is its own design question: proposed as a new ticket, not changed here.
  - Pictures (arch, off-screen, this branch's checkout on the 4b17906d8 bake): ~/mume/storage/tmp/water-shots1..3/.

## Verification 2026-11-22: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> Same complaint: 17243 A Landing's deck still lies mostly on dry grass, and a translucent box still stands in the water north of 110713 Narrow Pier. Redhorn and the White Ship not pictured.

Look at: 17243-close, 110713-overview

Pictures:
- <storage>/ticket-shots/s1122i-a/FIX.596/110713-play-north.png
- <storage>/ticket-shots/s1122i-a/FIX.596/110713-play-south.png
- <storage>/ticket-shots/s1122i-a/FIX.596/110713-overview.png
- <storage>/ticket-shots/s1122i-a/FIX.596/110713-close.png
- <storage>/ticket-shots/s1122i-a/FIX.596/17243-play-north.png
- <storage>/ticket-shots/s1122i-a/FIX.596/17243-play-south.png
- <storage>/ticket-shots/s1122i-a/FIX.596/17243-overview.png
- <storage>/ticket-shots/s1122i-a/FIX.596/17243-close.png
- <storage>/ticket-shots/s1122i-a/FIX.596/709-play-north.png
- <storage>/ticket-shots/s1122i-a/FIX.596/709-play-south.png
- <storage>/ticket-shots/s1122i-a/FIX.596/709-overview.png
- <storage>/ticket-shots/s1122i-a/FIX.596/709-close.png

Capture rooms: 29991, 60190, 60191

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: likely-fixed sweep 2026-11-27 (low): handoff says landed/fixed and names main commit a89afb1e8; main commit ad8a1638a: FIX.596: hand fixes for the
- the branch field was: fix/596-ground@33afff7f5

## Covered by FIX.792 (2026-12-02)

This defect is one case of root-cause ticket FIX.792, which removes it at its source (one owner per fact, ADR 0212). The work is
done there, not here. This record stays open as a case FIX.792's proof must cover: when FIX.792 lands, check this record's
acceptance on its rooms and close or reopen it with that evidence. (Fable's plan of 2026-12-02, section 1, checked against the record.)

## Superseded 2026-12-11 by FIX.792

The ground-and-heights verifier red is the one support surface case; FIX.792 owns it. Closed 2026-12-11 in the Track C triage: duplicate of FIX.792.
