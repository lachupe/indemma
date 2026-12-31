---
id: "BAKE.229"
kind: "bake"
status: "done"
priority: "P2"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "Step 8p's time in a bake with equal files"}
topic_plan: "self"
fast_check: "tests/test_people_floor.py"
deep_check: "The step on the real store at 1, 4 and 8 workers"
implementers: ["Bake improvements", "af654083-97a6-5dbc-ba28-41be259894a9"]
user_word: {"quote": "YES", "day": "2026-12-31", "source": "session Performance tickets, answer to: may I close the 20 finished bake tickets?", "recorded_by": "d166a7ab-cd58-5fc9-98a4-64cf6941fdbb"}
closed: "2026-12-31"
---

# BAKE.229 — Step 8p measures the floors of 18,468 rooms one after the other in one process
## Goal and scope

Request: "raw performance of the baking" (the user, 2026-12-26).
Step 8p (`bake/people_floor.py`, FEAT.768) took 93 s in the bake of 2026-12-27, one process, 18,468 rooms one by one.
Outcome: the rooms go through the piece runner; same files. Excluded: which rooms get a floor, and its rule.
Fact and owner: none new.

## Acceptance

- people_floors.json and people_floors.var are the same bytes as the bake of 2026-12-27 wrote, with 1, 4 and 8 workers.
- The step takes less than half its time in the next bake.

## Validation

tests/test_people_floor.py

## Decisions and evidence

On the real store: 58.4 s with 1 worker, 21.9 s with 4, 15.7 s with 8, all four files equal to the bake's own.
The pool takes the default memory floor: a row of its own in pool_size.py would touch every pool step.

## Handoff / resume

Updated: 2026-12-27
Implemented: perf/bake-229-1227 on land/nb2-1226 8f82fcc5f2
Next action: review and gate, then hand over
Blockers / unverified: the stage time

## Audit against git 2026-12-27

Checked against git: 6d45924cbf (perf/bake-229-1227) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bake improvements, who can pick it up again for what is left. Its last stage note was: Reviewed: land. Step 8p 58 to 16 s with 8 workers, files equal to the bake's. Open: its time in a bake.

## Audit 2026-12-30

Done: a7487091b4; 8p's pool takes 7.9 s in the bake of 12-30, 93 s before. <storage>/bake-improve-1230/audit/E.md

## Closing reason 2026-12-31

On main: a7487091b4. Step 8p took 21 s on 31 December, 93 s before.

## Closed by the user, 2026-12-31

> YES

Source: session Performance tickets, answer to: may I close the 20 finished bake tickets?. Recorded by d166a7ab-cd58-5fc9-98a4-64cf6941fdbb.
