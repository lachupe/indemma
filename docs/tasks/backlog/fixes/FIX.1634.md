---
id: "FIX.1634"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "no reading is out of date and a map edit that makes one so is red"}
topic_plan: "self"
fast_check: "a test for stale readings"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1634"]
landed: "7b89bb9e8399 2026-12-25"
review: {"reviewer": "fresh reviewer FIX.1634", "day": "2026-12-24", "sha": "38e602c44a88", "verdict": "land", "check": ["test_readings_stale.py", "test_gate_lists.py"], "source": "storage/topics/bugfixing-1223/review-1634.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "7b89bb9e8399 2026-12-25"}
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FIX.1634 — A map edit leaves readings out of date and nobody is told: 33 rooms to read again, and the shipped layers differ from a plain run of their tools
## Goal and scope

Request: the user, 2026-12-24, on the outdated readings FIX.1328 found: "How is that possible?"
Outcome: a map edit that leaves a reading out of date is told at once, the outdated rooms are read again, and each shipped readings layer is what a plain run of its tool writes.
Depends on: FIX.1328 (four rooms read again, the check for readings_ground.json).
Constraints: a reading is used only while its `text_hash` matches the room (docs/current/map-knowledge.md); a hash is set by the tool after a real comparison, never only restamped.

Fact and owner: `bake/inputs/room_reading.py:text_hash`

## Acceptance

- `python3 tools/room_reading.py stale --map data/map data/world/readings/*.jsonl.gz` prints 0 stale.
- A map edit that changes a room's text, doors, exits or neighbours' names without a new reading makes a named check red.
- A plain run of each readings tool equals its shipped file, or the difference is explained room by room; a check holds it.

## Validation

A Python test for stale readings and one per layer, on the pattern of tests/test_readings_ground.py (Shipped).

## Decisions and evidence

- Cause: the readings are of October and November; map edits of 2026-12-05 (49bc72a80d), the import of 2026-12-11 (5c29780699) and the door edits of 2026-12-16 (f37f704791, FIX.928) came later. The tools skip an outdated reading and only count it.
- 33 rooms remain after FIX.1328, listed in <storage>/topics/bugfixing-1223/b6-1328-findings.md: 7 through FIX.928's doors, 26 not yet explained.
- Shipped layers against a plain run (measured on the next bake's branch, 2026-12-24): materials differs in 24 rooms, water 205, mist 95, skies 133, climbs 36. The causes are not known; regenerating them blindly would change those rooms.
- A plain run today would drop mm:113317's blue light and mm:113334's sky (up a tree).

## Handoff / resume

Updated: <date and timezone>
Commit: <SHA, or dirty paths>
<!-- Only when the task needs an MMapper commit: a line `MMapper: <https://github.com/lachupe/MMapper.git> <branch> <SHA>`
     (all three; a URL, never a remote alias; the only place an MMapper SHA is named). land.sh checks it. -->
Implemented: <brief>
Validation: <verdict, tested SHA/input, log path, omissions>
Next action: <one action, or none>
Blockers / unverified: <explicit, or none>

## Note 2026-12-24

Decided by the Bugfixing session, 2026-12-24: the acceptance line that a plain run of each reading layer gives the shipped file is met here for the ground layer only; materials, water, mist, climbs and skies, and data/door_reads.json, are FIX.1664's, because writing them again changes hundreds of rows that each need a look at the words.

## Independent review 2026-12-24 · 38e602c44a88 · fresh reviewer FIX.1634

- reviewer: fresh reviewer FIX.1634
- day: 2026-12-24
- sha: 38e602c44a88
- verdict: land
- check: test_readings_stale.py, test_gate_lists.py
- source: storage/topics/bugfixing-1223/review-1634.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Note 2026-12-24

Finished for the next bake, in fix/bugfixing-bake-b-1224 (brings FIX.1328 along). After the bake look at Damp Tunnel mm:112398, west, for the ceiling drips.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
