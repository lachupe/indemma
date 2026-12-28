---
id: "FIX.1565"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "tests/test_room_key_stable.py passes with KNOWN_LOCAL_PROFILE unchanged: neither quick-button script names a key prefix"}
topic_plan: "self"
fast_check: "python3 -m unittest tests.test_room_key_stable"
deep_check: "Godot smokes quick_places, overlay_keys, architecture"
implementers: ["Bugfixing", "Claude fixer FIX.1565", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "d6e34417-3ab3-4fb3-b0a7-67fd1be228fc", "fixer led by Bake and house workers", "worker-fixer-FIX.1565-b44a6ba6"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["test_room_key_stable.py"], "source": "storage/topics/bugfixing-1224b/review-independent-111.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.", "day": "2026-12-28", "source": "the user in the Bugfixing session, on tickets landed on main but not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1565 — quick_places.gd and quick_line.gd read the local: room key outside the profile's scheme (test_room_key_stable is red on main)
## Goal and scope

Request (session Bake, verbatim): "decide from the test's own rule whether the two scripts are to be listed or must stop reading what they read. Do not just add them to make it green."
Outcome: `python3 -m unittest tests.test_room_key_stable` passes; the two quick-button scripts ask RoomKey and name no key prefix. KNOWN_LOCAL_PROFILE is unchanged. Quick buttons saved under a `local:` key are still found. No bake.
Cause: FEAT.370 (ef2406fd5b) spelled a room's key forms itself in QuickPlaces.room_names() and QuickLine.ROOM_PREFIXES, against src/shared/map/room_key.gd (a reader writes no prefix and parses no key itself).
Fact and owner: room.key (docs/contracts/facts.json), RoomKey and MapCatalogue.stable_key().

## Acceptance

- tests/test_room_key_stable.py passes with KNOWN_LOCAL_PROFILE unchanged.
- A room still answers to the same keys as before, in the same order: `mume:`, `mm:` (map of the lineage), `local:<map id>`, the map id.
- `#quick -room` still accepts the same words as a room.

## Validation

Python: tests/test_room_key_stable.py.
Godot smokes that cover the change, not run by the fixer: tests/quick_places_smoke.gd, tests/overlay_keys_smoke.gd, tests/architecture_smoke.gd.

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

## Handoff 2026-12-23

Commit f178602a71 on fix/quick-room-keys-1223, pushed; not handed over (session Bake reviews and hands over). The two scripts ask RoomKey (every_key, is_room_key); KNOWN_LOCAL_PROFILE unchanged. tests.test_room_key_stable still fails one other check, test_no_code_makes_one: the fixture key 'local:reading:2' in tests/test_readings_skies.py (lines 214, 215, 253), from c4cbeae5e1; outside this ticket, not changed. The local-key check and test_file_sizes, test_gate_syntax, test_tools_conventions, test_fact_owners pass (62 tests). Godot smokes quick_places, overlay_keys, architecture not run. When the profile's records move from local: to mm:, saved quick buttons must move with them.

## Independent review 2026-12-23 · 8aa57f3adc · Bake session d869c508, read the diff and ran the tests

- reviewer: Bake session d869c508, read the diff and ran the tests
- model: Opus
- day: 2026-12-23
- sha: 8aa57f3adc
- verdict: land
- check: test_room_key_stable.py
- source: board messages of 2026-12-23
- recorded_by: d869c508-761f-535d-9205-e0d6efccbc04

## Audit against git 2026-12-27

Checked against git: 95ce048b46 (fix/quick-room-keys-1223) is part of origin/main da3e28cd31, so the stage baking was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Claude fixer FIX.1565, who can pick it up again for what is left. Its last stage note was: package bake1223

## Independent review 2026-12-28 · 85b10b337868 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 85b10b337868
- verdict: land
- check: quick_places_smoke
- source: storage/topics/bugfixing-1224b/review-independent-108.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 85b10b337868 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 85b10b337868
- verdict: land
- check: test_room_key_stable.py
- source: storage/topics/bugfixing-1224b/review-independent-108.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: test_room_key_stable.py
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets.

Source: the user in the Bugfixing session, on tickets landed on main but not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
