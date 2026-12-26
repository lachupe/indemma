---
id: "FEAT.796"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
worker_size: "medium"
fast_check: "tests/startup_monitor_smoke.gd"
deep_check: "tests/startup_in_game_smoke.gd"
verification: {"test": "startup_monitor_smoke: ordered stages with status marks, remaining_ms ETA on bar and details, compact 1-line rows with explanations in tooltips"}
topic_plan: "self"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "inherit", "day": "2026-12-26", "sha": "3bce681a567d", "verdict": "land", "check": ["startup_monitor_smoke", "startup_in_game_smoke", "loading_panel_let_in_hidden_smoke"], "source": "storage/small-fixes-1225/review-796.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/loading-details-1226@3bce681a567dbc32d8de82081e0cb7d5bfe147be"
worktree: "mume3d-loading-details"
stage_note: "loading details checklist, ETA, tooltips, renderer footer; reviewed LAND, gated"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-loading-details", "branch": "feat/loading-details-1226@3bce681a567dbc32d8de82081e0cb7d5bfe147be", "started": "2026-12-26T08:25:10Z"}
---

# FEAT.796 — Loading details: clear stage order, status marks, remaining-time ETA, less clutter
## Goal and scope

Request: User (2026-12-26): "Also review the loading details. They do not have order, it is not clear what is loaded and what is going to load. It is not clear how much time it will take. There is too much text and clutter."
Outcome: Make `LoadingPanel`'s `StartupDetails` window and `StartupMonitor` clean, ordered, scannable, and honest about remaining time:
1. Add `StartupMonitor.remaining_ms(shot)` and `StartupMonitor.format_remaining(ms)` (summing remaining time across `running` and `waiting` stages excluding `renderer`, extrapolating from `done/total` once `elapsed_ms >= 500`, returning `-1` while cold shader compilation runs with `done == 0`).
2. Tighten verbose stage display names while preserving all `STAGES` IDs and `HEADINGS` for `startup.jsonl` compatibility.
3. Redesign `LoadingPanel.build_details()` & `refresh()`: narrower `420 px` panel, scannable 1-line rows (`mark` `✓`/`▶`/`○`/`–`/`!` + `name` + right-aligned compact duration/progress/estimate), inline `short` prose removed and moved with full explanation into the row `tooltip_text`, `explain` shown only when `state == "failed"`, compact 1-line `why` notice only when slow, `renderer` moved from the step list to a muted footer, and live ETA in both the details summary line and the slim loading bar clock.
Depends on: none.
Constraints: Follow GDScript style (`skills/gdscript/indemma-gdscript/SKILL.md`), zero comments in new/changed `.gd` code, no absolute paths, keep `StartupMonitor.STAGES` IDs and `HEADINGS` intact for `startup.jsonl` and existing tests.

Fact and owner: `src/runtime/core/startup_monitor.gd`, `src/runtime/hud/loading_panel.gd`.

## Acceptance

- Details window shows clear ordered sections (`LOADING` / `SETTLING`) with status marks (`✓`, `▶`, `○`, `–`, `!`), compact duration/progress/typical estimate on the right, and no inline `short` clutter.
- Row `tooltip_text` carries the short + full explanation; inline `explain` is hidden unless `state == "failed"`.
- `Renderer` renders as a muted footer line instead of a settling step.
- Remaining-time ETA (`remaining_ms` / `format_remaining`) displays in both the details summary line and the slim bar clock (showing `"estimating…"` / elapsed-only when `-1`).
- `tests/startup_monitor_smoke.gd`, `tests/startup_in_game_smoke.gd`, and `tests/loading_panel_let_in_hidden_smoke.gd` pass.

## Validation

- check: startup_monitor_smoke
- check: startup_in_game_smoke
- check: loading_panel_let_in_hidden_smoke

## Decisions and evidence

User (2026-12-26) requested the loading details review & redesign alongside re-checking `FEAT.781`.

## Handoff / resume

Next action: implement in worktree `mume3d-loading-details` (`feat/loading-details-1226`), review, gate, and hand over.

## Independent review 2026-12-26 · 3bce681a567d · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: 3bce681a567d
- verdict: land
- check: startup_monitor_smoke, startup_in_game_smoke, loading_panel_let_in_hidden_smoke
- source: storage/small-fixes-1225/review-796.md
- recorded_by: unregistered
