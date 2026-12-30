---
id: "FIX.2354"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "Bugfixing"
track: "Bugfixing"
verification: {"scenario": "an item operation ending during the refresh's read asks the carried list again"}
topic_plan: "self"
fast_check: "quiet_room_smoke"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer a7dbdd863452399d2 (independent, read only)", "model": "opus", "day": "2026-12-30", "sha": "6d24088bdeb3", "verdict": "land", "check": ["quiet_room_smoke"], "source": "storage/topics/bugfixing-1224b/review-independent-173.md", "topic": {}, "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
implementers: ["Bugfixing", "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"]
stage: "handed-over"
branch: "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59"
worktree: "mume3d-bf-2354"
stage_note: "In the no-bake branch, landing gate green; PLEASE LAND sent 2026-12-30"
assignment: {"session": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737", "name": "Bugfixing", "machine": "archalpha", "worktree": "mume3d-bf-2354", "branch": "fix/bugfixing-nobake-1230b@9f91290b0a373dc6a2d3244a2ecbabd80042bf59", "started": "2026-12-30T02:08:36Z"}
---

# FIX.2354 — An item action during a hidden room read can leave the carried list unrefreshed
## Goal and scope

Request: found 2026-12-29 by review 172 by reading (storage/topics/bugfixing-1224b/review-independent-172.md); not reported by a player.
Outcome: an item action that ends while the inventory window's own quiet read is out refreshes the carried list as at any other time.
Depends on: FIX.2290
Constraints: inventory.gd: _recovery_command stays set while the refresh's quiet read is out (4f63dac24e). Fill, look in and the item actions clear only _recovery_commands, use clears neither; the completed handler then takes the action for the refresh's step. Suggested: dispatch() and dispatch_all() clear _recovery_command when the command differs from it.

## Acceptance

- A test red before the cure: with a refresh's room or equipment read out, a wear, a fill and a use each end, and the carried list is asked again.
- quiet_room_smoke and inventory_actions_smoke stay green; the equipment read's own step is covered as well.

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

## Decisions and evidence

30 Dec: found by reading, only filling a lantern reaches this fault; wearing and using an item do not.

## Independent review 2026-12-30 · 6d24088bdeb3 · Opus reviewer a7dbdd863452399d2 (independent, read only)

- reviewer: Opus reviewer a7dbdd863452399d2 (independent, read only)
- model: opus
- day: 2026-12-30
- sha: 6d24088bdeb3
- verdict: land
- check: quiet_room_smoke
- source: storage/topics/bugfixing-1224b/review-independent-173.md
- recorded_by: aa55e664-a0ca-5ae3-9c90-6bfe7efdd737
