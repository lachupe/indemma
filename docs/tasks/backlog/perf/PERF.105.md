---
id: "PERF.105"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Visibility, edit fallback and per-item detail survive batching.", "visual": "Rendered walls and decorative props match at near and far distances."}
topic_plan: "docs/plan/room-build-track.md"
fast_check: "Compare baked and live kit batches and check repeated decorative geometry, picking, bounds and reach."
deep_check: "Compare room nodes and draw calls on the Halls loop and time arrival in Bree with the new pack."
implementers: ["01a27600-f831-7392-80c3-94078c569be0", "31406a2e-7fe1-4496-9608-1f40045aaa57", "coordinator-85f0ef5cd1ff"]
landed: "796826e35863 2026-12-16"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.105 — Repeated props drawn as one batch per kind and room (torches, lanterns, columns, clutter)
## Goal and scope

Every prop is its own node tree. Repeated kinds in a room (torches, lanterns, columns, clutter) become one MultiMesh batch per kind and room, cheaper to make and to draw.

Track: docs/plan/room-build-track.md (order, recipe, the bake split rule). Measured in PERF.100.

Fact and owner: none (performance only; where props stand keeps its owner, MapProps)

## Acceptance

- Node count of a dressed room down; the same look.
- Picking, fade and detail thinning still work per prop.

- Preassemble repeated wall instances per tile, edge, model and tint. The selected
  batch must respect discovery, shell ownership, live changes and current fade planes.
- Share immutable decorative components while keeping per-prop picking, visibility,
  reach and live replacement. A hidden or moved item cannot change its neighbour.
- Regenerate changed assembly inputs through the existing side index store. Verify
  that unrelated local frames keep their pieces. Kit poses have one writer, the bake: a tile with
  kit pieces and no baked batch is refused with a rebake message (review 2026-12-16, F1).

## Validation

Capture rooms: local:117089

Halls loop node counts, gpu profile, the props and dial smoke tests.

## Decisions and evidence

The user, 2026-12-12: "write down the plan, performance track. Pass it to the laptop to implement, one by one, in alignment with bake split, after the split is finished." Evidence: PERF.100's measurements, <storage>/perf/quick/2026-12-12-perf100-halls-*.

## Handoff / resume

On 2026-12-16 the user approved preassembled static mesh batches for repeated
walls and decorative props while retaining individual nodes for interaction,
discovery and live editing. Continue the assembly work from PERF.117. Measure
physical instance buffers and props separately. Cross-holder batching stays
open where distance and visibility remain per item.

### Static batches, 2026-12-16

The user required “Follow the bake rules. use store, change detection, per-edit
optimizations”. The first header experiment was discarded. Under 7s the Python
side_batches store pieces are keyed by frame, storey and tile. Their inputs are
tile-local membership, dimensions and packed pose fields. A colour renumbering
that leaves the group intact does not invalidate transforms. The exporter appends
a binary KTB1 table to the existing records. No extra intermediate file or header
field. It writes the tile count, cumulative byte ends and per-group instance
counts and local indices as little-endian u32 values. Each group's 3D MultiMesh
buffer follows its indices, twelve little-endian floats per placement.
The runtime selects visible members before attachment. A partial batch or an
older pack uses live preparation. Keep the existing per-item holder for edits.
The procedural shelf, bench and chessboard share immutable batches of equal
boxes and retain component detail sizes. Other holders remain independent.

The SQLite test checks local edits, model dimensions, changed grouping, a warm
rerun and deletion against complete assembly. A headless comparison of all
132,110 kit instances in 4,259 tiles found no group or material mismatch.
Preparation took 395 ms compared with 622 ms for the full scan. Three reads
each gave medians of 321 and 298 ms. The column cost 7.34 MB before compression.
The three procedural props retained bounds, with 15, 2 and 15 mesh children
respectively, down from 47, 5 and 46. Some first builds cost more. See
`<storage>/perf/batch-1216/RESULTS.md`. Rendered Halls and Bree, broader room
batching and fresh review remain open. No conclusion on the cold driver stall.

### Slice 2, review fixes, 2026-12-16

Independent review (Opus, `<storage>/reviews/perf105-review.md`): LAND, two should-fix.
F1, the kit pose decided in the bake and again in the game, drifting walls when a tile
switched path: the game's pose maths is deleted. SideKitDraw.unpack() copies the shown
rows of each baked batch, so discovery and shell selections use the bake's poses; a tile
with kit pieces and no batch, or a piece with no baked pose, pushes a rebake error and
draws none. The landing gate runs after the package's bake, so it sees the new column.
F2, no test tied the bake's pose to Godot's: tests/test_kit_batches.py checks turned
pieces with and without model depth against Basis(UP, yaw) times the scale (a mirrored
yaw fails it); side_draw_smoke writes the column from Godot's Basis and checks every
drawn pose, a partly hidden batch and the fade line count. Open nits for a follow-up:
the shared prop mesh cache keyed by a label (object_view.gd), and props_smoke's size
check true by construction.

## Independent review

Reviewer: a read-only Claude subagent, 2026-12-16. Judged SHA: e032032e2c. That is older than what landed: the landed commit 796826e358 was made on top of it. Verdict: LAND, two points to fix. Original: <storage>/reviews/perf105-review.md.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
