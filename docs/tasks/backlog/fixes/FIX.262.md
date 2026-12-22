---
id: "FIX.262"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.262"
owner: "unassigned"
closed: "2026-10-24"
---

# FIX.262 — Mountain-era regressions: census and repairs (marsh water, square lakes, great gates, a floating cave portal, weak marsh and shore grounds)
## Goal and scope

The user, 2026-10-23: "we also need to get all the mess fixed, that unraveled due to mountains changes." This record is the
census of what the mountain rounds (FEAT.86 surface, FEAT.87 shape r1-r3), the plains ground shader (terrain/plains) and the
ledges/pits release (e903d4322) left worse, one item each, and the order of their repairs: cause before change, one branch
each, before/after captures for the user; world changes wait for the coordinator's one release bake per batch. Owned:
bake/, the ground and terrain shaders and src/world terrain code.

## Census (2026-10-23, main 395cab633, the release world ebafda39)

Evidence: main's map tier (`tools/remote_gate.sh --record-main`, 134 of 139; desktop storage/gate-results/main/395cab63.json,
logs storage/tmp/mume3d-gate-633433/main-map); the reds run again on 823aaef31 (the world before the release,
storage/tmp/census/pre-release-gate.log); off-screen captures of main with the ground shader on and
`MUME_GROUND_SURFACE=off`, beside the oldest captures kept (storage/tmp/census/cmp-*.jpg on the desktop; capture.sh there).

| # | Regression | Evidence | Since | Cause |
|---|---|---|---|---|
| 1 | **Marsh water: dark, blocky sheets with square stepped edges** where marsh rooms are; at eye level in a marsh (2396) the player stands in one flat sheet of open water to the horizon. The user: marshes "looked much better before". | cmp-marsh.jpg (2396), cmp-marsh2.jpg (99667), cmp-marsh-eyes.jpg | before terrain/plains (the same on the pre-plains captures); before FEAT.87 unknown | unknown. NOT the ground shader: on and off show the same water. In the bake's water (water.bin/classes.bin) or the client's sheet. No marsh capture older than 10-22 exists, and the store keeps no world before world-b93c5aa2 (FEAT.87 r1): the bisect needs a rebake of 69c03f197's code |
| 2 | **Water looks different patch to patch** (valley-range views): river and lake stretches in different darks, square-cornered | cmp-valley.jpg | likely the same as 1 | unknown, probably 1's |
| 3 | **Square lakes**: lakes with straight sides and square corners round 16477 (the valley lake of pits-fix3) | cmp-lake-close.jpg; storage/tmp/pits-fix3/valley-lake-cmp.png | the pits rounds (pits-fix3 showed it); still on the release | unknown; lake_reach() keeps a lake's water and banks unfilled, which may keep the cells' square shape |
| 4 | **great_gates_smoke red**: the land round the Threshold, 16350 north 67.97, needs 68.02 | map tier; green on 823aaef31 | the release e903d4322 (red on every trial since mountain round 3) | the mountain relief/SKIRT or the pits' fill near the gate; a ruling too: 0.05 under the line |
| 5 | **rules_build_smoke red**: A Gory Cave's portal model floats 0.6 over its ground | map tier; green on 823aaef31 | the release e903d4322 | the release's land under the cave's front (pits, ledge notch or relief); unknown |
| 6 | **Marsh ground weak**: with the ground shader a marsh room's land is plain meadow green (2396), nothing wet about it | cmp-marsh.jpg | terrain/plains | known: the marsh ground layer of the plains shader is weak (mume-00's hand-over) |
| 7 | **Shore ground weak** (110563): the sand-and-grass band reads as plain grass | cmp-shore.jpg | terrain/plains | known, as 6 |
| 8 | **Straight-edged smooth patch on a trail view** (mume-00, docs/tasks/mountains/HANDOVER.md "Open" 2) | not caught in the census views (trail 3449 and its eyes view are fine) | terrain/plains | likely a room floor still drawn by the old shader; the view must be found again |

