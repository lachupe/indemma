---
id: "PERF.321"
kind: "perf"
status: "open"
priority: "P3"
area: "perf"
renamed_from: []
owner: "Performance tickets"
verification: {"scenario": "No furniture step over 12 ms in the named rooms"}
topic_plan: "self"
fast_check: "hung_rock_smoke, props_placed_smoke"
deep_check: "landing gate and the piece probe"
implementers: ["Performance tickets", "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"]
stage: "in-progress"
branch: "perf/321-furniture-seats-1231"
worktree: "mume3d-furniture-seats"
assignment: {"session": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb", "name": "Performance tickets", "machine": "archalpha", "worktree": "mume3d-furniture-seats", "branch": "perf/321-furniture-seats-1231", "started": "2026-12-31T11:01:07Z"}
---

# PERF.321 — Single furniture steps that still take longer than 12 ms
## Goal and scope

Request: found by the Performance session while building PERF.102, 31 December 2026; no request of the user beyond the 15 ms limit for one piece of work in a frame.
Outcome: no single step of laying a room's furniture takes longer than FrameBudget.SLICE_CAP_USEC (12 ms) in a warm game.
Depends on: PERF.102 on main. First loads of a model belong to the prop warming, not here.
Constraints: the same furniture in the same places.

Fact and owner: none (performance only)

## Acceptance

- The rooms below lay their furniture without a step over 12 ms, first loads left out.
- tools/room_fingerprint.gd prints the same for the sample of PERF.102.

## Validation

The piece probe of PERF.102 before and after, props_smoke, props_placed_smoke, hung_rock_smoke.

## Decisions and evidence

Headless on the rented machine, after PERF.102 (storage/topics/props-steps-1231/pieces-final.log; the machine was shared, so single high numbers are to be measured again):

- 9268: 72 ms. HungOnRock._beside tries up to 40 seats for one torch.
- 17648 and 20: 59 to 63 ms. The torch search walks 4,650 to 6,643 floor places in a room that has a wall.
- 119449 (69), 728 (65), 71 (60), 37818 (58), 2727 (57, in the ordering step): cause not traced.
- 149 steps over the whole sample of about 8,300 rooms exceed 12 ms, first loads among them.

## Handoff / resume

Next action: make the seat walk and the torch search able to stop and go on, then measure the rest again.
Blockers / unverified: PERF.102 has to land first.

## Note 2026-12-31

The piece probe repeated on the same code (pieces-repeat.log): rooms 278 and 696 (137 and 180 ms before) and 102 (64) are gone or at 18 to 29 ms, so those were the machine's load. Slow in both runs, over 30 ms: 9268, 728, 2727, 71, 37818, 17648, 119449, 20, 112063, 118598, 416, 668, 72, 9247. Over 15 ms in both runs: 66 rooms.

## Note 2026-12-31

Handed over 2026-12-31: perf/321-furniture-seats-1231 @ 1e37c2a88784f78d734a5730075b68947842ec0d, contains perf/102-props-steps-1231 and lands after it. Longest warm step on arch, base to tip: 9268 104-117 to 7.8 ms, 17648 107-110 to 7.7, 20 91-151 to 5.8, 37818 94-96 to 4.7, 2727 6.4 to 5.7, 9247 1.2 to 0.8, 112063 10.2 to 5.8. Prints 1116 of 1116 equal, whole and in steps, both sides made on arch at af99497add. Rooms 119449, 728, 71, 118598, 416, 668, 72 were first loads of a model. Review ACCEPT WITH FIXES (fixed), gate PASSED on af99497add. Merged code 20 of 22 modules: props_smoke as on main; architecture_smoke from the bake branch's stair_pocket.gd, repaired there by 446232704f. Prints from different machines do not compare (graphics settings).
