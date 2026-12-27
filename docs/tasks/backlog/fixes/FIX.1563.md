---
id: "FIX.1563"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Claude fixer FIX.1563"
verification: {"test": "tests/test_lone_arches_baked.py passes on the world of the bake that carries the cure"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_lone_arches_baked"
deep_check: "the landing bake's side pieces hold no lone arch piece"
implementers: ["02d6b495-11ef-4133-9eae-d807571d85e8", "Claude fixer FIX.1563", "a7a3342b-fe48-4e61-87b0-e8bf1abb5363", "c84f8c91-0ace-450b-80d1-db65db2cc2be", "fixer led by Bake and house workers", "worker-fixer-FIX.1563-18f1c561", "worker-fixer-FIX.1563-df63b5e4", "worker-fixer-FIX.1563-f353a885"]
review: {"reviewer": "Bake session d869c508, read the diff and ran the tests", "model": "Opus", "day": "2026-12-23", "sha": "973c357656", "verdict": "land", "check": ["test_never_a_lone_arch.py"], "source": "board messages of 2026-12-23", "topic": {}, "recorded_by": "d869c508-761f-535d-9205-e0d6efccbc04"}
stage: "baking"
branch: "fix/1563-lone-arch-1223"
worktree: "mume3d-bhw-arch1563"
stage_note: "package bake1223"
assignment: {"session": "worker-fixer-FIX.1563-df63b5e4", "name": "Claude fixer FIX.1563", "machine": "archalpha", "worktree": "mume3d-bhw-arch1563", "branch": "fix/1563-lone-arch-1223", "started": "2026-12-23T13:45:20Z"}
---

# FIX.1563 — One arch piece stands without wall beside it in the town ring at room 11543 (ring:town/11543#0; test_lone_arches_baked is red on main)
## Goal and scope

Request: from the session Bake, verbatim: "Study first: which rule placed it, since which commit, smallest cure in the bake code, and which steps it wakes. Report before building; the cure goes with a later bake."
Outcome: a study of why one arch piece stands without wall beside it in the town ring at room 11543 (ring:town/11543#0), red on main in tests/test_lone_arches_baked.py with the landed world; then, with a later bake, a cure at the cause. The study changes no code and runs no bake, Godot or captures.
Constraints: no special case for the room, no loosened test (ADR 0427).

## Acceptance

- The red is reproduced with tests/test_lone_arches_baked.py alone.
- The study names the placing rule (file and line), why no wall stands beside the piece, since which commit with evidence and what stays unproven, the smallest cure at the cause with the other rooms it touches, and the bake steps it wakes.
- The later cure turns the test green on the world of the bake that carries it.

## Validation

test_lone_arches_baked.py

## Decisions and evidence

<Conclusions needed to continue; links to research/logs, not pasted transcripts.
Mark proposals and name who decided each change.>

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Study 2026-12-23

No wall is missing: ring:town/11543#0 is Tharbad's north gate tower, placed as role kit_door by stand_tower() (bake/side_pieces/city_ring.py:544) since 339abdcace; the wall meets it from both sides under 11541/11542/11544/11545 north, and the census judges one key at a time. Proposed cure, not built (with a later bake): the tower gets its own role kit_tower in every list that names kit_door (bake and side_dial.gd); test unchanged; only room 11543; wakes 7s and its readers. Full study: <storage>/topics/bake-house-workers/1563-study.md

## Note 2026-12-23

WIP pushed on fix/1563-lone-arch-1223: the decided rule turns 11543 green but 5 gate keys red (gate drawn 0.5 clear of its dwarven wall). Waiting for Bake's decision; numbers in <storage>/topics/bake-house-workers/1563-before-after.txt

## Independent review 2026-12-23 · 973c357656 · Bake session d869c508, read the diff and ran the tests

- reviewer: Bake session d869c508, read the diff and ran the tests
- model: Opus
- day: 2026-12-23
- sha: 973c357656
- verdict: land
- check: test_never_a_lone_arch.py
- source: board messages of 2026-12-23
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Audit against git 2026-12-27

Checked against git: 973c357656 (fix/1563-lone-arch-1223) is part of origin/main da3e28cd31, so the stage baking was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Claude fixer FIX.1563, who can pick it up again for what is left. Its last stage note was: package bake1223
