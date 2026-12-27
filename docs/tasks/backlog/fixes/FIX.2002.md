---
id: "FIX.2002"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "8466 north and 3157 north: the mouth stands where the way leaves"}
topic_plan: "self"
fast_check: "tests/cave_mouths_smoke.gd"
deep_check: "tests/cave_mouths_smoke.gd"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "d8262e9cb12e", "verdict": "land", "check": ["cave_mouths_smoke"], "remaining": "8466 north stays 6 units inside its side (dry, in line), the same before and after; 3157 north still has 10 wet points, older than this change; runtime code only, no bake for this change itself", "source": "storage/topics/bugfixing-1224b/review-independent-54.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
requests: []
dropped_requests: ["FIX.1989"]
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-joint-1227t@e98516c1f13c040a221b9ddfeb6e5ed9612a143a"
worktree: "mume3d-bf-1787"
stage_note: "Third batch; also in fix/bugfixing-nobake-1227f if that lands first."
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-1787", "branch": "fix/bugfixing-joint-1227t@e98516c1f13c040a221b9ddfeb6e5ed9612a143a", "started": "2026-12-27T08:23:18Z"}
---

# FIX.2002 — Cave mouths beside water are moved off the side their way leaves by (8466 north by 6, 3157 north by 1)
## Goal and scope

Request: found by the bug fixing session on 2026-12-27 while studying FIX.1989; no words of the user.
Outcome: a cave mouth beside water stands on the side its way leaves by, and dry.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Every cave mouth that stands at a room's side stays in line with that side's way: 0 moved along the side by off_water() on the whole map (8466 north and 3157 north named).
- No mouth stands in water that did not before; the count before and after is given.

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

## Found while studying FIX.1989

off_water in src/runtime/world/model_footing.gd moves side-stood cave mouths off their side: 8466 north by 6 units, 3157 north by 1. Red test: cbc5308cb423f26573890806055076661f430bda on fix/1989-exit-under-bridge-1227 (its Root trailer names FIX.1989 wrongly: reuse the test, not the commit).

## Independent review 2026-12-27 · d8262e9cb12e · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: d8262e9cb12e
- verdict: land
- check: cave_mouths_smoke
- remaining: 8466 north stays 6 units inside its side (dry, in line), the same before and after; 3157 north still has 10 wet points, older than this change; runtime code only, no bake for this change itself
- source: storage/topics/bugfixing-1224b/review-independent-54.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Correction after review 54

8466 north was never moved aside: it stands dry, straight before its way, 6 units inside its side, the same before and after this change. Only 3157 north changes (0.7 aside to 0). 3157 is an underwater room and keeps 10 wet points; that is older than this change. The change is runtime code and needs no bake of its own; it goes with the third batch because its branch stands on the second. The two reds of rules_build_smoke are the same names and numbers on a branch without this change.

## Request link 2026-12-27

only quoted: the red test's commit carried that id by mistake (requests none. dropped FIX.1989, which held camera in room 1384 at 593.65:16.41:668.48:352:55.9)