Not regressions of this work (seen in the same tier, for the coordinator): elevation_frames_smoke (A Watery Pit 807 raised
-4.60, a golden change: red on 823aaef31 too, i.e. before the release), hud_smoke (the room panel 121 high, was 138: red
on 823aaef31 too), body_scale_smoke (flaky, FIX.258). height_invariants_smoke is green on main: its red was a trial-only
comparison (a trial census against data/world's grid), so it is a test matter, not a land regression.

## Items 1-3, the bisect (2026-10-23)

Worlds: a trial rebake of 69c03f197's code (the last main before FEAT.86/87; release recipe of that time, story off inputs,
--story-passes 3, --planes-faces=all; storage/tmp/marsh/premtn/world, 707 s; its grid close to, not byte-equal with, the
shipped ed9eac7a, whose other files are gone), the store's world packs of mountain r1 (b93c5aa2), r2 (82f5c46f), r3
(86215413) and the release (ebafda39). Clients: main's (395cab633) and 69c03f197's. Views: marsh 2396 (orbit, eyes),
Midgewater 99667 (orbit, far), shore 110563, valley-range 119546, lake 16477. Sheets: desktop storage/tmp/marsh/oc-*.jpg
(old client + old world, main client + old world, main client + main world), pm-*.jpg (old world, main). The cmp-*.jpg sheets labelled r1, r2, r3 are void: their world folders were written beside the wrong checkout and the captures fell back to main's world; the result rests on the pre-mountain rebake, which did load (its mountains differ in the valley-range view).

Result: **no change.** The marshes' dark square pools with grass islands, the white fall streaks between the pools (the
water steps between rooms of different levels), the player standing in one flat sheet at 2396, the square lake at 16477
and the river's darker stretches are the same in every pairing, from the pre-mountain world through the pre-mountain
client to main. The only difference is the land round them: the plains shader's green against the old khaki. So items 1-3
are not regressions of the mountain rounds: the look is older than 10-21. Needs the user: which view and which day
looked better (a picture, or a date), or whether these are to be improved as they are (then features, not fixes).

## Items 1-3 moved to FEAT.93 (the user, 2026-10-23: a rework, not a restore)

## Item 4, great_gates (fix/262-gates-set-in dc94dcedb)

Cause: HS.38's set_in is a side fact; north of the Threshold no room stands across, so only the planes' soft pull met it (6.44 of
9.0 on r3, 6.25 on the release; the test's line 6.3). Fix: bake/set_in.py hold() after the pits' fill, before the doors: a
band beyond each named side at floor + by_at_least, eased out with wandering edges. Trial release (storage/tmp/gates/world2): exit 0,
verify ok, 16350 north 8.25 of 9.0; with it installed: great_gates, redhorn_pass, entrances, height_invariants, sea_colour,
waterfront green (8 of 8); python only test_store_check (a trial's world is not in the store). Captures (storage/tmp/gates/
cmp2-*.jpg: release, first trial, softened band): the slot's sides stand taller and steeper than on the release, and a raised block
with straight sides shows west of the stair in the north view.

**The user's ruling, 2026-10-23:** "Keep the release land at the Great Gates and loosen great_gates_smoke to what the release gives (the 0.05 is not worth box walls); drop the set_in hold." Done on fix/262-gates-test 126fcd78a: SET_IN_MET 0.7 -> 0.65 (the release's 6.25 is 0.69 of 9.0; a sag of 0.4 or more still fails); remote_gate great_gates_smoke 4 of 4. fix/262-gates-set-in is dropped (not landed).

## Item 5, A Gory Cave (fix/262-cave-foot 9cf3dfcd8, client only)

Cause: its model is a side door of A Precarious Ledge (96200), a miniature room drawn in the world; ModelFooting.applies() seated only
models whose space's parent is the world, so it was never seated and hung at the ledge's floor; the release's 0.08 rise of Below a
Cliff (6383) took it from about 0.5 to 0.6 over the land. Fix: the frame a model stands in is its outside room's. Gate 6 of 6
(rules_build, placement_contract, entrances); entrance_seating 332 front models seated before and after, none floating; captures
storage/tmp/cave/cmp-*.jpg (no visible change at that scale).

