---
id: "FIX.2448"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"
verification: {"scenario": "room_steps_smoke: letting go at the east and south ways, at a brink and in the live game stays and sends nothing", "live": "the user walks to a way out with Shift and lets go"}
topic_plan: "self"
fast_check: "room_steps_smoke"
deep_check: "landing gate"
track: "Bugfixing"
review: {"reviewer": "indemma-reviewer a6ffd2fea17ce9c9e", "model": "opus", "day": "2026-12-30", "sha": "4f9dca693927", "verdict": "land", "check": ["room_steps_smoke"], "source": "<storage>/topics/room-steps/review.md", "topic": {}, "recorded_by": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"}
implementers: ["ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"]
stage: "handed-over"
branch: "fix/room-steps-stay-1230@4f9dca6939"
worktree: "mume3d-steps-stay"
stage_note: "ready for coordinator, no bake"
assignment: {"session": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a", "name": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a", "machine": "archalpha", "worktree": "mume3d-steps-stay", "branch": "fix/room-steps-stay-1230@4f9dca6939", "started": "2026-12-30T22:41:17Z"}
---

# FIX.2448 — Letting go of Shift after walking about never leaves the room
## Goal and scope

Request: the user, 2026-12-30: "Oooooh, it works, but remove, remove, remove going to the NEXT room, when releasing shift+W
I have no idea how many people will use it to come to the edge of the death trap". This replaces their wish of 2026-12-27
(FEAT.846: "When you enter close enough to the border and let shift go, you leave into the desired next room").
Outcome: a walk about ends where the figure stands; letting go of Shift or a letter never takes a step and sends nothing.
Constraints: with the switch off nothing changes.

Fact and owner: none new; `src/runtime/app/room_steps.gd` loses the way out, its letter and all that chose it.

## Acceptance

- Walked up to a side with a way, letting go stays in the room, in the live game too, and nothing is sent.
- The same at the brink of a death trap.
- No letter marks a way out while walking about.
- A walk that cannot start says why though arrival notices are switched off.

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

## Independent review 2026-12-30 · 4f9dca693927 · indemma-reviewer a6ffd2fea17ce9c9e

- reviewer: indemma-reviewer a6ffd2fea17ce9c9e
- model: opus
- day: 2026-12-30
- sha: 4f9dca693927
- verdict: land
- check: room_steps_smoke
- source: <storage>/topics/room-steps/review.md
- recorded_by: ecfab2e5-2453-5c19-84f4-d6d3b7ae532a
