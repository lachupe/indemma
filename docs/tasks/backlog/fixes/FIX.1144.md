---
id: "FIX.1144"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "space_dump.gd --all --overlay completes and names the moved rooms with --against"}
topic_plan: "self"
fast_check: "test_space_dump_overlay.py"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing", "Sonnet worker of the Bugfixing session", "mume-9f"]
landed: "9d6b12f2d4a7 2026-12-24"
landed_work: "5e1ee50d3782"
review: {"reviewer": "indemma-reviewer agent, fresh context, wrote none of it", "model": "opus", "day": "2026-12-23", "sha": "5e1ee50d3782", "verdict": "land", "check": ["test_space_dump_overlay.py"], "source": "<storage>/topics/bugfixing-1223/review-small2.md; judged as 007dbd5d92, own lines unchanged by the merge of main", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "9d6b12f2d4a7 2026-12-24"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1144 — space_dump.gd --overlay fails on main: fixture bake failed, front stair records do not fit this map
## Goal and scope

`tools/space_dump.gd` with `--overlay=PATH` (the live layout path) fails on origin/main 40bc1130c7, so a hand edit cannot be proven with the dump over all rooms (tests-and-gates, "The proofs"). Without `--overlay` the dump reads the compiled bake and shows no hand edit (0 differences for a hand line not yet baked).

Command run (checkout of origin/main, own worktree, test machine, 2026-12-14):

    M=$(python3 tools/store_paths.py map)
    ./run.sh --headless --script tools/space_dump.gd -- --map=$M --all --overlay=data/overlays/layout_hand.json --out=$SCRATCH/live_after.json

Output (the same with the layer copy of the base commit, so it is not the edit):

    ERROR: fixture bake failed (exit 1): front stair records do not fit this map: room rooms
       at: push_error (core/variant/variant_utility.cpp:1023)
       [0] _initialize (res://tools/space_dump.gd:72)

Cause lead: `bake/ways/placed_ways.py` `check_records` (line 64) raises "front stair records do not fit this map: room <rid>" when a key of the front-stair records is not a room of the catalogue; here the key is the word `rooms`, so the fixture bake in `tools/lib/baked_fixture.gd` hands it the records under a wrapper key. Find why, remove the class at its source.

Workaround used: `tools/place_by_hand_probe.gd --probe` over every map id, before and after (see MAPEDIT.1328).

Fact and owner: new: none; the dump is a proof tool.

## Acceptance

- `space_dump.gd --all --overlay=<layer>` completes and, with `--against`, names the rooms a hand line moved.
- A test or the gate runs it over a layer copy so the break cannot return.

## Validation

The command above exits 0; `--against` over the MAPEDIT.1328 layer shows 3980 moved.

Named checks: a new test: test_space_dump_overlay.py (to be written by the fix: space_dump.gd --all --overlay=<layer copy> completes and --against names the rooms a hand line moved).

## Decisions and evidence

Found 2026-12-14 while measuring MAPEDIT.1328 on branch mapedit/remeasure-one-room.

## Handoff / resume

Updated: 2026-12-14
Commit: this branch
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: ticket only
Validation: reproduced twice (layer after and base copy)
Next action: find why the front stair records carry a `rooms` key in the fixture bake
Blockers / unverified: none

## Note 2026-12-23

The user, 2026-12-23, on the layout editor this check serves: "editor, well, low prio, but may be still used". So P3: finish what is queued (full-map proof, named tests), land it with a bake that happens anyway; if the full-map run finds another fault, park the ticket with the finding.

## Independent review 2026-12-23 · 007dbd5d920d · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 007dbd5d920d
- verdict: land
- check: test_space_dump_overlay.py
- source: <storage>/topics/bugfixing-1223/review-small2.md; judged ac8a027b27 (land once the full-map proof and smokes are green); 007dbd5d92 adds only the two small changes the reviewer recommended; proof green at ac8a027b27, tests green at 007dbd5d92
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Full-map proof: two dumps of all 30057 rooms; with one room moved in the hand layer the second names exactly that room (100782) and a true warning (two rooms in one cell). Tests 4 of 4 green at 007dbd5d92. Waits for fix/bugfixing-batch-1223, on which it is built.

## Independent review 2026-12-23 · 5e1ee50d3782 · indemma-reviewer agent, fresh context, wrote none of it

- reviewer: indemma-reviewer agent, fresh context, wrote none of it
- model: opus
- day: 2026-12-23
- sha: 5e1ee50d3782
- verdict: land
- check: test_space_dump_overlay.py
- source: <storage>/topics/bugfixing-1223/review-small2.md; judged as 007dbd5d92, own lines unchanged by the merge of main
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
