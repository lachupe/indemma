---
id: "FIX.1931"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "01a2b318-4a37-79e0-95ef-ec1dca0e0de5"
requests: ["FEAT.633"]
stage: "in-progress"
branch: "fix/beorn-far-1931"
worktree: "mume3d-beorn-far-1931"
assignment: {"session": "01a2b318-4a37-79e0-95ef-ec1dca0e0de5", "name": "01a2b318-4a37-79e0-95ef-ec1dca0e0de5", "machine": "archalpha", "worktree": "mume3d-beorn-far-1931", "branch": "fix/beorn-far-1931", "started": "2026-12-26T16:06:08Z"}
implementers: ["01a2b318-4a37-79e0-95ef-ec1dca0e0de5"]
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-27", "sha": "2216b9b13767", "verdict": "land", "check": ["far_levels_smoke"], "remaining": "Lands as fix/far-models-1227b with its stand-in rows", "source": "storage/topics/bugfixing-1224b/review-independent-53.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
verification: {"scenario": "far models of Beorn's farm within budget and true to width"}
topic_plan: "self"
fast_check: "a test red before the cure"
deep_check: "landing gate"
---

# FIX.1931 — Beorn farm far models exceed the triangle budget and lose furniture width
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The barn, byre and shed use at most 300 triangles at their far level, with the same authored proportions, roof distinction and doorway.
- The pillar and sleeping platform keep their authored X width and Z depth at reduced detail; the radius used for placement remains half the X width.

## Validation

tests/test_beorn_farm.py, tests/test_beorn_interior.py and far_levels_smoke verify authored triangles and dimensions. Run the Godot smoke at coordinator review after release.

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

## Release follow-up

Board e88658e21af2 on main b067bc51a2: far_levels_smoke fails five times on Beorn farm. Barn/byre/shed far level 768/540/516 tris over 300, pillar and sleeping platform widths. Restore model fidelity within unchanged limits. No landing before release.

## Geometry and clearance

Independent static recheck passed at 2216b9b137. Integrated de32399151 for the next seven towns batch after release. Gables reach both slopes on all six ends. Far triangles barn 228, byre 216, shed 216. Long pieces retain X radius check with Z length checked separately in line with PropPlan. All 52 Beorn Python tests passed. Godot registry and far_levels_smoke pending.

## Independent review 2026-12-27 · 2216b9b13767 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-27
- sha: 2216b9b13767
- verdict: land
- check: far_levels_smoke
- remaining: Lands as fix/far-models-1227b with its stand-in rows
- source: storage/topics/bugfixing-1224b/review-independent-53.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
