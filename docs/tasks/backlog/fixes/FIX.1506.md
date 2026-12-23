---
id: "FIX.1506"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "mume-9f"
verification: {"test": "A made-up glade beside a temple is under the open sky"}
topic_plan: "self"
fast_check: "test_sky_rule.py"
deep_check: "tools/quick_gate.sh --landing"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "mume-9f"]
stage: "in-progress"
branch: "fix/1506-glade-sky-1223"
worktree: "mume3d-bf-1506"
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "mume-9f", "machine": "archalpha", "worktree": "mume3d-bf-1506", "branch": "fix/1506-glade-sky-1223", "started": "2026-12-23T22:26:08Z"}
---

# FIX.1506 — The Dreary Glade beside Fornost's Circular Temple (116183) stands under a roof
## Goal and scope

Request: none from the user; found 2026-12-22.
Outcome: 116183 The Dreary Glade beside Fornost's Circular Temple stands under the open sky, by a rule and not by its number.
Depends on: none
Constraints: none beyond AGENTS.md

Fact and owner: room.sky; tools/facts.py who bake/room_rules/room_facts/sky.py

## Acceptance

- 116183 is under the open sky.
- Every other room whose sky answer changes is listed with its words and is right.

## Validation

- `test_sky_rule.py`: a Python test on a made-up glade beside a temple.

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

## Note 2026-12-23

Diagnosis 2026-12-23: 116183 carries NO_SUNDEATH and INDOORS, so the sky rule roofs it, as the user decided on 2026-10-09 and 10-10 ('the sun flag always wins'; Dreary Glade is named among the rooms not written open for it). No fault of the rule; no code change. Its words do describe a garden court. It would need the user's word to change.
