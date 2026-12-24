---
id: "FIX.1671"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"scenario": "a winding stair that turns the other way keeps its faces outward"}
topic_plan: "self"
fast_check: "landing gate"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer 1671", "day": "2026-12-24", "sha": "73dcc41317fc", "verdict": "land", "check": ["stairs_smoke"], "source": "storage/topics/bugfixing-1223/review-1671.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "worker FIX.1671"]
stage: "handed-over"
branch: "fix/1671-black-spiral-stairs-1224@73dcc41317fc0c011bf4bb933b05467cdbb19b64"
worktree: "mume3d-bf-1671"
stage_note: "No bake. Visible: stone and iron spiral stairs are lit like the stone round them (Grey Havens 1642, 1611, 5615). mirrored() moved to ModelMeshes. FIX.1677 follows on top (down flights and slopes)."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1671", "branch": "fix/1671-black-spiral-stairs-1224@73dcc41317fc0c011bf4bb933b05467cdbb19b64", "started": "2026-12-24T20:48:23Z"}
---

# FIX.1671 — Grey Havens: the spiral stairs at 1642, 1611 and 5615 are drawn black
## Goal and scope

Request: seen in the pictures after the bake nb1233, 2026-12-24 (House kit); see Origin below.
Outcome: A stone spiral stair is lit like the stone around it, whichever way it turns.
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- The cause of the black stairs at 1642, 1611 and 5615 (Grey Havens) is proven, not guessed.
- A winding stair that turns left and one that turns right both have their faces and normals outward; a test fails without the fix.
- Every other place drawn by the same rule is counted.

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

## Origin, 2026-12-24

Seen after the bake nb1233, pictures g1642-play.png and g1611-play.png in storage/topics/feat-633/review-43/claude-1221/after-bake-1224/. A generic grey model; the blackness may come from mirroring (a guess, not proven). Probably no bake. Triage: storage/topics/feat-633/review-43/claude-1221/after-bake-triage-1224.md

## Independent review 2026-12-24 · b6c5f44dcbf9 · fresh reviewer 1671

- reviewer: fresh reviewer 1671
- day: 2026-12-24
- sha: b6c5f44dcbf9
- verdict: land
- check: stairs_smoke
- source: storage/topics/bugfixing-1223/review-1671.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5

## Count and cause, 2026-12-24

Cause proven from the engine's source, see FIX.1677 and storage/topics/bugfixing-1223/review-1671.md. The rule of the spirals covers 203 winding exits (175 stone, 18 wood, 10 iron); the stone and iron ones wear the model. The ordinary down flights, down slopes and the causeway corner have the same fault: FIX.1677. The repaired stair has not been seen on screen yet: 1642 up, the camera of g1642-play.png, when a picture run goes there anyway.

## Independent review 2026-12-24 · 73dcc41317fc · fresh reviewer 1671

- reviewer: fresh reviewer 1671
- day: 2026-12-24
- sha: 73dcc41317fc
- verdict: land
- check: stairs_smoke
- source: storage/topics/bugfixing-1223/review-1671.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
