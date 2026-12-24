---
id: "FIX.1665"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FIX.1665 — play_updates_smoke is red on main: its made-up orc has a made-for body since the new creature bodies
## Goal and scope

Request: found by the Bugfixing session, 2026-12-24, by running the smoke on main 719a9e54b3; not a user request.
Outcome: play_updates_smoke tests the hand's choices with creatures no real one is named like. The game is right: "orc" has a made-for body since 2026-12-22 (data/mobs/made_for.json, ADR 0254), which stands over a cleared choice.
Depends on: none
Constraints: test only.

Fact and owner: none new

## Acceptance

- play_updates_smoke passes on main's creature tables.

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
