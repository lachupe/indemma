---
id: "FIX.1450"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A room with a plank or rush floor shows no street setts over it; streets of stone look as before"}
topic_plan: "self"
fast_check: "a reading test of floor_is_street against the floor kinds"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bugfixing"]
stage: "in-progress"
branch: "fix/1491-1494-1450-client-1223"
worktree: "mume3d-bf-tasks"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-tasks", "branch": "fix/1491-1494-1450-client-1223", "started": "2026-12-23T16:59:28Z"}
---

# FIX.1450 — Street setts are painted over planks and rushes in six rooms
## Goal and scope

Request: none from the user; from the advice on FIX.1408 (ADVICE2.md), 2026-12-22.
Outcome: In a room whose floor is laid in planks or rushes the paved road's setts are not painted over that floor. Stone streets stay as they are.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: `src/runtime/world/shaders/terrain_body.gdshaderinc` (`floor_is_street()`)

## Acceptance

- The six rooms with planks or rushes show their floor without setts over it.
- Rooms with flags, setts, tiles, marble or broken paving look as before.

## Validation

- A Python reading test of the shader's question against the floor kinds, failing before the fix.
- A picture of one planks room before and after.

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

## Found 2026-12-22 (Big Stabilization)

terrain_body.gdshaderinc floor_is_street leaves out two kinds of laid floor (planks, rushes). From the advice on FIX.1408 (ADVICE2.md).

## Held 2026-12-23

Held for hand-over until Shader's perf/18 branches, which rework terrain_body.gdshaderinc, have landed; then rebase.
