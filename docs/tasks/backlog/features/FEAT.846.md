---
id: "FEAT.846"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "Caves check"
verification: {"scenario": "room_steps_smoke passes"}
topic_plan: "self"
fast_check: "room_steps_smoke"
deep_check: "landing gate"
implementers: ["Caves check", "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a"]
stage: "in-progress"
branch: "feat/room-steps-1228"
worktree: "mume3d-room-steps"
assignment: {"session": "ecfab2e5-2453-5c19-84f4-d6d3b7ae532a", "name": "Caves check", "machine": "archalpha", "worktree": "mume3d-room-steps", "branch": "feat/room-steps-1228", "started": "2026-12-28T02:01:58Z"}
---

# FEAT.846 — Step about inside the room (experiment, off by default)
## Goal and scope

Request: <original words and source, including later corrections>
Outcome: <goal, change and exclusions>
Depends on: <IDs if any>
Constraints: <applicable ADR numbers, contract or accepted design and the rule to preserve>

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Off as shipped: Shift with a walking letter takes the step to the next room it always took.
- On, Shift with the walking letters moves the figure on the room's own floor and never off it, round people and furniture; a walk begun inside a bush or a thing gets out of it first.
- Letting Shift go close to a way out, or pushed against the room's edge on that way's side, sends that one step; anywhere else the figure stays.
- A deathtrap or a fall is never offered; losing the keyboard, a place the game has not confirmed and a move not yet answered send nothing.
- The others keep their places; one turns to the player only when they speak with each other or fight.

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

## Request 2026-12-27 and 2026-12-28

The user, 2026-12-27: "Check one totally crazy idea - free walking in the room. Let the char walk in the actual room, normally. May be while holding shift? So you walk in the room and cannot leave it, until you let shift go. You shall not fall and leave the playable area or so. When you enter close enough to the border and let shift go, you leave into the desired next room." The user, 2026-12-28: "Others should not depend on you that much, they should only depend on you in interactions. Talking, fighting. i.e. if you talk to them and they to you, they may turn. Well, build it in experimental way, Do not mention it anywhere much". Built on feat/room-steps-1228: src/runtime/app/room_steps.gd, off by default, switch on the developer page. No Changelog trailer on purpose.
