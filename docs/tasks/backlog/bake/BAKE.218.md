---
id: "BAKE.218"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "closed_side_banks in step 5's clock at most 5 s with equal output"}
topic_plan: "self"
fast_check: "tests/test_water_bake.py"
deep_check: "old and new bank pass on the shipped land, equal bytes"
implementers: ["Bake", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "78840840274d 2026-12-27"
landed_work: "78840840274d"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.218 — Step 5: the closed sides' banks take 27 to 33 seconds since FIX.1773, 3 before
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the lap `closed_side_banks` of step 5, 2.6 to 5.9 s in the bakes of 12-25 and 12-26 02:14, took 27.1 and 32.8 s in the bakes of
12-26 13:50 and 15:10. It goes back to about its old time with the same output. No other lap of the join changes.
Cause: FIX.1773's `bank_ways.open_ways()` went through every room of the map for each of the 1,134 closed sides (23.8 million rooms), and
`bank_backs.raise_backs()` made its fixed parts again each round.

Fact and owner: none changes.

## Acceptance

- `open_ways()` reads only the rooms with an exit into the water room; same rows, same order.
- `closed_side_banks()` on a real bake's land gives the same height grid, water labels and report as before.

## Validation

Fast: tests/test_water_bake.py. Deep: `banks.py` (storage/bake-review-1221/bake-218) runs the pass on the shipped land with the store's inputs, old and new.

## Decisions and evidence

2026-12-26, arch, load 12: 54.7 s old, 6.9 s new on the land of package nb1226; land e2db7c546578a64e, labels 442cf63c00f523e9 and report
0b2a2fd930e4e18f in both. That land already holds its banks, so the pass raises less than in a bake.

## Handoff / resume

Implemented: perf/closed-banks-1226. Next action: review, landing gate, hand over for the next bake (the code of step 5 changes).

## Note 2026-12-26

2026-12-26: second commit 7884084027 after the review (its point: the same walk over every dry room's stand box, middle and line per side), reviewed LAND too. 54.7 s before, 3.4 s now at load 12, equal land, labels and report. An exit without targets now raises for any room; none of the 66,769 exits of the real inputs is one.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
