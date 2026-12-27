---
id: "FIX.1696"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "room_reading.py check runs to its end over the whole store"}
topic_plan: "self"
fast_check: "test_room_reading.py"
deep_check: "one whole check on main"
landed: "f014e5ed7237 2026-12-25"
landed_work: "4df96ab8612d"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "049c22b380", "verdict": "land", "check": ["test_room_reading.py"], "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "f014e5ed7237 2026-12-25", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-27"
---

# FIX.1696 — room_reading.py check stops with KeyError '?' in height_census: an exit direction '?' is unknown to it
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `python3 bake/inputs/room_reading.py check` runs to its end over the whole store and counts the rooms with an exit of unknown direction.
- No pairing of a compass exit changes.

## Validation

tests/test_room_reading.py (test_an_exit_of_unknown_direction_is_left_out_of_the_pairing); one whole check.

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

## Finding 2026-12-25

Found by the FIX.1664 worker, not asked for by the user. `room_reading.py check` over the whole store stops with KeyError '?' at rows() in far_of() (bake/inputs/room_reading.py), called from height_census. The same crash on main's version. Cause: an exit direction '?' is not in WORD. Wanted: the check runs to its end; unknown directions are left out of the view and counted. Test: a small room graph with a '?' exit goes through far_of().

## Independent review 2026-12-25 · f014e5ed72 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: f014e5ed72
- verdict: land
- check: test_room_reading.py
- remaining: land with the next bake; one whole check on main
- source: storage/topics/bugfixing-1224b/review-independent-1696.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · f014e5ed72 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: f014e5ed72
- verdict: land
- check: test_room_reading.py
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 049c22b380 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 049c22b380
- verdict: land
- check: test_room_reading.py
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
