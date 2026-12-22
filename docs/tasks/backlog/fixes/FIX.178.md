---
id: "FIX.178"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.178"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.178 — terrain_smoke red on main: connected outdoor rooms not open, per-side overrides, R2c mask 1 wrong
## Goal and scope

`tests/terrain_smoke.gd` fails on main 961b9c1a4, run by mume-da on the aza desktop
(`tests/run_all.sh --map=/home/aza/mume/adra.xml --tier=map --no-cache --jobs=6`, map md5 879e3bd8731e8a44e437c7ab3b7dff79,
2026-09-20), and again alone on a quiet machine (`tests/run_all.sh --no-cache terrain_smoke`), the same failure both times:

```
ERROR: Connected outdoor rooms stay open
ERROR: Per-side overrides compose with terrain profile
ERROR: R2c: the mask at 2 texels a cell is the rooms' cells, as before: 0 uneven, 1 wrong, 20725 of 20726 cells (300 on the land; 233 cells held in part, 2 texels apart there)
ERROR: A river's bank is the ground the room across lays, of its kind: 1 wrong, ["21449/north 119475: (0.2941, 0.3216, 0.2706, 2.0) against (0.4157, 0.4235, 0.3059, 2.0)"]
ERROR: The banks of two rooms of a river meet at one slope: 835 corners (7 more left out at a bridge's deck over water), 2 over 0.05 (21449-21448 north 0.124, 21450-21449 north 0.161), worst 0.161 at 21450-21449 north (21813 and 119475, their grounds [0.0, 0.123046875, -0.064453125, 0.0, -1.0, 0.025390625, -0.12630207836628, -1.3125, -0.9033203125] and []): 0.161 against 0.000
ERROR: Hill country comes down to the land where its floor gives way: 10 of 2019 sides stand over 0.5
ERROR: Room 2548's rock side 2 leaves no way through along the edge: the widest gap 0.68
ERROR: Room 113164's rock side 0 leaves no way through along the edge: the widest gap 0.88
FAIL: terrain checks
test_support: FAIL, exit 1 (failed is set; 2616 checks ran)
```

