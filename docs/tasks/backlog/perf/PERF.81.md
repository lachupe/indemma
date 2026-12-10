---
id: "PERF.81"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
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
