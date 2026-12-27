---
id: "FIX.2022"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "the answer is the same during and after a room's build"}
topic_plan: "self"
fast_check: "a smoke red before the cure"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "1277dedc020b", "verdict": "land", "check": ["cave_floor_holes_smoke"], "remaining": "the smoke does not cover an ordinary way, a storey change or a rebuild after the find; gather time not measured", "source": "storage/topics/bugfixing-1224b/review-independent-59.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1227e@60b245105de838541e4051ca06c0c6c45f4d0860"
worktree: "mume3d-bf-1770"
stage_note: "Landing gate PASSED on this SHA (7 of 7 smokes, 26 of 26 Python, bake fresh); reviewed."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/bugfixing-nobake-1227e@60b245105de838541e4051ca06c0c6c45f4d0860", "started": "2026-12-27T07:55:36Z"}
---

# FIX.2022 — A cave wall's opening may be cut for a way the player has not found, when the room is drawn again after its build (cave_shell_draw.cut_holes skips the unknown-way check)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- An unfound way is never cut into a cave wall, at the build or at any later redraw.
- Once found, the opening is there.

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

## Finding

From FIX.1747 (storage/topics/bugfixing-1224b/1747-findings.md, reader 11), by reading the code only, not seen on screen: cut_holes asks 'view.room_build != null and ... way_unknown'; after end_build() room_build is null and the check is skipped. First prove whether any runtime path reaches it after the build and whether a hidden way then shows. ADR 0504: a hidden way is never given away; when the state is not known the answer must be 'hidden'.

## Proven

The leak was real: every built room skipped the question, so an unfound secret way down cut a hole into a cave's floor (a floor, not a wall as the title says); up to 57 of 463 secret ways down. Cured at 1277dedc02 (fix/2022-unknown-way-cut-1227); findings storage/topics/bugfixing-1224b/2022-findings.md.

## Independent review 2026-12-27 · 1277dedc020b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 1277dedc020b
- verdict: land
- check: cave_floor_holes_smoke
- remaining: the smoke does not cover an ordinary way, a storey change or a rebuild after the find; gather time not measured
- source: storage/topics/bugfixing-1224b/review-independent-59.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
