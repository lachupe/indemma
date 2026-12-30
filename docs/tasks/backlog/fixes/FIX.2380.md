---
id: "FIX.2380"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "A control freed before it is taken logs no engine error"}
topic_plan: "self"
fast_check: "ui_sounds_smoke"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a6b6b4893fa54d056 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "595e56391ad3", "verdict": "land", "check": ["ui_sounds_smoke"], "source": "storage/topics/bugfixing-1230/review-300.md", "topic": {}, "recorded_by": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a"}
implementers: ["2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "Bugfixing"]
stage: "handed-over"
branch: "fix/2380-small-faults-1230@595e56391a"
worktree: "mume3d-bf-2380"
stage_note: "ready for the coordinator, 0.6.1"
assignment: {"session": "2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2380", "branch": "fix/2380-small-faults-1230@595e56391a", "started": "2026-12-30T08:19:20Z"}
---

# FIX.2380 — ui_sounds: a control freed before its deferred take() logs an engine error
## Goal and scope

Request: The bug-fixing session, 2026-12-30: inventory_smoke logs an engine error when a control is freed before UiSounds takes it.
Outcome: No engine error is logged when a control goes before its sounds are connected.

## Acceptance

- A control freed right after it is added logs no engine error.
- Buttons, tabs and windows added later still sound.

## Validation

ui_sounds_smoke, inventory_smoke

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

## Found 2026-12-30

inventory_smoke logs 'Node(ui_sounds.gd)::take: Cannot convert argument 1 from Object to Object': on_added() defers take(node: Node) and the control is freed before it runs. Harmless in play, same on main. Defer with the instance id instead.

## Independent review 2026-12-30 · 595e56391ad3 · Opus reviewer a6b6b4893fa54d056 (independent, read only)

- reviewer: Opus reviewer a6b6b4893fa54d056 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 595e56391ad3
- verdict: land
- check: ui_sounds_smoke
- source: storage/topics/bugfixing-1230/review-300.md
- recorded_by: 2ef2dce9-12ea-521d-a6d5-ba6a85ddda7a
