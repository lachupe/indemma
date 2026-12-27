---
id: "FIX.2104"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "117690 shows its house in a picture; small_town_smoke green"}
topic_plan: "self"
fast_check: "tests/small_town_smoke.gd"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "f1e428f85dc0", "verdict": "land", "check": ["masonry_rule_smoke"], "remaining": "After the found refresh and bake: mume:12574319 gone from facts.masonry, small_town_smoke green, a picture of 117690.", "source": "storage/topics/bugfixing-1224b/review-independent-85.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227v@dd3de27944"
worktree: "mume3d-bf-2017"
stage_note: "In the joint bake branch; needs the found refresh, then a picture of 117690 and small_town_smoke green."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2017", "branch": "fix/bugfixing-joint-1227v@dd3de27944", "started": "2026-12-27T20:10:45Z"}
---

# FIX.2104 — Bree: A Small House 117690 draws no house, the cave shell takes it (masonry drawer "shell" after the found refresh)
## Goal and scope

Request: found with the second bake: 117690, A Small House in Bree, draws no house, because the found refresh calls its masonry shell.
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- 117690 is built as a house and its house stands; no other room of the refresh changed from built to shell without its words (list).
- tests/small_town_smoke.gd is back in tier map without the parked comment and green after the bake.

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

## Cause, found in the nb3-1227 gate

found.json refresh 132cb7c1f0 gives mume:12574319 (room 117690, A Small House, Bree, wall_kit finish_green_board) a masonry drawer "shell". The cave shell then draws the room and FIX.1887 gives it no house record, so no house stands there. tests/small_town_smoke.gd answers "refused 117690"; it is parked (user 2026-12-27: "GO without it, we need bake to land asap"). Fix in the next bake: the found/masonry reading must say built (wakes layout and cave shell); then set the smoke back to tier map and drop the parked comment.

## Independent review 2026-12-27 · f1e428f85dc0 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: f1e428f85dc0
- verdict: land
- check: masonry_rule_smoke
- remaining: After the found refresh and bake: mume:12574319 gone from facts.masonry, small_town_smoke green, a picture of 117690.
- source: storage/topics/bugfixing-1224b/review-independent-85.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

27 Dec: in fix/bugfixing-joint-1227v @ dd3de27944 for tonight's bake, by way of the laptop's joint branch. Landing gate there: one red, small_town_smoke (117690), expected until the found refresh and the bake.
