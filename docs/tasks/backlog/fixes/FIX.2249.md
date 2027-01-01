---
id: "FIX.2249"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
track: "House kit track"
review: {"reviewer": "closing reviewer", "model": "opus", "day": "2027-01-01", "sha": "b23d4ebf76", "verdict": "land", "check": ["test_room_words_size.py"], "source": "<storage>/topics/bugfixing-1230/REVIEW-closing-0101.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
---

# FIX.2249 — A room takes its size from its own words: huge halls and long corridors no longer fill one cell
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- <Each requested result and how to observe it.>
- <Compatibility requirement when relevant.>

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

## 29 December: first part built

fix/room-size-words-1229 @ f2ec12ba76: 35 rooms grow to what their words say, 32 stay with a reason each (storage/topics/old-kits-1229/SIZES.md). Going on: more word forms, then the 69 crooked joins of LAYOUT.tsv.

## 29 December: built, in review

fix/room-size-words-1229 @ 45dff50cbd: 67 rooms take the size their words say; six up/down rooms moved by a hand spec (stairs_fix.2249.json, being applied). 66 of 69 joins stay: Catacombs and Dunland's chasm are meant by their words, others are the user's own hand rows or city sessions'. Table: storage/topics/old-kits-1229/SIZES.md. Needs a bake.

## Note 2026-12-29, applied

fix/room-size-words-1229 @ 93ec9d30e4: the 12 hand placements applied on the engine (dry run 0, apply 0); full Python run: the same 33 red files as main 00cbffb4b0, plus test_status_disk (unrelated). Merged into integration/house-kit-bake-1229a. Not baked, not seen drawn. Pictures after the bake: 4815, 80015, 119962, 97411, 101422.

## Independent review 2027-01-01 · b23d4ebf76 · closing reviewer

- reviewer: closing reviewer
- model: opus
- day: 2027-01-01
- sha: b23d4ebf76
- verdict: land
- check: test_room_words_size.py
- source: <storage>/topics/bugfixing-1230/REVIEW-closing-0101.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a

## Note 2027-01-01

Closing review 1 Jan on main b23d4ebf76: met: 87 of 89 rooms have the size their words give (test_room_words_size.py, 17 tests). Needs its landing mark and builder's name to close; 101436 is one cell without a recorded reason.