## Items 6 and 7, marsh and shore grounds (fix/262-grounds, client only, 2026-10-24)

Cause (6): the ground's marsh was gp.marsh with 70 % of water_color past a step of near.g (0.6..0.72): broad flat grey-green
patches, nothing wet between them; and a marsh room drawn by the land (kind 5, under the water's level or away from it) took
its tile's flat colour. Fix: marsh_wet() (world_terrain.gdshader, also land_paint's marsh class): the marsh ground darker
than the meadow, the reeds' olive and brown and darker soaked hollows by the land's noise already read (29, 260 and 11 units,
wide smoothsteps, no cell's line); no pools of its own (open water in a marsh is the water sheet's, where FEAT.93's mask
has it); a marsh room's ground is marsh_wet() too.
Cause (7): the sand was the band under 1.4 units only and off every room's share (1 - room_share), so the coast's field
rooms drew grass to the water. Fix: a band along the sea's edge too (the classes' blue, wandered, fading beside the sea
mask, under 3..7 units), sand in patches of the land's noise with grass between, over field and marsh rooms along the sea
(not a town's); the low band over the land's own as before.
Cost: no new texture fetch (the sea mask is read once now where it was read twice); marsh_wet() a dozen ALU ops where a
marsh is; the sand's picture taps (the existing shore branch) along the sea edge's band too. In ring 0 (LAND_SAMPLED)
all of it is paid in the land bake's chunks, not per frame.
Captures (desktop storage/tmp/fix262g): ba-after2-*.jpg (shipped main / branch) at 2396 (orbit, eyes), Midgewater (far, close),
4775, shore 110563, lake 16477, the gulf; after1-nowater/ and main-nowater/ with --hide=water. Seen: the marsh ground reads
wet (olive-brown, mottled, darker than the meadow) at 2396, Midgewater and 4775; the shore a pale sand-and-grass band
along the sea at 110563 and the gulf; lakes unchanged. Left: the broad flat green sheets with stepped edges in Midgewater
close and 4775 are the water sheet's marsh water (FEAT.93's shipped-world check), not the ground.

## Item 8, the trail patch (2026-10-24): not reproduced

Looked at once: 3449 (orbit, eyes), 873 Bend in the Trail and 8484 A Narrow Trail (orbit, eyes; storage/tmp/fix262g/trails-a.jpg,
trails-b.jpg): no straight-edged smooth room floor. Closed as not reproduced.

## Order of repairs

1. Marsh water (1, 2): bisect first. Rebake 69c03f197's code (pre-FEAT.86/87) as a trial, capture the marsh views on it;
   then main's code with the mountain stages off where switches exist; find the change, then fix.
2. Square lakes (3), after 1 (they may share the water cause).
3. great_gates (4) and A Gory Cave (5): the land at both places in the release, which pass made it so.
4. Marsh and shore grounds (6, 7) and the trail patch (8): ground shader work, no bake.

## Acceptance

- Each item: its cause named, a fix on its own branch with before/after captures, the user's look; the map tier on the
  trial with no new red; great_gates_smoke and rules_build_smoke green after the batch's release.

## Validation

Per item, in its own section below as it is done.

- 2026-10-24, the user: marshes "okayish", mountains "okayish"; items 6-8 landed (9abcebdec); items 1-3 live on in FEAT.93 (square lakes next). Closed.

## Handoff / resume

Updated: 2026-10-24
Commit: fix/262-grounds (items 6, 7)
Implemented: items 1-3 moved to FEAT.93 (landed); 4 and 5 landed; 6 and 7 on fix/262-grounds (shader only, no bake);
8 closed, not reproduced.
Validation: off-screen captures before/after (items 6, 7 above); quick_gate (see the hand-over line).
Next action: the user's look at ba-after2-*.jpg; the integrator lands fix/262-grounds.
Blockers / unverified: the laptop's Mobile renderer not run (no new fetch, cost argued, not measured); the marsh's
outline against the meadow stays straight-sided from far (the rooms' blend loses its bend as cells shrink), now with more
contrast.
