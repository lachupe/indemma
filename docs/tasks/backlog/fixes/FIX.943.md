---
id: "FIX.943"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.943 — Nine river FLOW pairs rise downstream in the solve's final heights: the knowledge layer's area solves and the canyons' sink and clamps undo the channel cut
## Goal and scope

The user: the river rule is "very important": "If the room has to be lower to let the river flow, it has to be lower." A room of a
river's channel never stands over the room upstream of it (a FLOW exit's lower end at or under its upper end) in the heights that
leave the solve stage.

Today nine FLOW pairs rise in the solve stage's final heights (ctx.height), in every run of the kept qHxj snapshot (12-05 121031),
the pre-grid run included (FEAT.518 probe; the bake-model storage notes PC-GRID, item 10; trace in pc-grid/res-v1/*.trace).
room_heights' own channel cut (water_rules.cut_channel) leaves all nine level or falling; a later step inside room_heights raises
the lower end again:

| upper -> lower (FLOW) | cell | rise at the end | first rises in |
|---|---|---|---|
| 7194 -> 7349 | 408, -73 | 22.52 | the knowledge layer's surface area solve (area_solve.solve_area, room_heights after the cut) |
| 7011 -> 7010 | 387, -68 | 1.78 | the area solves (1.62 after the first area, 1.78 after the second) |
| 8386 -> 18051 | 475, -62 | 1.47 | the area solves |
| 8390 -> 9091 | 478, -64 | 0.29 | the area solves |
| 1176 -> 1175 | 74, -75 | 1.57 | the canyons (landform_field.room_canyons: sink_canyons and its clamp_steps) |
| 5375 -> 5002 | 260, -77 | 0.57 | the canyons |
| 12987 -> 12989 | 319, -176 | 2.40 | the canyons |
| 16825 -> 16824 | 408, -167 | 1.09 | the canyons (its second clamp) |
| 21459 -> 21458 | 435, -165 | 1.48 | the canyons (0.1 at the sink, 1.48 after its clamp) |

Owned paths: bake/room_heights.py (the order of the cut, the area solves and the canyons), bake/area_solve.py, bake/landform_field.py,
bake/water_rules.py cut_channel.

Fact and owner: the river's fall (the channel cut, water_rules.cut_channel); look it up with tools/facts.py who before the change.

## Acceptance

- No FLOW pair rises downstream in the heights that leave the solve stage (a rule test over a bake's heights and a unit test over
  the steps that run after the cut).
- The fix lowers the room that must be lower (the user's words), never raises the upper end.

The river rule check is plain: no FLOW pair rises, no list of exceptions (a list of today's nine would be a map-state test). It is
expected red until this ticket is fixed; this record is the only place that says so. Fable's reading (12-05 review): an order fault,
the knowledge layer's area solves and the canyons' sinking run after the channel cut and undo it.

## Validation

The solve-only probe of FEAT.518 (storage/bake-model/pc-grid/probe.py) on the kept snapshot: river rule 0 rising pairs.

## Decisions and evidence

Found by FEAT.518's probe (ADR 0260 work); the pre-grid run has the same nine pairs, so the grid did not cause them.

- 2026-12-07, arch worker: the solve-stage part is an order fault, as Fable read it. room_heights cut the channel
  (water_rules.cut_channel) before the knowledge layer's area solves, the silent rooms and the canyons, and its comment said "Nothing
  below moves a room of the channel"; those three steps move channel rooms. On fix/river-cut-last the cut runs after the canyons, the
  last writer of the solve's heights; it lowers the room downstream (never raises the upper). The river report's falls,
  cut_down_last, ring and rising_in_the_solve are counted after it. Rule test: a step after the cut that raises every downstream room
  (tests/test_world_bake.py Rivers) leaves no pair rising (fails on the old order). Facts row river.falls_downstream (open).
- The FINAL floors (heights.json `rooms` floor, main 2bf649aade, nb1207f's world) still have 7 rising FLOW pairs, a different set from
  the solve's nine: 12359 -> 12354 2.72, 105839 -> 105759 1.65, 21458 -> 22428 1.41, 105848 -> 105766 0.87, 105834 -> 110927 0.78,
  11856 -> 116451 0.13, 7431 -> 7457 0.11. Writers after the solve (the story, the planes) move them; the registry row stays open until
  the final floors hold the rule too (a baked rule test then).
- Who moves them after the solve (arch worker, read on nb1207f's world): not the story. Its solve holds the water and channel rooms
  (story.py: held "water"/"held"), and its guarantees (heights.json story.guarantees) carry the seven only as `kept_step` (within 2.4
  either way); no guarantee kind says "the lower end of a FLOW exit at or under its upper end", so bake/tools/verify.py's read-back cannot
  see a river rising. Several final floors sit on the fine grid's 1/1024 steps (12359 -2.36328125, 12354 0.3603515625, 21458
  7.66796875): they are read back off the fine land after the solve, so the writer is the fine field or the planes stage. Part 2, step 1
  (done on this branch): a `flow` guarantee kind (upper over lower by at least 0) in story["guarantees"], so bake/tools/verify.py's
  read-back lists every river pair a later pass makes rise; step 2: after the bake, read that list and fix the step that writes them.

## Handoff / resume

Updated: 2026-12-07
Commit: fix/river-cut-last
Implemented: the channel cut is the solve's last writer of the channel (after area solves, silent rooms, canyons); rule test; facts row
Validation: tests/test_world_bake.py (Rivers); quick_gate
Next action: a package bake; then count the rising FLOW pairs in the solve (rising_in_the_solve) and in the final floors
Blockers / unverified: the final floors' 7 rising pairs (later writers) are not addressed here
