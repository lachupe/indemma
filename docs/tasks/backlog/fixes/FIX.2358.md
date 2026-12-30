---
id: "FIX.2358"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "Bugfixing"
verification: {"scenario": "each cause of a switch shows one notice with its reason, and one click restores the mode"}
topic_plan: "self"
fast_check: "a smoke over each cause of a switch"
deep_check: "landing gate"
track: "Bugfixing"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "a675da5a3d53", "verdict": "land", "check": ["discovery_notice_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-174.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-2358"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2358", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:08:39Z"}
---

# FIX.2358 — Discovery mode switches on or off without a clear notice, its reason or a way back
## Goal and scope

Request: the user, 29 Dec, through Orga Small: a clear notice with the reason and a one-click way back whenever Discovery mode switches on or off. The user was confused by it today.
Outcome: every switch of Discovery mode, by the menu, a key, a change of profile or character, or at login, says that it switched, why, and offers one click back.
Constraints: ADR 0504 (hidden ways are never given away: the notice names no hidden way or room). The mode stays the profile's own choice; the rules of docs/current/hud-and-input.md, "Discovery mode", do not change.

## Acceptance

- Each switch, whatever caused it, shows one notice: on or off, what the map shows now, and the reason (your click, this character's own setting, a new character).
- One click in the notice restores the mode from before, saved for the same profile.
- No switch shows no notice: a login or character change that leaves the mode as it was stays quiet.
- Clicking back does not start a chain of notices.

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

## Independent review 2026-12-30 · a675da5a3d53 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: a675da5a3d53
- verdict: land
- check: discovery_notice_smoke
- source: storage/topics/bugfixing-1224b/review-independent-174.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
