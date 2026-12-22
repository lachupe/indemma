# 0523 — Step 7 lays the land no second time: ledges stand on the cliff, not in the land
Status: accepted
Date: 2026-12-22   Decided by: the user
Tags: bake, land, ways   Tickets: PERF.177, FIX.1305

## Evidence
> And I guess I agree - get rid of it. (the user, 2026-12-22, asked whether step 7's second pass over the land may go)

## Context
Step 5 lays the land. Step 7 laid it a second time to cut 117 ledge courses into it. The last stage of that same pass (planes and faces) writes the
land again over the cuts, so the shipped world holds 6 ledges and 110 ladders, with the pass and without it. Against step 5's land 109 of 52,626,176
points differ, by at most 0.36 units. The pass costs about 340 s in every bake. Cutting once more on the final land was tried and looked worse
(FIX.1305, history of FIX.533).

## Decision
- The land is laid once, in step 5. No later step lays it again, and none cuts a way into it.
- A ledge is rock of its own that stands out from the cliff face (FIX.1305), never a notch in the land.
- What the pass gave besides the land comes from a small step without a land grid: the edges whose answer step 6e decides (493 on 2026-12-21), the
  rows of the side plan that follow from them (28), and `ledges.json` for as long as something reads it.

## Why
A cut in the land lives only until the next stage that writes the land. A piece of its own cannot be written over. The time is the second reason.

## Consequences
- FIX.1305 lands its rock ledges first. The notch, step 6w's `ledge_course` pieces and the second pass then go in one branch (PERF.177).
- The checks of the land can run as soon as the small step is done, before the sides, the caves and the ways.
- 109 land points move by at most 0.36 units, once.

## Sources
`<storage>/bake-review-1221/steps/7.md`, FIX.1305, PERF.177.
