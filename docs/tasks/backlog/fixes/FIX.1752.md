---
id: "FIX.1752"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "fix-1752"
verification: {"test": "WindowPlace.popup() with Vector2i(W, 0) on autowrap AcceptDialogs (MapRequestsPage, DataProgramDialog, RequestPictureDialog) measures wrapped height at the target width W and clamps inside the viewport region."}
worker_size: "small"
topic_plan: "docs/plan/testing-track.md"
fast_check: "tests/window_place_popup_smoke.gd"
deep_check: "No extra deep check beyond window_place_popup_smoke"
track: "Testing track"
review: {"reviewer": "indemma-reviewer subagent 5e0e950b", "day": "2026-12-25", "sha": "b94342162cff", "verdict": "land", "check": ["window_place_popup_smoke"], "source": "subagent 5e0e950b-08c6-461c-9415-99b8a62e936d", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Testing track", "fix-1752", "indemma-fixer subagent 352b0c40"]
stage: "handed-over"
branch: "fix/1752-popup-autowrap-size@b94342162cffe4610414698e20097784e6a1ee39"
worktree: "mume3d-fix-1752"
stage_note: "ready for coordinator; review LAND (window_place_popup_smoke) recorded"
assignment: {"session": "fix-1752", "name": "fix-1752", "machine": "archalpha", "worktree": "mume3d-fix-1752", "branch": "fix/1752-popup-autowrap-size@b94342162cffe4610414698e20097784e6a1ee39", "started": "2026-12-25T22:31:56Z"}
---

# FIX.1752 — WindowPlace.popup sizes autowrap AcceptDialogs (MapRequestsPage, DataProgramDialog) to 55-136 px wide and 2600-4600 px tall
## Goal and scope

Request: Caught during Testing track roadmap step 4 headless layout audit (2026-12-25): `MapRequestsPage` opened at `55 × 4597` px and `DataProgramDialog` opened at `136 × 2642` px.
Outcome: Fix `WindowPlace.popup()` (`src/runtime/hud/window_place.gd`) so dialogs with `dialog_autowrap = true` and `wanted = Vector2i(W, 0)` (including `MapRequestsPage`, `DataProgramDialog`, `RequestPictureDialog`) apply the target width `W` (clamped to the available viewport region) *before* measuring wrapped content height, set `min_size`/size appropriately so Godot's `AcceptDialog` does not collapse back to 55–136 px wide, and clamp the final popup `Rect2i` inside the available viewport region.
Depends on: none
Constraints: Preserve all existing `WindowPlace.popup()` callers (`FindsShare`, `ClientDocsDialog`, `InventoryWindow`, `GroupFrames`, `MapRequestsPage`, `DataProgramDialog`, `RequestPictureDialog`); no comments in changed code; add `.uid` for any new test script.

Fact and owner: <fact id from docs/contracts/facts.json and its owner (`tools/facts.py who FILE|WORD`); "new: ID" adds the row>

## Acceptance

- Opening `MapRequestsPage`, `DataProgramDialog` (joined and unjoined), and `RequestPictureDialog` via `WindowPlace.popup()` at 1280×720 and 1600×900 produces a reasonable width (>= 400 px, <= viewport width) and height (<= viewport height), never 55×4597 or 136×2642.
- `WindowPlace.popup()` with an explicit `(W, H)` or `Vector2i.ZERO` continues to size and center dialogs inside the viewport region.

## Validation

- `tests/window_place_popup_smoke.gd`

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

## Independent review 2026-12-25 · b94342162cff · indemma-reviewer subagent 5e0e950b

- reviewer: indemma-reviewer subagent 5e0e950b
- day: 2026-12-25
- sha: b94342162cff
- verdict: land
- check: window_place_popup_smoke
- source: subagent 5e0e950b-08c6-461c-9415-99b8a62e936d
- recorded_by: unregistered
