---
id: "FIX.2314"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "routes of the 126 ends start on the drawn steps"}
topic_plan: "self"
fast_check: "a route test red before the cure"
deep_check: "landing gate and the bake"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-29", "sha": "57b5de319fa5", "verdict": "land", "check": ["way_mouth_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-158.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/2314-stair-route-1229-bake@57b5de319fa572e4645fdd0a47d840f92bb76298"
worktree: "mume3d-bf-2251"
stage_note: "Bake: way_shape.gd is in the code lists of steps 8g and 8t; neither calls route(), output does not change. Gate --landing passed on this SHA. Review 158 LAND."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2251", "branch": "fix/2314-stair-route-1229-bake@57b5de319fa572e4645fdd0a47d840f92bb76298", "started": "2026-12-29T13:35:00Z"}
---

# FIX.2314 — On long and very short stairs the figure walks beside the steps or through the far floor
## Goal and scope

Request: found 2026-12-29 by the House kit partner (HKP-P3L-1, storage/topics/house-kit-proofread-1229/findings.md); read again in the code by the Bugfixing session.
Outcome: WayShape.route() follows the height the way was baked with (reach_of), as hatch() and the drawn steps do.
Depends on: none
Constraints: src/shared/map/way_shape.gd is a bake input: goes with a bake. The Python twin, if there is one, changes alike.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Of the 126 drawn ends whose reach differs from one storey by more than 0.5 m, every route starts on the drawn steps (102599 up, 1803 up; red before).
- None of the 12 flights shorter than 2.3 m starts past the far floor (101155 down, 116347 up, 4981 down; red before).
- Routes of ordinary flights stay as they are.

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

## Independent review 2026-12-29 · 57b5de319fa5 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-29
- sha: 57b5de319fa5
- verdict: land
- check: way_mouth_smoke
- source: storage/topics/bugfixing-1224b/review-independent-158.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
