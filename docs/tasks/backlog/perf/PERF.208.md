---
id: "PERF.208"
kind: "perf"
status: "done"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# PERF.208 — The words and held sizes are worked out again in every settled frame (explorer.dial)
## Goal and scope

Request: the user, 2026-12-22: "I am more interested in runtime speed, ram usually is ok". Split from PERF.206, whose second acceptance line this is.
Outcome: a settled frame does not work out words, held sizes and rank counts again while their inputs stand still.
Depends on: none.
Constraints: `frame()` and `dial_frame()` are skipped together or not at all. Mark dirty where the inputs are written, not by a camera key: the words rescale after `declutter`, so a camera key freezes the layout of the frame before (PERF.206, "Design after review", item 2, lists the inputs; item 3 the rank counts).

Fact and owner: none found for dial_follow.gd.

## Acceptance

- In a settled view with unchanged inputs, the words, held sizes and rank counts are not worked out again.
- After the camera stops, the words end where a full pass puts them, and the same words and sizes are drawn as before.

## Validation

First a smoke that counts the standing work of a settled view, red on the old behaviour. Then the settled `explorer.dial` of a drawn run at 8778 and 6321, before and after.

## Decisions and evidence

Drawn run of 2026-12-22 (PERF.206): explorer.dial 0.9 to 2.3 ms in every settled frame, the largest scope left; declutter 0.25 to 1.2 ms, hold_thinned 0.16 ms.

## Open points

- Mounted riders (review of 2026-12-23, F3; not proved): a rider's place is set every frame from the mount's animated bone (body_saddle.gd), and the figure's place is compared exactly, so while mounted the words and held sizes may be worked out in every frame as before. Measure a mounted stand in the drawn run; if it moves, a follow-up ticket. No rounding of the key without a decision.

## Handoff / resume

Built on perf/208-dial-dirty-1223 @ 9276a8129a (pushed, not handed over): words are laid and held sizes worked out only when an input changes; the review's F1 (small-prop detail) and F2 (hidden plate that stopped processing) are fixed. Smoke tests/dial_settled_smoke.gd: red on the old code, on a camera-key-only design and without the landmark sizing. Rank counts were already skipped in a settled view; per-room counting in DialRanks.keep() is not built. Not verified: the settled explorer.dial of a drawn run at 8778 and 6321, before and after.

## Note 2026-12-23

Landed: 9276a8129a is on main through the merge 40d1367f30 (2026-12-23 18:32). Still open: the ms saved in a drawn run, whether the skip really happens in play, and mounted riders. To be measured together with PERF.212.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
