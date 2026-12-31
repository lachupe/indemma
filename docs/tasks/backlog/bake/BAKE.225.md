---
id: "BAKE.225"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "equal state; 6w and 8s seconds in the next bake"}
topic_plan: "self"
fast_check: "test_layout_ground_records.py, test_layout_layers.py"
deep_check: "replay of 6w's layout on a real store, 1, 4 and 8 workers"
implementers: ["af654083-97a6-5dbc-ba28-41be259894a9"]
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.225 — Ways steps 6w and 8s make every room's ground record on one core
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Steps 6w and 8s each lay the whole map out and make the ground record of all 30,057 rooms on one core (`ground_records.way_records()`, 7 to 9 s of
a layout of about 20 s). The sister function `records()` of step 8 went to the pool with BAKE.202.

Outcome: `way_records()` runs on the pool; the stored layout stays the same bytes at any worker count.
Depends on: BAKE.202 (in package nb2-1226).
Constraints: `docs/contracts/bake-rules.md`; one path only.
Fact and owner: none new.

## Acceptance

- The layout the ways steps store is equal to the old one at 1, 4 and 8 workers on the real map.
- The seconds of the ground records and of the layout, before and after, are named here.

## Validation

`test_layout_ground_records.py`, `test_layout_layers.py`, `test_land_ways.py`, `test_way_seat.py`; the replay `<storage>/bake-review-1221/bake-160/layout6w.py`.

## Decisions and evidence

- Replay of 6w's layout on the store of nb2-1226, load 8 to 10: ground records 6.9 s on one core, 2.8 s at 4 workers, 1.8 to 2.0 s at 8; the state equal
  field by field to the old code's at 1, 4 and 8 workers. A worker takes about 220 MB.
- The nesting of the spaces was filled by the records as a side effect and is stored with the layout, so it is filled before the fork.

## Handoff / resume

Commit: perf/bake-225-1227 @ 162cd7f2fe
Next action: independent review, rented gate, then the bake after nb2-1226.

## Audit against git 2026-12-27

Checked against git: 683ffb861a (perf/bake-225-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with af654083-97a6-5dbc-ba28-41be259894a9, who can pick it up again for what is left. Its last stage note was: Reviewed (review-225.md), fixes done; equal state on the real map at 1 and 4 workers; rented gate PASSED. Holds BAKE.202. Bake after nb2-1226.

## Audit 2026-12-30

Done: 683ffb861a, 162cd7f2fe; the pool takes 3.0-4.0 s in the bake of 12-30, 7-9 s before. <storage>/bake-improve-1230/audit/E.md

## Closing reason 2026-12-31

On main: 162cd7f2fe. The ground records take 3 to 5 s on the pool.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
