---
id: "FIX.1901"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing laptop"
verification: {"measurement": "list over the whole map before and after"}
topic_plan: "self"
fast_check: "rule test of the cure"
deep_check: "landing gate"
implementers: ["9a7686a1-03f3-4834-8fb2-e72fd2753a33", "Bugfixing laptop"]
stage: "in-progress"
branch: "fix/hand-records-1227"
worktree: "mume3d"
assignment: {"session": "9a7686a1-03f3-4834-8fb2-e72fd2753a33", "name": "Bugfixing laptop", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "mume3d", "branch": "fix/hand-records-1227", "started": "2026-12-27T17:24:01Z"}
---

# FIX.1901 — A hand row under a misspelled room key is dropped in silence: no test or check says the room does not exist
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: a hand row whose room key names no room of the map is refused with its text, in every hand layer.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The one validator of the hand layers compares every room key with data/map; a key that is no room fails with the file, the key and the row's text.
- Every hand layer that takes room keys goes through it; layers that do not are listed.
- Rows that are dropped today are listed over all layers and each is corrected or named; a corrected row's effect on the world is stated, and the user's own rows are not changed in meaning.
- A rule test is red before and green after.
- Valid rows and the bake's result from them stay as they are.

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

## Found

26 December: keys written as mume:mume:N in data/overlays/readings.json passed test_overlay_check, test_readings_*, test_hand_* (418 tests) while none of the rows applied. Root: the one validator of hand layers never compares a room key with the map. Cure there: a key that is no room of data/map/rooms is refused with its text.

## Note 2026-12-27

fix/hand-records-1227 f05d01afb5: one key check (overlay_check.shipped_key_faults). Two dead generated rows corrected, world unchanged. Not compared: data/world/ but *_hand.json, data/overlays/drafts/, data/props/meshy_kits/, .jsonl files, and bare numbers under fields other than rooms/room/summits/gate_rooms (hand_gatehouse.json, found.json bake/*).
