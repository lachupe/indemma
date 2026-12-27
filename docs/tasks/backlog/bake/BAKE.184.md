---
id: "BAKE.184"
kind: "bake"
status: "open"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "equal bytes against a full run; seconds and memory before and after"}
topic_plan: "self"
fast_check: "the new stale tree test and the room tiles' Python tests"
deep_check: "replay of the room tiles on a kept world, full and after one height change"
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
