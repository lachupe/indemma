---
id: "FIX.1441"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Both ends of one way are the same kind"}
topic_plan: "self"
fast_check: "tests/test_way_kinds.py, the made-up way with two door names"
deep_check: "The list of changed pairs, pictures after the bake"
landed: "76766a4e4085 2026-12-22"
implementers: ["509f6c5f-7a9a-40b3-b8cd-0c577d46a8f3", "Big Stabilization"]
review: {"reviewer": "Stabilize evidence review, Sonnet worker list 02", "model": "Claude Sonnet", "day": "2026-12-23", "sha": "53801977dd", "verdict": "land", "check": ["test_way_kinds.py"], "source": "storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23", "landed": "76766a4e4085 2026-12-22", "topic": {}, "recorded_by": "unregistered"}
stage: "live"
stage_note: "Missing to close: camera unclear: the text of FIX.1441 names FIX.1384, FIX.1387; say whose request it is with task_index.py set FIX.1441 --request=ID, or --drop-request=ID --note=WHY where it is only quoted \u00b7 planned: scenario \u00b7 Both ends of one way are the same kind"
requests: []
dropped_requests: ["FIX.1384", "FIX.1387"]
---

# FIX.1441 — The two ends of one way up or down can be different things, because each end reads its own door name first (93650 up a trapdoor, 93651 down a hole)
## Goal and scope

Request: found with FIX.1384 and FIX.1387 (2026-12-22); the adviser (Fable, ADVICE3.md in <storage>/topics/stabilize-1221) puts it before FIX.1387.
Outcome: one way between two rooms is one kind of thing at both ends: its door name, words and flags are weighed once for the way, not once for each end.
Depends on: FIX.1384 (the same patterns).

## Acceptance

- Made-up case: a way whose two rooms name the door differently ("ceiling" above, "pegs" below) has one kind at both ends, by a stated order of evidence.
- 93650 up and 93651 down are the same thing; so are 10972 and 11021.
- Every pair that changes is listed with both ends' evidence and read against its words.

## Validation

<Use tools/task_index.py route to link topic acceptance, a fast regression test and deeper coverage or its rationale.
Name the actual checks for this ticket and any required visual or live follow-up.
For test-only proof list exact Python test filenames or smoke names here. Keep unrelated checks outside this section.>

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

## Built 2026-12-22

Branch fix/1441-one-way-one-kind-1222 @ cdd9ff4e3de78537bf45255457e7ac5295507971, on fix/1384 @ ddea6e4bff. ends_of() in bake/ways/kinds.py and room_ways.gd gives the ends of one way; order of evidence: hand line (lower room's first), water at both ends, words, door names (of two, the earlier row of doors in ways.json), CLIMB flag, deck over water, terrain; a ROAD flag at either end makes a slope stone. A way whose far room's way back leads elsewhere is its own. Replay over 4833 ends (empty layout): 9 ends change (7 kinds, 2 materials); of 2234 mutual pairs 9 disagreed before, 0 after. Table with each pair's words: <storage>/topics/stabilize-1221/plans3/FIX.1441.md. Doubtful: 109014 down (hole to tree), 37283 up and 37597 up (stone hole to wooden trapdoor, as their far ends already are). 10972 and 11021 were already alike (slope, by a sentence); without that sentence both now give trapdoor. Ran, exit 0: test_way_kinds (32), test_way_placement (34), test_fact_owners (24), facts.py check, gdlint. Not run: Godot, gate, bake, review. NEEDS BAKE (layout step on). Godot: tests/way_kind_rules_smoke.gd. Pictures after the bake: 93651, 109014, 37283, 17926.

## Independent review 2026-12-23 · 53801977dd · Stabilize evidence review, Sonnet worker list 02

- reviewer: Stabilize evidence review, Sonnet worker list 02
- model: Claude Sonnet
- day: 2026-12-23
- sha: 53801977dd
- verdict: land
- check: test_way_kinds.py
- source: storage/topics/stabilize-1223/verdicts-02.md; the named tests ran green on 53801977dd on 2026-12-23
- recorded_by: unregistered

## Request link 2026-12-23

Both are session tickets this one was found with; no request of the user's stands behind FIX.1441 (requests none. dropped FIX.1384, which held requests of its own that are not settled there. dropped FIX.1387, which held requests of its own that are not settled there)
