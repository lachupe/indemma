---
id: "PERF.235"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "f4f9633d-52e8-5090-b45b-3bb6686d665e"
verification: {"measurement": "Reduce preparation CPU with equal output. Report pack bytes, retained memory and time to Play separately from the concurrent 28.4\u201328.9 s phase."}
topic_plan: "docs/plan/performance-track.md"
fast_check: "minimap_source_smoke and minimap_smoke with a hidden reverse door, co-located rooms, reveal, one-way and non-unit links."
deep_check: "full output comparison on profile switch and level change, then cold and warm starts with overlapping workers."
implementers: ["01a2af9c-ef8c-7b53-ac10-5eaf4ee8c18d", "Improvement", "Performance neighbours", "f4f9633d-52e8-5090-b45b-3bb6686d665e"]
stage: "in-progress"
branch: "perf/235-minimap-land"
worktree: "mume3d-perf235"
assignment: {"session": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "name": "f4f9633d-52e8-5090-b45b-3bb6686d665e", "machine": "archalpha", "worktree": "mume3d-perf235", "branch": "perf/235-minimap-land", "started": "2026-12-28T00:44:48Z"}
---

# PERF.235 — Prepare seed-side masks and reverse dependencies for the minimap
## Goal and scope

The user, 2026-12-26, after the spatial study, “Well. Sounds promising, continue with 1 and 2 and put the rest as ticketa”.

MinimapSource prepares every permitted seed room during Loading. Compare compact seed-side masks, irregular link candidates and reverse dependencies from RoomTable and baked_rooms.gd against current preparation. Count incoming sides from every occupant of adjacent seed cells. Consider static colour inputs, water tokens and service flags where useful. Keep ADR 0469 character preload and KnownExits gating.

## Acceptance

- Keep the palette, visibility, overlay, signs, reverse edges and hidden roads live even under show_all. Reveal updates the room, neighbours and remote incoming links. No final tiles on disk.
- Reduce preparation CPU with equal output. Report pack bytes, retained memory and time to Play separately from the concurrent 28.4–28.9 s phase.

## Validation

- Fast check with minimap_source_smoke and minimap_smoke with a hidden reverse door, co-located rooms, reveal, one-way and non-unit links.
- Deeper check with full output comparison on profile switch and level change, then cold and warm starts with overlapping workers.

## Decisions and evidence

[Performance spatial audit](../../../plan/performance-track.md#spatial-indexing-audit-2026-12-26) at b067bc51a2. This is a proposal. Measure the baseline before changing data structures. Keep the simpler path if the benefit does not cover its costs.

## Handoff / resume

Filed 2026-12-26 CET for later work. No implementation or verification yet. Start by measuring the current owner on the same input as the comparison.

## Worker comparison 27 Dec

Candidate b9b6ea46b2 plus 20dd585c30 reuses live target and exit decisions in each room look. No static profile data or new pack. Full comparison probe storage/topics/crowd-native-1227/minimap/compare.gd. Independent review permits testing. Await release freeze clearance.

## Native preparation 27 Dec

User: “DO implement minimap preparation, for sure!” Proceed with a C++ batch for resolving incoming and outgoing edges from the live profile snapshot. Keep secrets and directional signs under existing rules. Compare both paths on the same profiles before changing default.

## Warm starts 2026-12-28

On main (e57fcac75c). Laptop preset on arch, before = the three script files of deb2541994. Quiet pair: 15.3 s / 10,084 MB with the change, 14.7 s / 9,704 MB before; another run with it 15.6 s / 10,096 MB. Three later runs shared the machine and say nothing on time. No gain in time to Play shown; a higher peak is possible, not proven. Clean repeat due after bake nb5-1228. No new pack. Evidence: <storage>/topics/room-data-1227/235.md
