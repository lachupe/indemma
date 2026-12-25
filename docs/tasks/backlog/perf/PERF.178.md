---
id: "PERF.178"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "pending"}
topic_plan: "self"
fast_check: "tests/distance_dial_smoke.gd"
deep_check: "tests/filler_dial_smoke.gd and tests/graphics_settings_smoke.gd"
implementers: ["Vegetation", "e0f06ebb-e2f5-5894-a9cd-12baaa4c4a24"]
landed: "9f4fe07c0b21 2026-12-22"
landed_work: "2613c95e8008"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.178 — The detail level of dialled plants follows the size the distance dial draws them at: Godot takes a tree shrunk to 0.35 for a full-sized one and keeps up to three times too much detail
## Goal and scope

Request: the user, 2026-12-22 (relayed by the Vegetation session): "How do we handle scaling and distance - we have a
rather unique mechanic. When you zoom out, things get smaller (faster) and multiple (also to increase the effect of
faster zooming out, i guess) So, the zoom out, this faked huge distance should probably affect LOD calculation in a
different way compared to normal games, right?" and "Continue with your plan, dont get lost."
Outcome: every batch on the distance dial (the rooms' dressing, the hung crowns, the forest band and filler, the ground
cover) picks its mesh level for the size it is really drawn at. The size used is the largest any visible piece of the
batch can have until the batches are counted again, so no piece gets a coarser level than its size deserves.
Excluded: which levels a mesh has (its builder and the authored levels own that), the numbers of the dial, the side
drawer, the shadow layers of the forest band.
Depends on: none. The gain grows with authored tree levels, which are other tickets.
Constraints: Godot picks a MultiMesh's level from the node's transform and `lod_bias`; it sees neither the instances'
scale nor the shader's shrink. `DrawReach` stays the only writer of `lod_bias`; the far ring's factor (`far.bias`) keeps
working. Dial off, first person, everything at t = 0 and pieces of class OFF stay exactly as they are. The dial's shared
files are bake inputs and are not changed.

Fact and owner: new: `level.bias`, owner `src/runtime/render/draw_reach.gd:settle` (own scale x dial share x ring share).
`far.bias` keeps the ring's number.

## Acceptance

- A dialled batch's `lod_bias` is its own scale x the largest size the dial can draw one of its pieces at x the ring's
  factor, on any map and for any numbers in `data/render/distance_dial.json`.
- Until the next count no piece is drawn larger than the size its batch's level was picked for.
- With the dial off, in first person, near the figure (t = 0) and for class OFF and line pieces the value is today's.
- The figure or the zoom going back and forth over one count's border does not change a level back and forth.
- `lod_bias` is written only where it changes, and no batch is walked in a frame without a count.

## Validation

`tests/distance_dial_smoke.gd` (rooms, crowns, hold), `tests/filler_dial_smoke.gd` (forest band x ring factor, first
person, dial's levels off), `tests/cover_plan_smoke.gd` (ground cover), `tests/graphics_settings_smoke.gd` (ring factor
as before), `tests/test_fact_owners.py`, `tests/test_dial_class_forbid.py`.
Follow-up in the game: frame cost and picture at the same camera with the dial's levels on and off, rooms 8778 and
117089, at three zooms, on the laptop, Balanced and Full presets.

## Decisions and evidence

- Hedges, fences and thickets (line classes) keep factor 1: they shrink in height and thickness but keep their full
  length, so a level's error along the length is not shrunk with them.
- Landmarks, thinned props and structures are sized through their node's transform, which Godot sees already.
- A coarser level is taken only when the size has fallen by more than a tenth since the last change; a finer one at once.

## Handoff / resume

Updated: 2026-12-22
Commit: 9f4fe07c0b210ae41f38304e429d1b2978c6972b on perf/dial-lod-1222
Implemented: rooms, crowns, forest band and ground cover; `DialLevels`, `ChunkLevels`, `DrawReach.settle()`
Validation: Python checks and gdlint only (facts, dial classes, file sizes, tiers); no smoke and no gate has run
Next action: the gate, then the same-camera comparison with `--dial-levels=on|off`
Blockers / unverified: everything in the engine; the triangle numbers are calculated

## Note 2026-12-22

2026-12-22: repaired after review and merged with main, 7235ea9c105b09794b04bdbc437cbdba44e3ed35. Second fresh review: ready for its first run. Handed over for the combined gate; landing waits for the measurement of cost and gain.

## Measured on arch 2026-12-22

Full preset, Old Forest room 8778, levels on against off inside one run: GPU 15.64 to 12.15 ms at zoom 300, 14.36 to 13.75 ms at zoom 110, unchanged at zoom 40. Room 117089 (open land) and the Laptop preset: no gain beyond noise. Pictures on and off differ in under 0.04 % of pixels. Worst recount frame no worse than with levels off. Logs: <storage>/topics/vegetation-1221/dial-measure.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
