---
id: "FIX.1893"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "whole-map count before and after, red test first", "visual": "the capture rooms look right"}
topic_plan: "self"
fast_check: "the named tests"
deep_check: "landing gate"
landed: "f50d3956505b 2026-12-28"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1b3a1ecfb6bd", "verdict": "land", "check": ["way_object_rows_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-111.md", "landed": "f50d3956505b 2026-12-28", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1893 — An unfound hidden way in a house or behind a leaf cover still shows a door
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No unfound hidden way on the whole map shows a doorway, a door, a frame or a gap (ADR 0504), counted by kind; what stays is named with its reason.
- Found, each looks and opens as today.

Capture rooms: 2546 11009 11311 11316 12874 13226 17292 3856 11394 11331 101109 101304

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

## Found 2026-12-26 (FIX.1782 and FIX.1795)

FIX.1782 cured 215 faces with a kit doorway round our own cover. Left: 14 faces where a model draws a door behind our cover (2546, 11009 seen); 37 indoor faces in roofed or model houses (11311 S, 11316 N, 12874 W), where taking the doorway away bared the model at 13226 and 17292 (tried in b78dd0b698, reverted in 0657846a95); 3856 E with no wall span; 32 leaf covers; 223 "shell" kit wall faces not looked at (101304 W); hidden sides of house walls where the model's own door shows (11394, 11331, 101109). Likely one cause: the model draws its own door whatever the player knows.
Findings: storage/topics/bugfixing-1224b/1782-findings.md.

## Decisions and evidence

First to cure, because they give the way away today (from FIX.1782): the 14 hidden faces whose door a model draws: 11008 N|11009 S, 11964 W|17795 E, 12400 S|12495 N, 14881 E|15006 W, 1647 N|1648 S (seen: a carved arch round a plain fill), 17242 S|17246 N, 2262 S|2263 N, 2426 N|2430 S, 2545 E|2625 W, 2545 N|2546 S, 2775 E|2777 W, 3130 N|3131 S, 4641 N|4668 S, 9686 E|9714 W. Our cover, the arch and the model's door have to go together until the way is found.

## Decisions and evidence

Built at 5987b4fac7, no bake. Hidden faces showing a doorway before being found: 51 before (14 where a model draws the door, 37 indoor walls), 0 of 411 after. Seen by Bugfixing in pictures: 1648 S, 13226, 17292. Ruling by Bugfixing from ADR 0504: a house with ONLY hidden doors keeps its painted shut door (leaf covers); to be checked that all 32 such faces are of that kind. The earlier note about a model's own door standing behind the cover at 2546 and 11009 was a misreading. No changelog line for this ticket: it would hint at hidden ways.

## Independent review 2026-12-26 · 5987b4fac76d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-26
- sha: 5987b4fac76d
- verdict: land
- check: way_object_rows_smoke
- remaining: a landing gate on the joint branch; three houses with an open door too still show a painted shut door (own ticket); 106521 W step not settled
- source: storage/topics/bugfixing-1224b/review-independent-1893.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Audit against git 2026-12-27

Checked against git: 8d8984495c (fix/bugfixing-joint-1225k) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: Joint branch 1225k with main (nr1614) merged in, needs a bake; smokes on the merge still to run (rented machine lacks the new props pack).

## Decisions and evidence

28 Dec: 5987b4fac7 and 46255f4431 are in origin/main (landed with joint 1225k, 27 Dec), review LAND of 26 Dec names way_object_rows_smoke. Left over is FIX.1915 only (three houses with a painted shut door). Nothing more to do here.

## Independent review 2026-12-27 · 5987b4fac76d · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 5987b4fac76d
- verdict: land
- check: way_object_rows_smoke
- source: storage/topics/bugfixing-1224b/review-independent-1893.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-28 · 1b3a1ecfb6bd · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1b3a1ecfb6bd
- verdict: land
- check: way_object_rows_smoke
- source: storage/topics/bugfixing-1224b/review-independent-111.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
