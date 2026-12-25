---
id: "FIX.943"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "FLOW pairs of a channel that rise downstream, before and after"}
topic_plan: "self"
fast_check: "test_water_rules"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Sonnet fixer, Bug fix tickets"]
landed: "16f4a5bfeae9 2026-12-25"
landed_work: "16f4a5bfeae9"
review: {"reviewer": "fresh Opus reviewer, 24 Dec", "day": "2026-12-24", "sha": "16f4a5bfeae9", "verdict": "land", "check": ["test_floor_guarantees.py"], "remaining": "after the bake: no channel pair rises; look at 116451|11873 and 11862|11877", "source": "storage/topics/bugfixing-1223/review-943.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "16f4a5bfeae9 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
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

## Handoff / resume

Updated: 2026-12-05 (CET)
Commit: filed on feat/pc-grid
Implemented: nothing yet (filed only)
Validation: none
Next action: put the channel cut after the area solves and the canyons (or hold the channel in both), lowering the lower end.
Blockers / unverified: whether the later stages (story, fine field, water stage) keep or undo the same rises is not measured.

## Branch review 2026-12-16

Branch origin/fix/river-cut-last (reviewed 2026-12-16): half is on main (cut_channel last: bake/land/area_solve.py:808, bake/land/room_heights.py:617). Not on main: the story guarantee kind "flow" (bake/land/story.py:814 lists only hand_face_line; tests/test_floor_guarantees.py:24 KINDS lacks it) and the test "no step after the cut leaves a river rising". Left: port about 10 lines in story.py + 2 tests onto bake/land/ (3 conflicts in the old paths), then update this handoff (it is a stale "filed only"); needs a bake only with the next batch. Worth landing.

## Slice 2026-12-16 (branch fix/943-river-flow-1216, from origin/fix/river-cut-last)

The review line above read the cut as already last; it was not: main cut the channel at the water step, before the area
solves, the silent rooms and the canyons. This branch moves `water_rules.cut_channel` in `bake/land/room_heights.py` after
the canyons (the report's `cut_down_last`, `falls_over_their_limit`, `in_a_ring_of_flow_exits` and `rising_in_the_solve`
are taken there), adds the story's `flow` guarantee (`bake/land/story.py`: every FLOW pair, upper over lower by at least
0) so the floors' read-back lists a river a later step makes rise, and the facts row `river.falls_downstream`. Tests:
tests/test_world_bake.py Rivers (no step after the cut leaves a river rising), tests/test_floor_guarantees.py (`flow`).
Next after the bake: read heights.json's `flow` guarantees in the verify report; any broken pair names the later writer
(the fine land or the planes, per the 12-07 note), a new slice of this ticket.

## State 2026-12-17 (old bugs batch 21)

Landed in 372874b0bd (2026-12-16) and in every release bake since (last a385a9b88b). The nine pairs of the ticket hold in
today's data/world/heights.json (7194 > 7349 20.58/16.95, 5375 > 5002 0.83/0.47, 8386 > 18051 8.64/8.06, the other six
level). The read-back (bake/verification/checks.py guarantee_faults) on the same heights: `flow` 993 held, 10 broken by a
later pass:
- seven a river room's FLOW exit onto a dry bank that stands over its water: 105834 > 110927 (-0.94), 105839 > 105759
  (-2.00), 105848 > 105766 (-1.23), 105885 > 105291 (-1.19) (the Anduin reach, its water at 3.545), 21458 > 22428 (-1.42,
  Raging Bend > River Bank, FOREST), 284 > 765 (-0.34, The Nan Duin > Beneath the Wooden Bridge, FIELD), 105762 > 105763
  (-0.33, The Water Eye Pond > Rocky Riverbank);
- 11856 > 116451 (-0.12, Glanduin Delta > Marsh, SHALLOW);
- 7609 > 7619 (-1.73): 7619 is a bridge deck (heights.json `fixed`, kind deck), so the read-back compares the river with
  the deck, not with its water;
- 7431 > 7457 (-0.11, Rapid Water > Below a Waterfall, MOUNTAINS): a small real rise, no fall listed.

Question for the user (slice 3): MUME's FLOW exit from a river room onto a dry bank (the current setting you ashore).
1. (recommended) The river rule covers the channel: water to water or shallows. A FLOW exit onto a dry bank or a bridge's
   deck takes no `flow` guarantee, and the bank stays at or above its water (the water stage's rule).
2. Lower every such bank under the river room it comes from (the bank floods or turns into a step down).
3. Keep the rule as it is and let the read-back list these pairs.
Left either way: 7431 > 7457 (0.11), a later pass's rise to name.

## The user's answer 2026-12-17

Asked in the Stabilize session (the three options above). The user:

> Why is it flowing onto the bank? The bank should stay high, the river should not flow upwards onto the bank, is my opinion. We should cover channel only and channel is where the river flows.

So: option 1. The `flow` guarantee covers the channel only (water to water, or shallows); a FLOW exit onto a dry bank or a
bridge deck takes none, and the bank stays high. Remaining work: narrow `guarantee_faults` to channel pairs, and name the
later pass that lifts 7431 over 7457 (0.11).

## Verification 2026-12-19: failed

The verifier's words (tools/verify_tickets.py, off-screen pictures of main):

> needs a room to check: river heights are a visible fact (nine FLOW pairs rising downstream), but no picture was taken; the note also says nothing has been done yet (filed only)

Look at: river rooms 7194->7349 and 1176->1175, side view along the flow

Pictures:

## Refresh 2026-12-22

Landed: 372874b0bd (2026-12-16) and f0273c15be. The verdict of 2026-12-19 read the old handoff ("nothing yet"). What is left stands in the user's answer of 2026-12-17: narrow `guarantee_faults` to channel pairs, and name the later pass that lifts 7431 over 7457 (0.11).

## Independent review

Reviewer: an independent reviewer (not named), 2026-12-17. Judged SHA: f0273c15be. That is the landed commit. Verdict: LAND, after two rounds with verdict FIX. The picture check of 2026-12-19 failed after it. Original: <storage>/ticket-analysis-1216/review-943.md.

## Note 2026-12-24

The user's rule of 17 December is on main (670ce80bb9): none of the ticket's nine pairs rises, 7431 over 7457 is a dry bank. Two pairs were left, Glanduin Delta into Marsh (11861 to 11862 by 0.625, 11856 to 116451 by 0.375), because a room named marsh was no channel; the branch takes it in. After the next bake: recount from the floors, look at 116451 to 11873 (walked step 0.34 becomes about 0.71) and 11862 beside 11877.

## Independent review 2026-12-24 · 16f4a5bfeae9 · fresh Opus reviewer, 24 Dec

- reviewer: fresh Opus reviewer, 24 Dec
- day: 2026-12-24
- sha: 16f4a5bfeae9
- verdict: land
- check: test_floor_guarantees.py
- remaining: after the bake: no channel pair rises; look at 116451|11873 and 11862|11877
- source: storage/topics/bugfixing-1223/review-943.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
