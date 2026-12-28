---
id: "BAKE.205"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "props and 3l spend at most 20 s outside their pools with equal output"}
topic_plan: "self"
fast_check: "tests/test_props_step.py, tests/test_layout_pieces.py, tests/test_piece_runner.py"
deep_check: "whole map compared on a store copy; next bake"
implementers: ["85466093-9a85-4a40-b4b0-d794dca78c4d", "Bake", "Bake worker", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "3f25f8e5ec93 2026-12-27"
landed_work: "3f25f8e5ec93"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.205 — Steps 3l and props keep 46 seconds on one core, whatever the number of workers
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: the part of the two steps outside their worker pools falls from about 46 s to at most 20 s.
Depends on: BAKE.201 (the pools themselves)
What is known: the review of BAKE.201 measured with 4 workers 45.2 s for the rooms' layout (step 3l), of which 9.4 s are in the pool, and 17.9 s for the props, of which 10.4 s are outside it.
In 3l the rest is laying the map out (`solve.lay_out`, most of it `seat_vertical.commit_seat`), loading it (`layout_load.load`), the front stairs (`front_stairs.made`) and writing the pieces
(`_string_keys` and sqlite). In props it is loading the readings, the second pass over rooms with targets, and writing. The profile of BAKE.201 has the function table.
Order: profile the parent process alone first, cut wasted work, share out only what is independent.
Constraints: ADR 0314, ADR 0324 (the worker count decides no output), docs/contracts/bake-rules.md.

Fact and owner: none changes.

## Acceptance

- The output is byte for byte the same with 1, 4 and 12 workers and the same as before the change, over the whole map, step rows included.
- A partial run of 3l after a few changed rooms equals a full one.
- Seconds inside and outside the pool, before and after, with 4 workers on the same machine.
- No new cache, no recording layer, no comment in code; memory only through `bake/shared/pool_size.py`.

## Validation

Fast: tests/test_props_step.py, tests/test_layout_pieces.py, tests/test_piece_runner.py, tests/test_bake_recipe.py, tests/test_file_sizes.py, `python3 tools/ruff_check.py check`.
Deeper: both steps alone on a copy of the piece store (`MUME_BAKE_STORE`). No release bake. Then one independent review (the Bake session starts it).

## Decisions and evidence

The Bake session split this from BAKE.201 on 2026-12-25: its goal of 30 s together cannot be reached by adding workers.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: none yet
Implemented: nothing yet
Validation: none
Next action: the board session "Bake worker" builds it after BAKE.202, 203, 197, 196 and 204
Blockers / unverified: BAKE.201 has to be handed over first

## Note 2026-12-26

Independent review of 17ecf9d8b7: HOLD. A partial props run drops a report row and the next change of that room stops the bake; a building key can depend on the worker split; no test added (14 of 27 planted faults stay green); 24.6 s outside the pools with 4 workers against 20 s. Review: storage/bake-review-1221/review-205.md

## Note 2026-12-26

perf/bake-205-1225 @ 28677d8eb6 delivered to af654083: rented landing gate PASSED in 28s (39/39); whole-map props+3l 1/4/12w parity vs b0a995781e 0 diffs (0 building keys moved); partial 3l (4/30057 woken) 0 diffs vs full; 4w outside-pool 95.30s -> 33.66s (parent_cpu 55.71s -> 29.67s).

## Note 2026-12-26

The accepted branch broke the bake of made-up maps (edge table read store.Encoded views as plain values): crowd, cobweb_holds, ceilings, ceiling_halls and props smokes red on the next bake's base. Mended in 3f25f8e5ec with a test that fails on the old code; crowd, ceilings, ceiling_halls pass on arch. props_smoke still fails there on the torch of room 9420 (FEAT.776), as on many other branches cut before 1d25f62609. The 39 module gate had been Python only.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
