---
id: "PERF.20"
kind: "perf"
status: "open"
priority: "P1"
area: "perf"
renamed_from: []
owner: "unassigned"
---

# PERF.20 — fewer scene nodes: static pieces as multi-copy meshes or rendering-server instances, nodes only where something is used
Depends on: PERF.1 (the load test tour)
## Goal and scope

Godot pays per node: each MeshInstance3D is a node in the tree (processed, notified, freed one by one) and its own
draw. Today: MeshInstance3D.new() at 202 places in 95 files, MultiMeshInstance3D at 24, RenderingServer instances at
none. Examples (Bree census, 2026-11-20): the thicket is already right, 1,723 bushes in 121 MultiMesh nodes; the town
wall piece wall_Mesh_0 is 992 copies in 749 separate nodes; 964 single mesh nodes of props and code-made pieces.
Change: per room or patch, every piece kind that repeats becomes one MultiMesh; static pieces nobody points at drawn as
rendering-server instances without a node (RenderingServer.instance_create); nodes kept only where something needs
one (tooltips, picking, doors, animation, the editor's selection), or picking answered from the room's data.

## Acceptance

- Node count and draw calls per tour view down (Bree first); the CPU's frame time and the add/free time of a room with them.
- Tooltips, picking and the editor still work on what they did.

## Validation

The load test tour (PERF.1) before and after, on the ThinkPad and on arch; the numbers in this ticket; quick gate.

## Decisions and evidence

The user, 2026-11-21: nodes and static merged geometry were among the first questions asked about the engine. Pairs with PERF.16 (batching), which this takes further.
Filed 2026-11-21 from what large engines do that the first PERF list missed.


### Laptop run 2026-12-17 (evidence)

The user, 2026-12-17, about this laptop run: "Basically it was lagging a lot, still. Took some 10-20 seconds untol every detail loaded. Froze quite a bit".
Report: storage/perf/laptop-run-2026-12-17-2123.md (laptop, main 65f370d5d1, Godot 4.7.2, Intel ARL iGPU, render scale 0.7, BALANCED power mode, ~10 fps, GPU-bound: gpu p50 88 ms, frame p50 98 / p99 639).
on the laptop draw is the largest owner: 19.4 s over 449 sampled frames (avg 48 ms), frame p50 98 ms with gpu p50 88 ms at render scale 0.7; 1909 models and 5405 nodes added in frame 0. Node and draw-call count is the lever for the iGPU.

## Handoff / resume

Updated: 2026-12-10
Commit: perf/far-ring (PERF.43's branch)
Implemented: the grid guides: four hidden MeshInstance3D a room became one MultiMesh under the window made while the
grid is on (WindowGuides; RoomExits.build_guide() and MapRoomView.guides deleted). Props stay nodes.
Validation: Python only so far; tests/far_ring_smoke.gd check_grid() owed on the test machine
Next action: props only on the builder probe's number (design `<storage>/perf/hlod-1210/DESIGN.md` section 9: the
room_props share of a room's build and nodes; under a quarter of the build and a tenth of the nodes closes the props
half)
Blockers / unverified: the tour (PERF.1)

## Later findings (2026-11-27, Godot features study)

Bree play view: 2,579 room prop nodes, one per piece, many repeated (flowers 30, lamps 20, key racks 48, hearth parts 54,
tables 26, shelves 45); `map_props.gd` keeps nodes for tooltip picking, the editor's moving and AfloatBob.
docs/perf/godot-features-study-2026-11-27.md section 5.

### 2026-12-04: slice of PERF.50 (blocked frame time under 15 ms)

Part of PERF.50 (one frame budget, a long-frame breaker, a ratchet); the C++ client engine is on hold, so this is the route. Priority raised to P1. 
The user, 2026-12-04 ~19:50: "About the C++ engine, lets no push this right now. Points: * transcript stays an issue * keybinds are ugly * networking is in c++ already, client directly should not have any issues, i guess? * engine in C++ will requre a rewrite in case we manage to go web, right? webassembly wont work, right? So, we got to focus on frame time, async processing and similar things. Frame time may be high, but blocked frame time must be below 15ms or so. If we will not manage to get that - then we need C++ engine etc. Write everything down in tickets (update PERF tickets), align with laptop and second agent on arch. Push for stabilization, but we shall place this topic higher on priority list." Earlier: "Player keypresses MUST be processed instantly."

## Carried over from PERF.16 (2026-12-21)

Census: side kits 1,702 MultiMesh nodes for 2,092 pieces, 1.2 a batch, every one a shadow caster; room props 2,579 nodes for 2,579 pieces; draws 713 at play zoom, 3,478 at zoom 150. First step: batch the side kits per tile part, mesh and look, with the edge's fade per instance in INSTANCE_CUSTOM (check against FEAT.655 first: side kits may already be chunk rows).
