---
id: "FIX.2372"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "A way across flags, marble and dwarven floors shows no dark band"}
topic_plan: "self"
fast_check: "floor_pictures_smoke"
deep_check: "landing gate"
track: "Bugfixing"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "in-progress"
branch: "fix/2372-dark-ways-1230"
worktree: "mume3d-bf-2372"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2372", "branch": "fix/2372-dark-ways-1230", "started": "2026-12-30T05:59:52Z"}
---

# FIX.2372 — A paved way across flags, marble or dwarven floors may show as a dark band
## Goal and scope

Request: left over from FIX.1450, review 175 of 2026-12-30 (from the code, not yet seen on a picture).
A paved way across a floor of flags, marble, broken flags, the two dwarven floors or picture grass mixes in the picture's black
slot colour (src/runtime/rooms/floor_slots.gd, `slots_of()`). FIX.1450 cured it for boards and rushes only.
Outcome: no way across a floor is darker than its stones and the floor beside it.

## Acceptance

- Count the rooms per floor kind where a way takes a black slot colour, and look at one picture of each kind first. No dark band to see: close it.
- One rule for all kinds, so `BOARDED_FLOOR_KINDS` can go if it is no longer needed; a check red before the cure.
- Capture rooms: name one per floor kind from the count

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
