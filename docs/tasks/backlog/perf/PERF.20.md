---
id: "PERF.20"
kind: "perf"
status: "open"
priority: "P2"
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

## Handoff / resume

Updated: 2026-11-21
Commit: ticket only
Implemented: nothing yet
Validation: none
Next action: refine, then measure with the tour
Blockers / unverified: the tour (PERF.1)

## Later findings (2026-11-27, Godot features study)

Bree play view: 2,579 room prop nodes, one per piece, many repeated (flowers 30, lamps 20, key racks 48, hearth parts 54,
tables 26, shelves 45); `map_props.gd` keeps nodes for tooltip picking, the editor's moving and AfloatBob.
docs/perf/godot-features-study-2026-11-27.md section 5.
