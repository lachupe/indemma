---
id: "FIX.1745"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "fix-1745-game-hands"
verification: {"test": "GameHands.type_into fills TextEdit/CodeEdit as well as LineEdit, press_button prefers exact button text match over substring/tooltip, and press_button/buttons can press open PopupMenu items by name."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/inspector_smoke.gd"
deep_check: "Headless stand-in play session testing press Info, menu item press, and multi-line type"
track: "Testing track"
implementers: ["Testing track", "fix-1745-game-hands", "indemma-fixer subagent 5e86bcf5"]
review: {"reviewer": "indemma-reviewer subagent 1e60d3c5", "day": "2026-12-25", "sha": "5c298675d06c", "verdict": "land", "check": ["inspector_smoke"], "source": "subagent 1e60d3c5-fc81-4a33-b77f-a7ac971b4362", "topic": {}, "recorded_by": "unregistered"}
stage: "baking"
branch: "fix/1745-game-hands"
worktree: "mume3d-fix-1745"
stage_note: "package nl1915"
assignment: {"session": "fix-1745-game-hands", "name": "fix-1745-game-hands", "machine": "archalpha", "worktree": "mume3d-fix-1745", "branch": "fix/1745-game-hands", "started": "2026-12-25T18:01:39Z"}
---

# FIX.1745 — GameHands: type supports TextEdit, press prefers exact button text, and open PopupMenu items can be pressed by name
## Goal and scope

Request: Testing track roadmap step 3 (2026-12-25): "`type` fills one-line fields only; `press Info` presses 'Room info settings'; menu items cannot be pressed by name."
Outcome: In `src/runtime/app/game_hands.gd`:
1. `type_into`: support `TextEdit` (including `CodeEdit`) in addition to `LineEdit`, matching against placeholder/text, focusing it, setting `text`, and emitting `text_changed`.
2. `press_button`: prefer an exact case-insensitive match on `button.text` (trimmed) over substring/tooltip matches (while still preferring popup/non-root viewports when matching).
3. `buttons` / `press`: detect visible `PopupMenu` items so open menu items are listed and can be pressed by name (emitting `id_pressed` / `index_pressed` or clicking the item rect and hiding the popup, matching exact text first then substring).
Depends on: none
Constraints: Preserve existing `GameHands` commands and `tests/inspector_smoke.gd`; no comments in changed code.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- `type HINT|TEXT` fills a visible `TextEdit` / `CodeEdit` (as well as `LineEdit`) and emits `text_changed`.
- `press Info` when both `"Info"` and `"Room info settings"` are visible presses `"Info"` (exact text match wins over substring/tooltip).
- When a `PopupMenu` is visible, `buttons` lists its enabled/disabled items and `press <item>` activates the matching menu item by name.

## Validation

- `tests/inspector_smoke.gd`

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

## Independent review 2026-12-25 · 5c298675d06c · indemma-reviewer subagent 1e60d3c5

- reviewer: indemma-reviewer subagent 1e60d3c5
- day: 2026-12-25
- sha: 5c298675d06c
- verdict: land
- check: inspector_smoke
- source: subagent 1e60d3c5-fc81-4a33-b77f-a7ac971b4362
- recorded_by: unregistered
