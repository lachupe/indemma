---
id: "FIX.1665"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"test": "play_updates_smoke passes"}
topic_plan: "self"
fast_check: "play_updates_smoke"
deep_check: "landing gate"
implementers: ["8b106d6d-3a5f-5385-ba46-db3b17e390f5", "Bug fix tickets", "Bugfixing session"]
landed: "fcd28eba5ea7 2026-12-24"
landed_work: "fcd28eba5ea7"
review: {"reviewer": "fresh reviewer FIX.1665", "day": "2026-12-24", "sha": "fcd28eba5ea7", "verdict": "land", "check": ["play_updates_smoke"], "source": "storage/topics/bugfixing-1223/review-1665.md", "topic": {}, "recorded_by": "8b106d6d-3a5f-5385-ba46-db3b17e390f5", "landed": "fcd28eba5ea7 2026-12-24"}
proven: "419bb6a01857 2026-12-24 play_updates_smoke"
proof_landing: "fcd28eba5ea7 2026-12-24"
closed: "2026-12-24"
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
