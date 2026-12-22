---
id: "FEAT.87"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.87"
owner: "unassigned"
closed: "2026-10-29"
---

# FEAT.87 — Mountain shape: one mountain field in the bake (POC integrated, release bake)
## Goal and scope

The mountain-shape POC (branch poc/mountain-shape, 3a0b2ca11, session mume-00; the user approved it for the
release bake on 2026-10-22) on main's bake (B5-B7). One field, `bake/mountain.py` MountainField, made once by
the fine stage: a mountain share per point (height over the local valley floor, and the rooms' terrain round it),
ridged multifractal relief, a concave profile, flow gullies and a thermal pass, faded within about a cell of the
rooms. Every reader of the land's detail takes its mountains from it: land_with_detail(), the surface's window_B and
plates, the blade passes (BLADE_EXTRA), the planes stage's unknife (KNIFE_EXTRA, now in
bake/planes_region.py's style step); height.bin carries it to the far land (world.json
height.detail_baked; WorldSurface.bind sets the shader's detail to 0). The surface textures are FEAT.86's.

## Acceptance

- The merge bakes exactly as the POC tip on the frozen inputs (B7's speedups change nothing).
- A release bake with bake/release.sh (FIX.217's order) carrying it and FIX.249 (max_stretch 2); the grid in
  the store; the height field's contract holds (plates and floors exact).
- The user walks the mountains (below) and keeps or tunes it.

## Validation

- Equality: `bake/baseline.sh run full` (inputs a750b4e3) on 3a0b2ca11 and on the merge 6a152d30a,
  `bake/compare.py`: EQUAL, 25 files (13 bin, 12 json). Wall 738 s (POC, with main's checks running beside
  it) and 486 s (merge).
- Release bake (2026-10-22): world pack world-b93c5aa2, grid height_fine 4f6e81d9 (sha256 4f6e81d95730...),
  store commit 6a6f49316dd3. Steps: found pass 1 35 s (no change), reading facts 5 s, settle 10 s, census 13 s,
  world bake 493 s, verify 1 s, found pass 2 34 s (found.json's land layer hash only), store push 22 s.
- On the bake (tests/run_all.sh, --no-cache): height_invariants, found_fresh, found_equivalence, ways_ends, stairs,
  under_bridge, water_depth, elevation_frames, placement_contract, terrain, horizon, floors: 12 of 12 green, as on
  main's bake (1e1d0f58a). height_invariants: plates off 0 of 18698, floors off 0 of 20072, ring off 32 of 18454
  (main 32), audit misty 62 (24 unsaid) / redhorn 22 (18 unsaid) (main 66 (25) / 23 (19)). There is no
  world_surface_smoke; horizon_smoke and floors_smoke stand in for the far land.

## Decisions and evidence

- 2026-10-22, the user: integrate the POC and make the release bake.
- The POC's gate showed 631 stand rings off (main 25-32): not real. The real bake has 32, main's count; the POC
  measured a trial height.bin (MUME_WORLD_FINE) against the checkout's data/world, whose plates and floors came from
  another bake.
- Grid against main's (ed9eac7a): 5.2 % of the points moved more than 0.5 units, 2.6 % more than 5, at most 56;
  mostly lower (gullies; mean -6.3 where moved); the highest point 318 (was 291). Most changed, per 12-cell block:
  the Misty Mountains round the High Pass (x 420-467, y -75..-48: Misty Mountains, Mountain Peak, Trail through the
  Mountains, Broken Trail, the mines under it), the ravine of the Bruinen (x 360-371), and roomless ranges (x
  492-503 and 660-671 near the box's north, x 396-419 further south) the far land shows.
- bake/release.sh now passes --arda (the inputs beside the main checkout, as baseline.sh finds them): from a
  worktree bake.json's default_root missed them.
- 2026-10-22, round 2 (branch terrain/mountain-shape-r2; the user: the land beside the rooms still reads as round
  "prominent hills"): the field's clearance is what is walked, not whole rects + 1.3 cells: the rooms' stand areas (R0 by
  class), the corridors along their compass exits and the ways into the spaces (portal and instance footprints and fronts,
  entrance_clearance(); this also clears the five portal doors entrances_smoke found under the land on world-b93c5aa2).
  Share thresholds lowered (SHARE_ABOVE 16..52, AREA_ABOVE 1..6), the land beside mountain rooms is mountain country
  (AREA_NEAR); low rises take crags standing up as tors (KNOLL_*) instead of the big ridges. One source of broken rock,
  mountain.crags(): the field, the planes stage's natural side-fact walls (WALL_ROCK) and its word-rock masses
  (ROCK_MASS). The planes stage's base carries the field (tilt prior on the plain base; edges-back less the field).
  Option `world_bake.py --mountain-cliffs` (default off, the user to choose): beside a mountain room over the land round it,
  off its rect and the corridors, the land falls away as rock (FALL_*). Trial bakes on the frozen inputs 074b69da, loaded
  with MUME_WORLD_FINE; captures in storage/tmp/mountain-r2/{before,after,after-cliffs}. The misty-close haystacks are
  only a little broken: they are the planes stage's raised plates of the INDOORS "Impassable Mountain" rooms (their
  planes 15-20 over the floors round them) with the membrane round them; open.
- 2026-10-22, round 2's release bake (branch terrain/mountain-r2-bake, main merged): world-82f5c46f, grid fcd149f8
  (store commit 5fdc4ed3), default options (--mountain-cliffs off), bake/release.sh --run (the store push redone
  with --keep-store: the old storage/images/elven/walls/pillar.* differ, unrelated). entrances_smoke passes: 4 doors under
  the land, the ratchet's 4 (9 on world-b93c5aa2). Against world-b93c5aa2's grid (4f6e81d9): 5.4 % of the points moved
  more than 0.5 units, 1.0 % more than 5, at most 33, mostly lower (mean -1.7 where moved); the highest point 319 (was
  318). Most changed among the rooms, per 12-cell block: the High Pass round Dangerous Cliff / Deep in the Mountains
  (x 420-431, y -70..-59) and the ridge east of it (x 444-455, y -70..-35: On the Ridge, Gap in the Mountain, Atop a
  Peak), the Misty Mountains by the Sirannon's tributary (x 348-359, y -178..-167), the Dunland hills over the
  Mountaingate (x 324-359, y -238..-203), the Mirrormere side (x 384-407, y -154..-143); roomless land most of all.

- 2026-10-22, round 3 (branch terrain/mountain-r3; the user: "I think with cliff option, Yes, fix bugs with haystack and buried
  doors"). (1) The cliffs are always on: world_bake.py --mountain-cliffs is gone, the fall is the one path (release.sh's bake carries
  it). (2) The portals' doors: bake/doors.py, the one place a door stands (doors_of(), door_point(); the surface's niche, the planes
  opening and the mountains' clearance read it) and one rule: each door's threshold (6.5 units in, 5 out, 5.5 along, a wandering eased
  edge) lies at its room's floor within 0.5 (hold()), never on another room's core nor the room's own stand ring, the room's core only
  let down, water never raised, the nearer door winning where two meet; the last step that writes the land (write stage, the planes
  stage's join); world.json `doors`, read back by --verify (faults()); the rooms' planes are level toward their doors
  (tools/room_planes.py). Round 2's clearance removed only the mountains' relief: the land over the fronts was the room's own plane
  tilting up to its door (8227 +1.5), the band of the room beside a half-cell rect (16346), a footprint under the floor of a LEVEL tower
  (14278); the soft niche and opening let later passes re-raise it. 6923's two doors belong to a room on storey -1 stacked under 5926:
  its model stands at 1.99 under 5926's land by the layout, no land rule reaches it (the test reads the storey-0 land for it).
  (3) The haystacks were the planes stage's side-fact walls ("up 16" from 13673, 13674, 13670, 119694, 13676) onto free and deathtrap
  cells (119692, 120220, 119695, 119696 have no plate), held level and cut by round cones (SIDE_CONE) round the rooms beside, then rounded
  by the membrane. A natural wall going up is now a rock mass: knolls on its top (ROCK_KNOLL), its back and its sides toward the rooms
  falling away as rock (ROCK_FALL) along a wandering foot (ROCK_EDGE), and after the solve the mountains' crags on it and its flanks
  (mountain.rock_crags(), local_rise(); ROCK_CRAGS replaces WALL_ROCK).
  Trial bakes on the frozen inputs 944a2823 (before: bake/baseline.sh's ref-full-944a2823, main's code; after: the branch), in
  storage/tmp/mountain-r3/bake-{before,after4}: wall 504 s / 542 s; --verify ok (the doors: 0 of 332 off); height_invariants plates 0 / 0,
  floors 0 / 0, ring 16 / 17, audit misty 63 (25) / 64 (25), redhorn 23 (18) / 21 (17); entrances_smoke buried 4 / 2 (6923's two);
  blades 122 / 149, line_faces 6501 / 6517, grid_walked_cliffs 136 / 149, cones 12 / 23, fins 254 / 278 (the new blades and cones lie on
  the rock masses and the cliffs' falls, a third beside doors); corridor grades p90/p99/max mountains 0.381/0.791/1.653 ->
  0.391/0.820/1.653, hills unchanged; ways_ends fails on the after bake: its float check measures stones only where a sampled up/down way
  is a "path", and the sample's one path (14739 up to 14958) is "steps" now (its grade over 0.45 by a hair); the other 9 smokes pass.
  Captures in storage/tmp/mountain-r3/{before,after}.

## Handoff / resume

Updated: 2026-10-22 (Europe)
Commit: branch terrain/mountain-r3 (round 3; round 2's release bake: terrain/mountain-r2-bake)
Implemented: round 3 (cliffs always, bake/doors.py, rock masses for the natural walls) on the code; NOT baked into data/world
Validation: above (round 3); tools/quick_gate.sh on the branch
Next action: the coordinator's release bake with round 3; tests/ways_ends_smoke.gd's float check needs a sample with a path (or a
looser seen_pieces), tests/entrances_smoke.gd's limit can go to 2 (0 needs the layout or the test to treat 6923, storey -1)
Blockers / unverified: the look in the client beyond the captures; the misty peaks are rock, the middle one a tall cone
Proposed TODO / changelog text: Mountains round 3: cliffs on, no portal door under the land (bake/doors.py), rock masses instead of
haystacks.
Triage 2026-10-29 (plan-2026-10-29/TRIAGE.md §1): done; the mountain field landed as the height field
