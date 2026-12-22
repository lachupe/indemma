---
id: "PERF.81"
kind: "perf"
status: "done"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
closed: "2026-12-17"
---

# PERF.81 — The game's baked-layout read takes 5.9 GB and 39 s (layout.var decoded as a tagged tree): every app map test ends at 9-10 GB
## Goal and scope

The game's start reads the baked layout (BakedMapLoad's "layout" stage: BakedLayout.read() and fill(), BakedRooms, BakedEdges) in a
fraction of today's memory and time. Measured 2026-12-09 on the test machine, tree 31576c6f13, a headless app test
(horizon_smoke alone, INDEMMA_MEM_LEDGER=1): the stage takes the process from 2.2 GB to 8.1 GB resident (+3.8 GB static,
+75,000 objects) and 39 s. The file is 18 MB (data/world/layout.var). Owned paths: src/shared/map/baked_layout.gd,
src/shared/map/world_pack.gd, src/runtime/app/baked_map_load.gd, the bake's writer of layout.var.

It is the game's start too, and it is why a shared map runner reached 15.6 GB that night: every app map test ends at
9-10 GB, the freed tree stays in the heap, the second test stands on top of it. Found while working PERF.58 / PERF.59.

Fact and owner: none new (how a baked file is read, not what it says).

## Acceptance

- The "layout" stage of the load adds under 1.5 GB resident and under 5 s on the test machine.
- The layout the game holds after the load is the same (LayoutPipeline.fingerprint of a fixture before and after).

## Validation

INDEMMA_MEM_LEDGER=1 on one app map test before and after (the `load.layout` line); baked_layout_smoke; quick gate.

## Decisions and evidence

- The user, 2026-12-10, on the coordinator's proposal "Proposal: one memory track, PERF.81 + PERF.84 + PERF.2 together, on one Opus
  worker, about 1–1.5 days. 1. Measure where the 5.9 GB sits. 2. Read the layout by key. 3. Give the laptop preset its own cache limit,
  sized from the RAM left over. 4. Prove "no swap" with a laptop tour.": "Mmmm, ok, do it". Earlier: "what about a perf ticket to
  peoperly size the room cache and avoid swapping out? This helped a lot back when i manually turned it on."

Ledger of 2026-12-09 (rss MB / static MB): load.map 1374 / 996, load.overlay 1758 / 1294, load.land 2227 / 1645,
load.layout 8087 / 5438, load.ground 8087 / 5444, load.edges 8087 / 5485, load.commit 8153 / 5656, test.end 9119 / 7084
(peak 9566). Before the bake package a whole world was about 5.3 GB (the report of 2026-12-06).

To check first: BakedLayout.encode() writes every int, StringName and vector as a tagged Dictionary, so the decoded
tree is one Dictionary per value before fill() turns it into the holders; whether the tree, the holders or BakedRooms'
and BakedEdges' tables (WorldPack.cached() keeps them for the process) hold the 3.8 GB static is not measured.

## Handoff / resume

Updated: 2026-12-09
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: a ledger line after BakedLayout.read(), after fill(), after BakedRooms and after BakedEdges
Blockers / unverified: which of the four holds the memory

### Slice 1 (memory track, branch perf/81-layout-by-key, 2026-12-10): measured, the 5.9 GB is gone

Measured on main 911e777be6 (test machine; `<storage>/perf/memory-1210/NOTES.md`, layout_ledger.gd, before.log): the 5.9 GB and 39 s
were the tagged-tree layout.var and the whole rooms.var / edges.var decode, both removed before this branch by PERF.83 (rows on
demand) and FEAT.586 slice 1c (the layout as a row file over WorldRows). The layout stage now, one headless Godot: row file open
+82 MB static, frames +66, story +52 (heights.json a second time), places +23, doors +16, the rest ~37, BakedRooms +43, BakedEdges
+61; about 2.3 s, +404 MB rss. horizon_smoke with INDEMMA_MEM_LEDGER=1: load.layout 2615 rss / 2034 static (+437 MB rss over
load.land, 2.1 s), test.end 4096 (was 9119, peak 9566). Acceptance (under 1.5 GB and 5 s) holds. On this branch (story read once,
PERF.84 slice 1): load.layout 2544 / 1983, the stage +366 MB rss, 1.9 s. horizon_smoke is red on main with and without the
branch (FIX.22: "the land draws the rooms of level 0", land false): not this ticket's.
Next action: the coordinator closes it with PERF.83 / FEAT.586's landings as the fix, or keeps it for the layout's per-key reader
(PERF.84).

## Closed (2026-12-17)

Acceptance met in landed code, per the ticket's own Slice 1 measurement (not re-measured in this audit): the 5.9 GB / 39 s tagged-tree read was removed by PERF.83 (rows on demand, done) and FEAT.586 slice 1b/1c (the layout as a row file, `11414a461e`); on perf/81-layout-by-key (merged `08b2228942`, memory track `7f325ba7c4`) `load.layout` is +366 to +437 MB rss and 1.9 to 2.1 s, under the 1.5 GB / 5 s bar; test.end 4096 MB (was 9119). The same-layout check is covered by `tests/baked_layout_smoke.gd` (LayoutPipeline.fingerprint_lines before vs after a round trip), present on main. Remaining per-key work is PERF.84; heap retention is PERF.2.
