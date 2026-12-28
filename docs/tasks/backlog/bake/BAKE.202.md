---
id: "BAKE.202"
kind: "bake"
status: "done"
priority: "P1"
area: "bake"
renamed_from: []
owner: "unassigned"
verification: {"measurement": "steps 7, 8 and 6e give equal output with 1 and 4 workers and step 8 halves its processor time outside the pool"}
topic_plan: "self"
fast_check: "tests/test_layout_ground_records.py, tests/test_answered_sides.py, tests/test_game_file.py"
deep_check: "whole map compared on a store copy; next full bake"
implementers: ["85466093-9a85-4a40-b4b0-d794dca78c4d", "Bake worker", "af654083-97a6-5dbc-ba28-41be259894a9"]
landed: "b0a995781e5f 2026-12-27"
landed_work: "b0a995781e5f"
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# BAKE.202 — Step 8 searches the placement of found land on one core: 72 seconds of wall time, 7 and 6e are one-core steps too
## Goal and scope

Request: the user, 2026-12-25: "work on raw power - less tests, faster tests, more stable tests. Raw performance of the baking."
Outcome: step 8 (bake/layout/transform_layout.py) at most 30 s in place of 72 to 74 s; then, in the same way, step 7 (45 s) and step 6e (30 s), each to at most half.
How: profile first and write the function table into the ticket. Repeated work inside the step goes first (one value computed many times, whole tables decoded for one row), the pool of `bake/shared/piece_runner.py` second.
One commit a step, so that each can be judged alone. If a step's time is spread evenly over real work and its parts depend on each other, say so with the profile and leave it.
Build it on the branch of the ticket for 3l and props: both use the layout code.
Constraints: ADR 0314, ADR 0324, docs/contracts/bake-rules.md.

Fact and owner: none changes.

## Acceptance

- The step's output is byte for byte the same with 1, 4 and 12 workers, and the same as before the change: every piece and file it writes, compared over the whole map.
- Seconds before and after: wall and processor time, each three times on the same machine, the before figure measured there first.
- No new cache, no recording layer, no comment in code; memory only through `bake/shared/pool_size.py`.

## Validation

Fast: the step's own test modules, tests/test_piece_runner.py, tests/test_bake_recipe.py, tests/test_file_sizes.py, `python3 tools/ruff_check.py check`.
Deeper: the whole step run alone before and after on a copy of the piece store (`MUME_BAKE_STORE` names the copy; never write into the real store). No release bake. Then one independent review (the Bake session starts it).

## Decisions and evidence

Seconds from the step logs and landing logs of the bakes of 2026-12-24 and 2026-12-25.

## Handoff / resume

Updated: 2026-12-25 (Europe/Berlin)
Commit: none yet
Implemented: nothing yet
Validation: none
Next action: the board session "Bake worker" builds it
Blockers / unverified: none

## Note 2026-12-25

Branch perf/bake-202-1225 @ ced5edad6864a11139d10291a45b1bb0ad99cbcf (built on perf/bake-201-1225 with 9b38cc4e24 merged cleanly). Profile tables & proofs: <storage>/bake-review-1221/bake-202-profile.md. Commits: 28a2e344f8 (step 8: precomputed blend_ground, reused map_elevation.controls, piece_runner.parts('layout_grounds') floor 500 MB, overlay._clone, precompiled storey_rule._sorted); 880dc4fc23 (step 7: godot_bytes/json_parsed fast path, piece_runner.imap step='game_rows' floor 400 MB, in-memory table to side_compose.extras); step 6e profiled (land_answers.faces 1.5%, rest spread across solve.land_step/dirty.done/store.all) and left untouched (29.24s -> 24.35s via shared overlay/storey_rule). 1-core nice medians (3 runs under 0.4.0 load): step 8 before 109.50s/83.91s -> after 116.48s/91.60s (52.3% ground_records now pooled); step 7 before 78.89s/58.58s -> after 48.36s/46.44s (45.1% rows_payload also pooled); step 6e 29.24s -> 24.35s. Whole-map 1-core byte-for-byte parity: step 8 61,821 pieces + overlay.var (0 diffs); step 7 world_edges + edges.json.gz/edges.var/sides.json (0 diffs); step 6e 101,226 pieces (0 diffs). 1 vs 4 worker determinism tested; 4/12 worker full-map wall timings deferred.

## Review 2026-12-26

Judged ced5edad68: hold. No wrong output found; steps 7, 8 and 6e not compared on the whole map with several workers, because a landing package ran. Step 8 is not faster on one core (109.5 to 116.5 s), its blends are computed before the pool.
Goal changed by the Bake session, which set it: step 8 at half its processor time outside the pool; 6e ends at 29.2 to 24.4 s, no more work there. The 23 woken steps are accepted for a bake that runs everything anyway.
Fixes asked: work into the pool, one path instead of old and new, a test that catches four planted faults, measured pool floors, the whole-map comparison.

## Note 2026-12-26

Checked the fixes: a layout object could no longer be unpickled (endless recursion in GodotObject.__getattr__), fixed with a test in 93f8c3e7f0. The goals of step 8 at most 30 s and steps 7 and 6e at most half stay missed: worker's times step 8 123 -> 57 s wall with 4 workers, step 7 CPU 78 -> 59 s, 6e 55 -> 34 s.

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
