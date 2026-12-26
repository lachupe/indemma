---
id: "FIX.1888"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Small fixes"
verification: {"test": "startup_monitor_smoke, startup_in_game_smoke, loading_panel_let_in_hidden_smoke, scripts_compile_smoke"}
worker_size: "small"
topic_plan: "self"
fast_check: "startup_monitor_smoke"
deep_check: "rented.sh gate"
requests: ["FEAT.796"]
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "inherit", "day": "2026-12-26", "sha": "7e10fc3343ff", "verdict": "land", "check": ["startup_monitor_smoke", "startup_in_game_smoke", "loading_panel_let_in_hidden_smoke", "scripts_compile_smoke"], "source": "storage/small-fixes-1225/review-loading-cleanup.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "fix/loading-details-1226@7e10fc3343ffd64091cfabbec3e82de5aba12e3f"
worktree: "mume3d-loading-cleanup"
stage_note: "reviewed LAND, 4/4 smokes + gate green on vast-9950x, sent to coordinator"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-loading-cleanup", "branch": "fix/loading-details-1226@7e10fc3343ffd64091cfabbec3e82de5aba12e3f", "started": "2026-12-26T11:39:09Z"}
---

# FIX.1888 — Start-up bar and details: drop time-left estimates and unify step list in execution order
## Goal and scope

Request: the user, 2026-12-26 (chat, with screenshot): "Mmm, I do not really like the \"time left\" in details and small bar, when loading. It does not work well, so better remove it. In details dialog, the parts \"you can move\" and \"you cannot move\", do they work? Better put them all together, because, see the screenshot - opening view takes the last step?"
Outcome: remove all `"time left"` / `"estimating…"` / `"~... s"` estimates from `StartupMonitor` and `LoadingPanel`, and merge `StartupDetails` into one chronological step list (`boot..edges`, `models`, `graphics`, `view`, `minimap..horizon`, plus `Renderer` footer).
Depends on: FEAT.796 (landed `3bce681a567d`).
Constraints: keep `"part": SETTLING` on `models`/`graphics` and `"part": LOADING` on `boot..edges,view` so `begin("view")`, `headline()`, and `check_real_load()` keep their existing semantics.

Fact and owner: start-up progress display (`StartupMonitor` / `LoadingPanel`).

## Acceptance

- Neither the small loading bar clock nor the Start-up details summary/rows display `"left"`, `"estimating…"`, or `"~... s"` estimates.
- The Start-up details dialog shows one unified `Steps` list with all 16 non-renderer steps in true execution order (`models` and `graphics` before `view`), with no `"you cannot move"` or `"you can move"` headings.
- `tests/scripts_compile_smoke.gd`, `tests/startup_monitor_smoke.gd`, `tests/startup_in_game_smoke.gd`, `tests/loading_panel_let_in_hidden_smoke.gd`, and `rented.sh gate` pass on `vast-3990x`.

## Validation

`tests/scripts_compile_smoke.gd`, `tests/startup_monitor_smoke.gd`, `tests/startup_in_game_smoke.gd`, `tests/loading_panel_let_in_hidden_smoke.gd`, and `rented.sh gate` on `vast-3990x`.

## Decisions and evidence

Follow-up to FEAT.796 per the user's 2026-12-26 screenshot feedback. `Loading models` and `Compiling shaders` start beside map load and hold `Opening the view` via `view_held`, so splitting `LOADING` vs `SETTLING` in the details dialog placed active blockers inside the "you can move" section.

## Handoff / resume

Updated: 2026-12-26 CET
Commit: pending (`fix/loading-details-1226`)
Implemented: in progress (`mume3d-loading-cleanup`)
Validation: pending remote `vast-3990x` run
Next action: review, test, gate, and hand over `fix/loading-details-1226`
Blockers / unverified: none

## Independent review 2026-12-26 · 7e10fc3343ff · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: 7e10fc3343ff
- verdict: land
- check: startup_monitor_smoke, startup_in_game_smoke, loading_panel_let_in_hidden_smoke, scripts_compile_smoke
- source: storage/small-fixes-1225/review-loading-cleanup.md
- recorded_by: unregistered
