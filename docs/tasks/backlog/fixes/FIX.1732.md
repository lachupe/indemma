---
id: "FIX.1732"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Testing track"
verification: {"test": "GroupCalls banner and line wrap and clamp within hud.bottom_span above the bottom bars, covering neither the Log nor the lower-right corner at 1280x720 and 1600x900."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/bottom_bars_smoke.gd"
deep_check: "Layout check at 1280x720 and 1600x900; no extra deep check beyond bottom_bars_smoke"
track: "Testing track"
review: {"reviewer": "indemma-reviewer subagent 216c0987", "day": "2026-12-25", "sha": "b31b4bfd584e", "verdict": "land", "check": ["bottom_bars_smoke"], "source": "subagent 216c0987-900c-4904-aba3-1c92ff519cbe", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Testing track", "indemma-fixer subagent 87680ce7"]
stage: "handed-over"
branch: "fix/1732-group-calls-log@c7445e1e19ed467225d7fb7699f0e60294accb27"
worktree: "mume3d-fix-1732"
stage_note: "ready for coordinator; review LAND (bottom_bars_smoke) recorded"
assignment: {"session": "Testing track", "name": "Testing track", "machine": "archalpha", "worktree": "mume3d-fix-1732", "branch": "fix/1732-group-calls-log@c7445e1e19ed467225d7fb7699f0e60294accb27", "started": "2026-12-25T15:15:19Z"}
---

# FIX.1732 — Group calls banner and line centre on the whole screen and can overlap the Log
## Goal and scope

Request: Testing track handover 2026-12-25 — "group calls are centred against the whole screen and may reach the Log (`src/runtime/hud/group_calls.gd`)".
Outcome: Wrap and clamp `GroupCalls` (`banner` and `line` inside `shown`) within `hud.bottom_span` above the bottom bars, matching `ActionNotice` (FIX.1721), so calls and `#show banner` text never overlap the Log or the lower-right status corner at 1280x720 or 1600x900.
Depends on: none
Constraints: Preserve `ActionNotice` stacking above `GroupCalls/Heard` (FIX.1721), centred on the screen where it fits inside `hud.bottom_span`.

## Acceptance

- At 1280x720 and 1600x900, a short or long `GroupCalls` banner or line stays inside `hud.bottom_span` above `hud.bars`, intersecting neither the Log (`console`) nor the lower-right status corner.
- A short call that fits centred on the screen stays centred; a wider one wraps inside `hud.bottom_span` and rises upward.

## Validation

- `tests/bottom_bars_smoke.gd`

## Decisions and evidence

Confirmed 2026-12-25 in `src/runtime/hud/group_calls.gd` and headless Godot (see below).

## Handoff / resume

Updated: 2026-12-25 +0100
Commit: none
Implemented: none
Validation: reproduced on main
Next action: fix in worktree `mume3d-fix-1732`
Blockers / unverified: none

## Confirmed 2026-12-25

Confirmed in src/runtime/hud/group_calls.gd refresh_shown() and headless Godot: shown.position.x = (screen.x - wanted.x) * 0.5 with no autowrap and no clamping to hud.bottom_span (unlike ActionNotice after FIX.1721). At 1422x800 bottom_span=(509.7, 1089.16) and log=[0..497.7, 584..800]; shown.y=728 sits inside the Log's vertical band, so a 56-char banner reaches x=510.0 and any wider banner or narrower screen (1280x720) overlaps the Log.

## Independent review 2026-12-25 · b31b4bfd584e · indemma-reviewer subagent 216c0987

- reviewer: indemma-reviewer subagent 216c0987
- day: 2026-12-25
- sha: b31b4bfd584e
- verdict: land
- check: bottom_bars_smoke
- source: subagent 216c0987-900c-4904-aba3-1c92ff519cbe
- recorded_by: unregistered
