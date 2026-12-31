---
id: "BAKE.184"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "equal bytes against a full run; seconds and memory before and after"}
topic_plan: "self"
fast_check: "the new stale tree test and the room tiles' Python tests"
deep_check: "replay of the room tiles on a kept world, full and after one height change"
implementers: ["af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "8ca388a14009 2026-12-27"
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.184 — Room tiles: a tree's kept stamp samples the land at 5x5 points, its plants ask at their own: a small height change could keep a stale tree
## Goal and scope

Found by reading on 2026-12-23 (note below): the stamp that keeps a room tile's trees samples the land at 5x5 points, while the trees and
plants stand at points of their own. A height change between the sampled points can leave a kept tree at its old height.

Outcome: a tree or plant is kept only when the land it read is the same. Any other kept row of the room tiles that samples coarser than it reads is
cured with it (the user's rule: at the root cause, every place affected). Not in scope: making the tiles faster (BAKE.190, part 2, which waits for this).

Depends on: none.
Constraints: `docs/contracts/bake-rules.md`: a step's key holds what it really reads, no list kept by hand beside the code, one path only.
Fact and owner: none new.

## Acceptance

- A test on the made-up map changes the land only between the 5x5 points, under a tree: the old code keeps the stale tree, the new code moves it.
- An unchanged land keeps every row, and a change elsewhere in the tile redoes only the rows that read it.
- On the real map the output is the same bytes as a full run of the old code; the seconds and memory of the step before and after are named.

## Validation

- The Python tests of the touched modules, the new test among them, seen failing on the old code.
- A replay of the room tiles on a kept world, full and after one small height change, compared with a full run.

## Decisions and evidence

The notes the 2026-12-23 note names are gone from the storage. The stamp comes from bake/room_tiles/produce.py (kept_stamps) and produce.gd, room_emit.gd.

## Handoff / resume

Next action: show the fault on the made-up map.

## Note 2026-12-23

Found 2026-12-23 by the worker of BAKE.149, by reading only; not shown on a room. Notes: <storage>/bake-review-1221/checks/morning/ROOMTILES-149.md. First step: show it on the made-up map with a height change between the 5x5 points. Comes before the per-row tightening of the room tiles.

## Note 2026-12-27

perf/bake-184-1227 @ 3efcd8b43e (off 7f21d64c93): replaced DressingSite's 5x5 sampled() with land_digest() hashing the exact land.image (FORMAT_RF) + land.cuts (FORMAT_R8) quads_under window (and exact Source.SAMPLER cells) over LAND_REACH = Grid.SIZE*0.5 + TerrainPlacing.MAX_FOOTPRINT*2.0; deleted LAND_SAMPLES/sampled() and redundant face_ground sampling; kept land_digest inside dressing_site.gd so only 8t wakes. Audited all other room_tiles rows (props hashes var_to_bytes(plan), ground hashes [key, input], floor numbers compared whole) — none sample coarser than read. Red test on ec697f1a33 failed on 7 trees.full/light keeping stale trees while cold run moved them; green on 3efcd8b43e (+ cut-bit test). Real-map 8t (29,864 rooms, 70,901 families, 1 shard on vast-9950x): emit_sha identical (64546f0c9301...), max_stamp_len 64 -> 64 (+0 bytes), cold 411.6s -> 403.4s, warm 43.1s -> 50.1s (+7.0s on 1 shard), peak RSS 3012.7 -> 3005.6 MB. Rented landing gate PASSED in 76s (5/5 Godot, 12/12 Python).

## Review 2026-12-27

Hold at 3efcd8b43e: the hashed window (13.2) is smaller than the widest trees' reach (20.6), and the test does not guard it. Back with the Antigravity worker. Review: <storage>/bake-review-1221/review-184.md

## Note 2026-12-27

Review round 2 (perf/bake-184-1227 @ 706dac66bd): fixed F1-F7 from review-184.md. F1: removed fixed LAND_REACH constant, replaced with per-site land_reach() derived from DressingPlan.FOOT_SHARES, spot limits (Grid.SIZE*0.5, ForestStand, DistanceDial), and site max_crown_radius() (NatureKit, TreeHeights, TerrainPlacing.DEEP_STRETCH/MAX_FOOTPRINT, CanopyStand, FeatureDressing). F2: added room_tiles_smoke coverage for deep-forest wide tree >13.2 (pixel inside redoes and matches cold, pixel outside keeps, furthest tree footprint pixel moves tree and 1-pixel-short window misses it), 45-deg turned room, smaller cuts image, land-edge clamped room, SAMPLER source. F3: real-world kept replay on vast-9950x (measure_bake_184_f3.txt): 20,503 surfaced dressed rooms (4,933 > 13.2, max_reach 21.055 vs furthest real tree footprint 20.506 in room 106063, 0/60 wide rooms missed any footprint pixel); 1-pixel bump at (7025,2103) (dist 20.506 from 106063) woke 6 rooms / 12 families (including 106063), kept 40,994 families (99.97%), 12/12 woken == cold byte-for-byte, 0/45 nearby kept rooms stale. F4/F5: land_window() clamps cell AABB to land bounds and hashes intersecting cuts region. F6: land_digest() moved into stamp() (zero client fallback cost). F7: rented landing gate PASSED in 69s (5/5 Godot, 12/12 Python, only 8t wakes); F7 Godot smokes (active_area, dressing_rows, named_trees, tree_heights, stones_buried) 5/5 passed on vast-9950x; all 13 F7 Python modules passed on arch.

## Note 2026-12-27

Review round 3 (perf/bake-184-1227 @ 8ca388a140): implemented recorded-reach design from review-184b.md. Deleted land_reach, max_crown_radius, spot_limit, stand_tall_radius, max_foot_share; shared cell_bounds() between land_window() and land_digest(). DressingSite.of() wraps site.ground/site.heights around a plain Array[float] read_box (no RefCounted cycle) to record the actual furthest |x| or |z| read during place(). Stored as exact integer millimeters prefix ('<mm>:<digest>' or 'none:<digest>') via stamp_at()/stored_reach() to avoid float roundtrip drift. RoomEmit.dressing_family() hashes the stored reach window on warm runs, redoes on missing/unreadable reach, and places before stamping on cold/redone rows; removed redundant stamp() in DressingStore.dump(). room_tiles_smoke verifies recorded reach against spied real reads across deep_forest, light_kit, closed_wood, lone_tree, dial_extras, boulder_group (plus unreadable stamps, 45-deg turned room, smaller cuts image, land-edge clamp, SAMPLER); mutation test (reach - 0.5) fails all 6 cases and the furthest-pixel redo check. On final SHA 8ca388a140: rented landing gate PASSED in 78s (5/5 Godot, 29/29 Python, only 8t wakes); 5/5 F7 Godot smokes passed in 32s; real-map 8t (measure_bake_184_final.txt) emit_sha=64546f0c93011149e6d02f85aa34c05bbe8533049d412269c800a30c96e7bef0 (identical to main), cold 367.0s (wall 371.35s, rss 2988.8MB), warm 44.7s (wall 49.61s, 0/70901 emitted, max_stamp_len 64).

## Verification 2026-12-27: failed

The landing e741f3eda2f3 names it in a `Fixes:` trailer, but its rooms (106063) printed the same before and after the package (tools/room_changes.py show BAKE.184): an unchanged room cannot pass, so it is open again.

## Audit 2026-12-30

Done by 8ca388a140: the stamp hashes the exact window that was read. <storage>/bake-improve-1230/audit/E.md

## Closing reason 2026-12-31

On main: 8ca388a140.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
