---
id: "FIX.2454"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"test": "tests/test_readings_shipped_plain_run.py is green on the landed tree"}
topic_plan: "self"
fast_check: "tests/test_readings_shipped_plain_run.py"
deep_check: "none: no drawn thing changes"
landed: "ee8fcdb25d9a 2027-01-01"
landed_work: "1549c3363ae9"
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
review: {"reviewer": "independent reviewer of reviews 392-407", "model": "Fable 5.2", "day": "2027-01-01", "sha": "081c87a187", "verdict": "land", "check": ["test_edges_door_look.py", "test_way_records_contract.py"], "remaining": "Review 383: a view after the change and the smokes on the joined branch were owed.", "source": "<storage>/topics/bugfixing-1230/review-392-397.md", "landed": "ee8fcdb25d9a 2027-01-01", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
user_word: {"quote": "Close all tickets in the verify category.", "day": "2027-01-01", "source": "chat 2027-01-01", "recorded_by": "unregistered"}
closed: "2027-01-01"
---

# FIX.2454 — Stored door answers on exits the map gives no door flag: each decided by the room words, or refused by the check
## Goal and scope

Request: left over from FIX.1664: data/door_reads.json holds answers on exits the map gives no door flag.
Outcome: on such an exit an answer "door" stays only when its own quote names a door; gate, trapdoor and hatch answers stay as read.
Depends on: none.
Constraints: the table is written by tools/readings_exits.py only, never by hand.

Fact and owner: new: door.reading_door_named (tools/readings_exits.py).

## Acceptance

- Of the 46 "door" answers on exits without the map's flag, the 13 whose quote names a door are kept and 33 are gone.
- No other row of the table changes.

## Validation

Test-only: tests/test_readings_shipped_plain_run.py (the shipped table equals a fresh run of the rule) and tests/test_edges_door_look.py.
Nothing a player sees changes, so no pictures: the game reads these rows only beside a door the map has.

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

## Note 2026-12-31

Request: left over from FIX.1664. Counted 31 Dec 2026 on main 96c9af9449: 46 rows of data/door_reads.json say 'door' on an exit the map gives no door flag; 17 right by the words, 28 wrong, 1 an open doorway. No player sees any of them: without a door record bake/edges/doors.py look_facts() never reads the row. Table and words: storage/topics/bugfixing-1230/w11-doors46.md. Proposed rule for tools/readings_exits.py: on an exit without the flag keep 'door' only when its own quote names a door (keeps 13, refuses 33); not yet judged for the 38 gate, trapdoor and hatch answers. No bake for its own sake: goes in when door_reads.json is written again anyway.

## Note 2027-01-01

1 Jan: mended on fix/land-bake-d-0101 together with FIX.2315, reviewed (383): on an exit without the map's door flag an answer 'door' stays only when its quote names a door, 46 rows to 13. Nothing seen in the game changes.

## Independent review 2027-01-01 · 081c87a187 · independent reviewer of reviews 392-407

- reviewer: independent reviewer of reviews 392-407
- model: Fable 5.2
- day: 2027-01-01
- sha: 081c87a187
- verdict: land
- check: test_edges_door_look.py, test_way_records_contract.py
- remaining: Review 383: a view after the change and the smokes on the joined branch were owed.
- source: <storage>/topics/bugfixing-1230/review-392-397.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Closed by the user, 2027-01-01

> Close all tickets in the verify category.

Source: chat 2027-01-01. Recorded by unregistered.
