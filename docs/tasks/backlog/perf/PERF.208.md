---
id: "PERF.208"
kind: "perf"
status: "open"
priority: "P2"
area: "perf"
renamed_from: []
owner: "unassigned"
verification: {}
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

## Handoff / resume

Not started.
