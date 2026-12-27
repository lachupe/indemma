---
id: "BAKE.175"
kind: "bake"
status: "open"
priority: "P3"
area: "bake"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "No final way spot lies on a doorway of either room"}
topic_plan: "self"
fast_check: "a rule test on made-up rooms"
deep_check: "quick gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-25", "sha": "1d3cf08ac788", "verdict": "land", "check": ["test_way_doorways.py"], "remaining": "17 ground stairs (ground_ends.py never asks for doorways) and about 8 more; pictures of 13253 up and 13254 up after the bake", "source": "storage/topics/bugfixing-1224b/review-independent-979.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1225j@c3415e17a2"
worktree: "mume3d-bf-979"
stage_note: "in package nb1226 (13:00, 26 Dec)"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-979", "branch": "fix/bugfixing-joint-1225j@c3415e17a2", "started": "2026-12-26T08:29:29Z"}
---

# BAKE.175 — A way's corner is chosen by the lower room's doorways only
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- No final way spot of 112320, 4020, 37847, 38112 and 112172 lies on a doorway of either room, and none on the whole map does.
- A way whose spot was free of both rooms' doorways does not move.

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

## Cause and acceptance

Cause: bake/ways/shell_ways.py:94-103 (_spot) looks only at the doorways of the lower room (the upper room gives wall depths only, :121-123), so a ladder or stairs can land on the threshold of a doorway of the room above. Today's cases, same spot on base and on 77d20713b9: 112320 (hole on the threshold of its north doorway to 112321), 4020, 37847, 38112, 112172. Mending it moves ways that FIX.1355 does not judge, so it is its own rule. Acceptance: no final way spot of any of these five rooms lies on a doorway of either room it joins (a test on the kept store or a made-up pair, red on today's code); a room with no free corner says so (refusal) instead of keeping the first corner. Source: checks/morning/REVIEW-STAIRS.md (findings 1, 5) and SECOND LOOK point 2.

## Independent review 2026-12-25 · 1d3cf08ac788 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-25
- sha: 1d3cf08ac788
- verdict: land
- check: test_way_doorways.py
- remaining: 17 ground stairs (ground_ends.py never asks for doorways) and about 8 more; pictures of 13253 up and 13254 up after the bake
- source: storage/topics/bugfixing-1224b/review-independent-979.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Seen in the new world

2026-12-26, world of nb1226, pictures storage/rented/results/tmp-bf-nobake-on-main-1226-1226-164928-549136/pics/h*.png. 112172: the way down stands on the closed west side now, away from its only doorway (north). 37847: the way down still stands about 2 units beside the middle of the hidden panel in the north wall, so it may overlap the edge of that doorway: to be measured on the new world's ways data, with 4020, 38112 and 112320. 13253 and 13254: no stair on the path. Not a proof of 'none on the whole map'; the review's 17 ground stairs and about 8 more are still open.

## Audit against git 2026-12-27

Checked against git: c3415e17a2 (fix/bugfixing-joint-1225j) is part of origin/main da3e28cd31, so the stage handed-over was out of date and is cleared. The landing left it because it settles only `Fixes:` trailers. The ticket stays open: its acceptance is still to be judged. It was with Bugfixing, who can pick it up again for what is left. Its last stage note was: in package nb1226 (13:00, 26 Dec)
