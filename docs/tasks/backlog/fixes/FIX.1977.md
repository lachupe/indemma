---
id: "FIX.1977"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "No lower course on a shared side ends below the foot of its upper course, counted over the map; 60217 south and 117690 north read closed"}
topic_plan: "self"
fast_check: "test_side_kits.py"
deep_check: "test_side_frames.py and test_side_stretches_census.py on the rented machine; views after the side bake"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "b8b3e6bdfae9", "verdict": "land", "check": ["test_side_kits.py"], "remaining": "after the bake: 60192 beside its arch, 37210 north's corner", "source": "storage/topics/bugfixing-1224b/review-independent-45.md", "held_by": ["Opus reviewer a7dbdd863452399d2 (independent, read only)"], "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601"
worktree: "mume3d-bf-1770"
stage_note: "joint branch, needs bake"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1770", "branch": "fix/bugfixing-joint-1227p@81368e9a0b322b86dfcb18dac594feb23973d601", "started": "2026-12-27T01:37:47Z"}
---

# FIX.1977 — A lower wall under a higher floor stops at one module height and leaves a gap on taller drops
## Goal and scope

Request: found by the FIX.1907 worker on 2026-12-27 while curing the see-through strip under a house over a Bree street; no words of the user.
Outcome: a wall between two rooms whose floors stand far apart closes the side over the whole drop, with no gap under the upper course.
Constraints: ADR 0146 and the FIX.1754/1920/1907 rules in tiers() keep holding; no second wall on a side already closed.

## Acceptance

- No lower course on a shared side ends below the foot of its upper course; recount over the current world, not the old one.
- 60217 south and 117690 north read closed from both rooms in a picture.
- Only sides whose drop is taller than the module change; the list is in the hand-over.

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

## Found while curing FIX.1907

Where the floors of two rooms on a shared side stand far apart, the lower wall course is min(module height, drop) tall (the fronted case of tiers() in bake/side_pieces/side_kits.py, FIX.1754 and FIX.1920). A drop taller than the module leaves a gap under the upper course. An offline lay on an old world counted about 66 keys, mostly underground, e.g. 60217:south|60235:north (floors 0 and 7.667). Related, cause not looked into: 117690 north, both rooms roofed, floor 0.7, the laid course starts at 3.2 on u 0..4 and at 4.35 on the rest. FIX.1907 already covers the whole drop for a house over an open street (housed). Source: storage/topics/bugfixing-1224b/1907-findings.md.

## First part, 2026-12-27

Stacked lower courses are built with FIX.1908 on fix/1907-walls-and-doors-1226 @ 75feaebab4 (in review): keys whose lower course ends below the upper foot fall from 106 to 47 by the worker's offline count. Left: the 47 (most 0.09-0.2 apart; 60192|60196 12.4, not diagnosed) and 117690 north. Source: storage/topics/bugfixing-1224b/1908-findings.md.

## Independent review 2026-12-27 · 75feaebab40a · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 75feaebab40a
- verdict: hold
- check: test_side_kits.py
- remaining: the 47 ways: tiers() still lays one module there; 117690 north
- source: storage/topics/bugfixing-1224b/review-independent-41.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · 15fa67c8012b · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 15fa67c8012b
- verdict: hold
- check: test_side_kits.py
- remaining: stacked corner posts slide into each other: mark the upper course held_up in lay_posts()
- source: storage/topics/bugfixing-1224b/review-independent-43.md
- holders: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Independent review 2026-12-27 · b8b3e6bdfae9 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: b8b3e6bdfae9
- verdict: land
- check: test_side_kits.py
- remaining: after the bake: 60192 beside its arch, 37210 north's corner
- source: storage/topics/bugfixing-1224b/review-independent-45.md
- held_by: Opus reviewer a7dbdd863452399d2 (independent, read only)
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
