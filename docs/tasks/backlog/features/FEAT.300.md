---
id: "FEAT.300"
kind: "feature"
status: "done"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FEAT.300 — Distance dial: load budget on the ThinkPad and size rules at the near value

Type: task (runs alongside FEAT.294-298, closes after them)
Area: performance/tests
Depends on: FEAT.294; closes after FEAT.295-298
Owner: unassigned
Branch / worktree: when assigned

## Goal and scope

"Many more" far away must not cost the weak machine its frame rate, and the rules that measure sizes must keep meaning
something. Spec: [distance-dial/spec.md](../../distance-dial/spec.md) (Load budget); facts:
[code-facts.md](../../distance-dial/code-facts.md) (Settings and tiers).

1. **A budget per view for dial pieces**, per quality tier (the laptop preset is the weak machine's): instances and
   triangles in view for AREA pieces, with the dial's count curve capped by tier (near tier: a lower far count). One
   table, in the dial's data file. Today's limits stay as outer limits: MapFiller caps (1500/2500/2500), cover near tier
   (12k clumps, 220 models), `PropDetail` distances, kit trees' 120-unit end.
2. **A cheap far tree.** Past the distance where a tree is a few pixels tall, draw a very simple shape (a few triangles,
   no shadow, no alpha) through the same batches: a second mesh per kind chosen by distance band, or Godot's mesh LOD if
   it already gives it. `NatureKit` is where tree meshes are chosen. Bushes have a reduced mesh already.
3. **Shadows:** far small pieces cast none (tree shadows already end at 48 units on "near").
4. **Measure, do not assume:** at the four test places, landscape view and room view, on the laptop preset: instances,
   triangles, draw calls, frame time, before the dial and after each of FEAT.294-298. The capture tool prints them
   (`tools/world_capture.gd`, `--frames`). A slower frame is a WARNING in tests, never a red (project rule).
5. **Size rules at the near value.** Tests that measure a drawn size (a closed side is at least so high; a door fits a
   figure; a way is walkable) are checked at t = 0. Find them, and make each say so, so that a far, lower hedge is not a
   false red. No test asserts a far size or a count from today's map.

## Acceptance

- One budget table; each family's count curve reads it.
- On the laptop preset at the four test places the landscape view's frame time with the whole dial on is within a stated
  margin of the frame time before the dial (state the margin after the first measurement; the user decides if it is
  acceptable).
- Every size-measuring rule test names the near value explicitly.

## Validation

- The measurement table in this ticket, per step.
- `tools/quick_gate.sh`, `tools/handover_check.sh`. A measurement on a busy machine is noted as such.

## Decisions and evidence

- The POC capped copies at 4,000 per room and still drew a mix; no load number from it is usable.
- The landscape view sees further than the steep view (more rooms and more filler in the frame): measure it by itself
  before the dial (FEAT.291's pictures give the baseline).

## Handoff / resume

Updated: 2026-11-18 CET
Commit: feat/dial-budget-300
Implemented:
- One budget table, `budget` in data/render/distance_dial.json, a row per quality tier (Game > Graphics small-prop
  detail; the Laptop preset's is near): a class's `count_far` and `most_extra` capped (never raised) and the forest band's
  `filler_extra` (was `filler.extra_cap`). Read in one place, `DistanceDial.count_far()/most_extra()/filler_extra()`
  (`tier_of()`: the numbers' `tier`, else the live tier); DialRanks, FillerRanks and MapFiller read them. Near tier:
  trees 3 (most 40 a room), undergrowth 2 (40), small stones 2 (15), filler 2500 extra ranks a mesh; normal and far keep
  today's counts (their filler caps as before).
- A cheap far tree: `FarTree` (src/runtime/rooms/far_tree.gd) gives each classic tree surface a far level of detail
  through a few of its own vertices (rings, about 50 triangles); Godot draws it where a tree stands about 12 pixels tall
  or less, for MultiMesh batches too. No vertex added (readers of the tree's arrays unchanged).
- Shadows (point 3): unchanged; tree shadows end at 48 units on "near" and the Laptop preset has none.
Measured on the ThinkPad (storage/perf-laptop-1118/LAPTOP-RUN.md, busy machine): GPU-bound at a power-limited clock
(190-300 MHz of 2100, PL1); visible primitives 3-5x those of 2026-10-29 (zoom 150: 6.85 M); in Bree 88 % of them are
the side kits' walls, trees none. The landscape/forest before-after table (point 4) is still owed: the forest room hung
on the laptop with the warm-up off and the probes see nothing with it on (tickets proposed in LAPTOP-RUN.md).
Validation: tests/distance_dial_smoke.gd (the budget only lowers), tests/far_tree_smoke.gd, tests/filler_dial_smoke.gd;
quick_gate on the head.
Next action: the before-after numbers at the four places once the probes see the world (the warm-up fix); point 5 (size
rules at t = 0) untouched.
Blockers / unverified: the look of far trees and the thinner far counts on the Laptop tier is the user's to judge.
