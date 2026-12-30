---
id: "FIX.2394"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
track: "Bugfixing"
verification: {"scenario": "A node freed before its deferred call logs no engine error"}
topic_plan: "self"
fast_check: "ui_sounds_smoke"
deep_check: "landing gate"
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
landed: "f62c16b5a169 2026-12-30"
landed_work: "a637e7c5743d"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "e2d0b0b5c2c4", "verdict": "land", "check": ["group_window_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-183.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "landed": "f62c16b5a169 2026-12-30"}
user_word: {"quote": "Close all landed tickets.", "day": "2026-12-30", "source": "the user to the Bugfixing session", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-30"
---

# FIX.2394 — A control or room view freed before its deferred call logs an engine error: four more places
## Goal and scope

Request: Found with FIX.2380, 2026-12-30, by reading.
Outcome: A call deferred on a node that is freed first logs no engine error, anywhere in the client.

## Acceptance

- The four places and UiSounds defer by one shared way.
- A check forbids the old form in src/.

## Validation

ui_sounds_smoke, architecture_smoke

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

## Decisions and evidence

Found with FIX.2380, by reading, none seen firing. A typed node argument in call_deferred fails its conversion when the node is freed first, before the callee can test it. Places: src/runtime/features/door_state.gd:118 (dress_view), src/runtime/hud/group_window.gd:174 (ensure_control_visible), src/runtime/hud/room_reader_window.gd:401 and global_reader_window.gd:556 (ReaderPane.scroll_if_ancestor). Wanted: one way to defer a call on a node by its instance id, used at all five, and a check that forbids the old form. No bake.

## Independent review 2026-12-30 · e2d0b0b5c2c4 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: e2d0b0b5c2c4
- verdict: land
- check: group_window_smoke
- source: storage/topics/bugfixing-1224b/review-independent-183.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737

## Decisions and evidence

Merged into fix/bugfixing-nobake-1230e, 7 of 7 green (run fix-bugfixing-nobake-1230e-1230-113315-1011412). The Godot import of that run crashed (signal 11); a run of another branch without this cure crashed the same way a minute later, so it is not this cure.

## Closed by the user, 2026-12-30

> Close all landed tickets.

Source: the user to the Bugfixing session. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