Logs: `/home/aza/mume/storage/tiers-961b9c1a4/map/terrain_smoke.log` (the tier) and `/home/aza/mume/storage/tiers-961b9c1a4/rerun/terrain_smoke.log` (the rerun), aza desktop.
Green on the aza desktop at 2eec44c9 (2026-10-09, the verifier's last whole-map run there, the same map), so it turned red in the 713 commits from 2eec44c91 to 961b9c1a4. Not bisected.

Every run on this tree also starts with `WARNING: found.json: rules changed; made by rules 294698935434, the code's
are eeeb706206d7`: the found layer is stale against the code, which may be a common cause of several of the map-tier
reds filed with this one (2026-10-14, mume-da/tier-reds). Give the case its verdict: a regression (name the landing),
a stale expectation a deliberate landing superseded (cite it), or the stale found layer.

## Acceptance

- terrain_smoke green on main, or its expectation updated with the superseding commit cited; no check weakened without it.

## Validation

`./run.sh --headless --script tests/terrain_smoke.gd -- --map=<adra.xml>`; `tools/quick_gate.sh terrain_smoke` at handoff.

## Decisions and evidence

Filed from the full map and capture tier run on 961b9c1a4 (2026-10-14, mume-da). Nothing decided yet.

**Bisected (2026-10-14, mume-da, aza desktop, adra.xml md5 879e3bd8..., the same as the ThinkPad's):** first bad `59474e36e` (Nineteen rooms sealed in Moria's rock drawn under rock, by hand (sky-sealed, finished) (2026-10-09)); first-parent to bcec9247d (a merge of main into hud-research-land), then inside main; git bisect run on this test's own failure line, from 2eec44c91 (green here on 2026-10-09). The found layer is not the cause: tools/found_refresh.sh on 3f89097ce says fresh (0 entries), and the test is red there too. Verdict to give: or one of its two branch commits 488e83490, 189bd6e22, which crash (rc 134) and could not be tested. Per-step logs: /tmp/claude-1000/.../scratchpad/bis-<test>-<sha>.log on the desktop (not kept).

**Verdicts (2026-10-14/15, mume-da/reds-ground), line by line.** Bisected again per line from 2eec44c91 (green) to
64dd9ba9b, adra.xml md5 879e3bd8, in scratch worktrees (removed).

- *Connected outdoor rooms stay open*, *Per-side overrides compose with terrain profile*: stale test against the room
  data cache. Fast rooms on by default (`f0503e3b2`, 2026-10-10) gives every layout a RoomDataCache memoising
  MapPresentation.boundary(); it forgets on the layout's, the overlay's (forget_resolved()) and Discovery's counts of
  change, never on a hand writing a catalogue's rooms or `custom.data`, which the made-up fixture does between its
  checks. The fixture now drops the memo (`fixture.layout.data_cache = null`). Nothing weakened.
- *R2c mask, 1 wrong*: stale expectation. The cell is (377, -159), claimed by `tower:hand:durins-tower`, whose
  footprint (11 x 11 units, 0.6875 of a cell, in the cell's middle) covers none of the cell's 2 x 2 texels whole, and
  GroundRaster marks a footprint's own rectangle texel by texel where it covers the texel whole (R5b). The footprint
  came with `30446b51e` (2026-10-09, Durin's Tower its own place), which reached the bisected line through the merge
  488e83490 (crashes, skipped): hence the record's first bad 59474e36e, whose own change (19 Moria skies) is not the
  cause. The check now counts a cell a footprint covers no texel of whole (with no room in it) as a partial cell,
  expected unmarked; every other footprint cell is held as before.
- *A river's bank is the ground the room across lays* (21449/north) and *The banks ... meet at one slope*: first bad
  `cb1cf1b9d` (2026-10-09, the perches stand over their foot). Small Flet (21922) is now laid in the cell of its foot,
  Landing in the Forest (119475), a storey up its tree, and first in the cell, so GroundEdges.cell_room() and
  ground_room() gave the Celebrant's bank the flet's deck colour. Real bug, fixed: GroundEdges.on_ground() leaves a
  room of a space's upper storey (storey_in_space() != 0) out of a cell where a room of the ground is too. The corner
  check then met the foot's level miniature floor (no controls of the land: MapElevation.controls() []) beside Forest
  Road's: the check leaves out corners at a room of a space (2), citing cb1cf1b9d; the bank's own slope against that
  floor is still held.
- *Hill country comes down to the land*: real bug, fixed (2026-10-15, the coordinator: finish it). 10 of 2019 sides
  (the check allows 4): 1314 east and 1315 east (the review's T11, known), 7625 north and south, 7626 north, 7627 north
  (2.11), 7680 south, 8462 east, 117803 and 117804 north. Every one is a room of other than one whole cell: two thirds of
  a cell (1314, 1315 and the Bruinen pocket's Base of a Cliff 7625-7627, which MAPEDIT.16 item 6, `c1751321c`, laid three
  to two cells), two cells (7680), half a cell (8462), a seventh of one (117803/4). TerrainFacts.land_cells_round() names
  no open cell round such a room, so relief_of()'s LAND_AT was 0 and land_fade() never brought its hills down where its
  floor gives way to the land (GroundEdges.land_spans() did give those sides away). Not a stale bake: the hills are made
  at run time from the relief reading's rises (around_relief()), and the bake's files hold none of this, so nothing to
  re-bake. Fixed by the rule: TerrainFacts.land_sides_round() gives such a room the bit of each side with an open cell of
  land across it, OR'd into LAND_AT for land_fade() only (the easing, land_edge(), keeps land_cells_round()). The check
  now counts 0 of 2019 (1314 and 1315 too); its allowance of 4 unchanged. A regression in terrain_facts_smoke.
- *Room 2548's rock side 2* (Grassy Field, gap 0.68) and *Room 113164's rock side 0* (Bottom of a Ravine, 0.88): real
  bug, fixed in the band body, GDScript and C++. First bad `78d06d507` (Y.1's readings in the bake steepened the land
  across these bands). Measured with the band body's own numbers: the boulders at the gaps were either left out by the
  burial check (`clear < 0.1`: their uphill side under the ground at their reach; 2548 along 3.11, clear -0.10; 113164
  along 1.13, 0.05) or kept showing under half a unit. RoomBands.band_piece() stretches a leaning piece by what its base
  sinks under the ground's middle; the burial check reads the ground round it. Now the stretch takes the highest ground
  under its middle or at its reach (the four points the check reads), clamped at 1.6 as before: on level ground nothing
  changes, on a hillside across the band its pieces stand as high over the uphill ground as the doc meant. The same in
  native/band_body/src/body.cpp, libband_body.so rebuilt; native_bands_smoke alike (71 checks). Gaps now 0.09 and 0.00.
  This changes band pieces on sloping ground map-wide (taller by up to the 1.6 clamp, a few left-out boulders now drawn).

Closed 2026-10-25 by test: terrain_smoke (connected outdoor rooms open, per-side overrides, R2c mask, river banks, hill country comes down to the land), map tier passed on 6daf329da.

## Handoff / resume

Updated: 2026-10-15 Europe/Berlin
Commit: 2d7bebb0f (2026-10-14) and 66182812d (2026-10-15) on mume-da/reds-ground
Implemented: (2026-10-14) the fixture without the memo; R2c with a footprint covering no texel whole; GroundEdges
.on_ground(); the river corners at a room of a space left out; (2026-10-15) TerrainFacts.land_sides_round() for the hills of
rooms sized off one cell; RoomBands.band_piece()'s stretch by the highest ground round the piece, in GDScript and C++.
Validation: terrain_smoke on adra.xml: 8 ERROR lines on 961b9c1a4's tree, 0 now (rc 0, C++ band bodies as the game draws
them; GDScript bodies checked apart with MUME3D_NATIVE_BANDS=0 on the band rooms); native_bands_smoke 71 checks passed;
terrain_facts_smoke 116 checks ok (new: land_sides_round()); the branch's gate.
Next action: look at (1) the Celebrant's north bank by Landing in the Forest (21449/119475): the forest floor's colour,
not Small Flet's deck; (2) the Bruinen pocket's Base of a Cliff (7625-7627) and Tall Hill (1314, 1315): their hills come
down to the land at their open sides; (3) the rock bands of Grassy Field (2548 east) and Bottom of a Ravine (113164
west), and any band on a hillside: boulders stand clear of the uphill ground.
Blockers / unverified: nothing rendered.
