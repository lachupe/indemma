---
id: "FIX.1719"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Row 37391:south and 37392:north has both faces' window middle on the drawn gate"}
topic_plan: "self"
fast_check: "unit test of a way window across a gap"
deep_check: "bake of the side records, then the count over all rows"
track: "Bugfixing"
landed: "f6876fb22aa8 2026-12-26"
landed_work: "cae9b2db9549"
implementers: ["945cc9a8-eb81-5f35-9327-70f9596533ec", "Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "f6876fb22a", "verdict": "land", "check": ["test_edges_sides.py"], "remaining": "test_way_window_gates.py run without a skip on the new bake; pictures of 101335 east and 37392 north", "source": "storage/topics/bugfixing-1224b/review-independent-66.md", "landed": "f6876fb22aa8 2026-12-26", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
user_word: {"quote": "Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.", "day": "2026-12-28", "source": "chat with the session Bugfixing, on the count of landed tickets not closed", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1719 — Bake: a way window's middle is up to 4 m off where the two rooms' rects do not touch
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance
- Both faces of a way window in one frame have the window's middle on the drawn gate, also where the two rooms' rects do not touch (row 37391:south|37392:north).
- The rows of one frame that disagree by more than 0.05 room units (249 of 7383 today) are 0, or each rest is listed with its reason; east and west signs are checked.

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

## Origin, 2026-12-25

Found in FIX.1669. window.at of a way face is counted by cells (bake/room_rules/side_records/geometry.py door_local); centre_windows (bake/edges/way_sides.py) corrects it only where the two rooms' rects touch. Row 37391:south|37392:north has a gap of 0.75 cell, and face b is 4 m off the drawn gate. 249 of 7383 rows with both ends in one frame disagree by more than 0.05 room units (east and west sign not separately checked). The game's opening now takes the gate's own middle, but the other readers of at (WayObject, active_area) still get the wrong place. Needs a bake.

## Independent review 2026-12-25 · b747c6bacd · review-five-1225 sonnet reviewer

- reviewer: review-five-1225 sonnet reviewer
- model: claude-sonnet-5-6
- day: 2026-12-25
- sha: b747c6bacd
- verdict: land
- check: test_edges_sides.py
- remaining: bake; list the rows left with reasons; about 12 near ones closable
- source: storage/verify-queue/review-five-1225.md
- recorded_by: 945cc9a8-eb81-5f35-9327-70f9596533ec

## Note 2026-12-25

Rows left (acceptance 2) are listed with a reason each in docs/reviews/fix-1719-window-rows-left.tsv on fix/1719-1225 @ 9c0b7f8a44 (204 rows: 151 no shared length along the wall, 48 other storey, 5 hand fronts). After the bake: recount from its output and look at room 38539's wall.

## Taken over 2026-12-25

Session 945cc9a8 gave this ticket to Bugfixing (its answers 9de172808ca6 and da24d22ba074). FIX.711: its branch fix/711-1225 is not to be landed again; round 2 on fix/711-higher-land-face-1225 narrows the user's Yes to land outdoors, which the user is to be told when it is shown. FIX.1719: joined on fix/1719-joined-1225 from 9c0b7f8a44 and cfb46a517a.

## Independent review 2026-12-25 · b12bffe2cc81 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: b12bffe2cc81
- verdict: land
- check: test_way_window_gates.py
- remaining: steps 6e and 8w in one package, recount, pictures after the bake
- source: storage/topics/bugfixing-1224b/review-independent-1719.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · f6876fb22a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: f6876fb22a
- verdict: land
- check: test_edges_sides.py
- remaining: test_way_window_gates.py run without a skip on the new bake; pictures of 101335 east and 37392 north
- source: storage/topics/bugfixing-1224b/review-independent-66.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Closed by the user, 2026-12-28

> Close them right now. We need to just get down to 0, i will get to testing, people will get to testing and we will just recreate new tickets. No time for screenshots and complete proof.

Source: chat with the session Bugfixing, on the count of landed tickets not closed. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
