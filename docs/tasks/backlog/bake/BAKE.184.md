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
