---
id: "FIX.1665"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bug fix tickets"
verification: {"test": "play_updates_smoke passes"}
topic_plan: "self"
fast_check: "play_updates_smoke"
deep_check: "landing gate"
review: {"reviewer": "fresh reviewer FIX.1665", "day": "2026-12-24", "sha": "fcd28eba5ea7", "verdict": "land", "check": ["play_updates_smoke"], "source": "storage/topics/bugfixing-1223/review-1665.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5"}
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing session"]
stage: "handed-over"
branch: "fix/1665-play-updates-orc-1224@fcd28eba5ea7affeb1a6326bbc6815c67f2fd52c"
worktree: "mume3d-bf-1665"
stage_note: "Gate PASSED on the tip (gate-1665.log); handover_check ok; reviewed LAND. Test only, no bake."
assignment: {"session": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "name": "Bug fix tickets", "machine": "archalpha", "worktree": "mume3d-bf-1665", "branch": "fix/1665-play-updates-orc-1224@fcd28eba5ea7affeb1a6326bbc6815c67f2fd52c", "started": "2026-12-24T18:09:37Z"}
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

- `play_updates_smoke`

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

## Independent review 2026-12-24 · fcd28eba5ea7 · fresh reviewer FIX.1665

- reviewer: fresh reviewer FIX.1665
- day: 2026-12-24
- sha: fcd28eba5ea7
- verdict: land
- check: play_updates_smoke
- source: storage/topics/bugfixing-1223/review-1665.md
- recorded_by: 8b106d6d-3a5f-5385-ba46-db3b17e390f5
