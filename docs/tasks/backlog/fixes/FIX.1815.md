---
id: "FIX.1815"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "the whole-map count is 0 or named"}
topic_plan: "self"
fast_check: "the named tests"
deep_check: "landing gate"
landed: "81c2c18ad1a1 2026-12-27"
landed_work: "8d8984495c88"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "81c2c18ad1", "verdict": "land", "check": ["house_marks_smoke"], "remaining": "picture of 121458 north", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "81c2c18ad1a1 2026-12-27", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1815 — Exit markers and labels stand inside a house that fills part of its cell
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No exit marker, label or far way stands inside or behind the house its way leads into, counted on the whole map.
- One function names the place; the walk, the markers and the labels ask it.
- An unfound hidden way gets no marker, label or place by this.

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

## Found 2026-12-26 (review of FIX.935)

Exit markers and labels stand 6.5 from the room's middle (src/runtime/rooms/map_room_view.gd:260 and 271): inside the house at 2224. src/runtime/features/far_ways.gd:210 uses the cell's edge the same way. The house's front as FIX.935's way_opening() gives it is the right place. Five more readers to check are listed in storage/topics/bugfixing-1224b/review-independent-935.md (fourth look).

## Independent review 2026-12-26 · 66a919dc9993 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 66a919dc9993
- verdict: land
- check: house_marks_smoke, way_object_rows_smoke
- remaining: look at 121458 north once
- source: storage/topics/bugfixing-1224b/review-independent-1814.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 81c2c18ad1 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 81c2c18ad1
- verdict: land
- check: house_marks_smoke
- remaining: picture of 121458 north
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
