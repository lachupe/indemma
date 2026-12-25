---
id: "FEAT.788"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
worker_size: "medium"
fast_check: "tests/hud_corners_smoke.gd"
deep_check: "tests/hud_round3_smoke.gd"
verification: {"test": "hud_corners_smoke, stats_bar_smoke: Armour % shown beside OB/DB/PB, thin XP and TP bars sit side by side with tooltips, small MoneyView sits in lower right of status corner"}
topic_plan: "self"
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "pro", "day": "2026-12-25", "sha": "35da2fa0a6d1", "verdict": "land", "check": ["bottom_bars_smoke", "status_line_smoke", "hud_corners_smoke", "hud_lower_right_smoke", "key_hints_smoke", "hud_targets_smoke", "money_view_smoke", "xp_floor_smoke"], "source": "storage/small-fixes-1225/review-788.md", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/status-panel-1225@35da2fa0a6d134a44b6c8d604924865f4105b618"
worktree: "mume3d-status-panel"
stage_note: "reviewed LAND, quick_gate --landing PASSED (8/8 + hud_targets + money_view + xp_floor + 11 Python modules)"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-status-panel", "branch": "feat/status-panel-1225@35da2fa0a6d134a44b6c8d604924865f4105b618", "started": "2026-12-25T18:18:06Z"}
---

# FEAT.788 — Status panel: Armour % in OB/DB/PB row, thin XP + TP bars, small money in lower right
## Goal and scope

Request: User (2026-12-25): "Do we show xp and xp to level ? Add thin line to the status bar, i guess. And money" -> "The status panel. Review the design of it" -> "gold in the right lower corner, small / xp bar needs tp bar next to it / i guess add armour % in the ob db pb line".
Outcome: Enhance the bottom-right status panel (`StatusCorner` + `StatsBar`):
1. Add Armour % (`Arm 45%` / `—`) to the `OB · DB · PB` figures row in `StatsBar` (clickable to refresh `stat`, fixed width, freshness alpha, tooltip `"Armour absorption"`).
2. Replace the passive 1 px divider rule between figures and modes with a thin side-by-side XP bar + TP bar (using `XpBar` + `CharVitals` XP/TP progress & tooltips showing exact XP/TNL and TP/TNL).
3. Add a small `MoneyView` (gold/silver/copper coin icons at `TINY_SIZE`) in the lower-right corner of the status panel (driven by `CharSheet` gold/silver/copper, `—` when unknown).
4. Keep the top-left hero frame (`UnitFrame`) without XP (`frame.with_xp = false`, preserving the 2026-10-11 decision).
Depends on: none.
Constraints: Follow GDScript style (`skills/gdscript/indemma-gdscript/SKILL.md`), zero comments in new/changed `.gd` code, commit `.uid` files for any new scripts, no absolute paths, reuse `MoneyView` (FEAT.185: one widget for all money) and `XpBar` / `CharVitals`.

Fact and owner: `src/runtime/hud/stats_bar.gd`, `src/runtime/hud/status_corner.gd`, `src/runtime/hud/xp_bar.gd`, `src/runtime/hud/money_view.gd`, `src/runtime/session/char_vitals.gd`.

## Acceptance

- `StatsBar` shows `OB`, `DB`, `PB`, and `Arm` (percentage, e.g. `45%`, or `—` when unknown) in the figures row; clicking `Arm` sends `stat` like `OB`/`DB`/`PB`.
- Between the figures row and the modes row in `StatusCorner`, a thin XP progress bar and a thin TP progress bar sit side by side; hovering each shows exact XP + XP to next level and exact TP + TP to next level from `CharVitals`.
- A small `MoneyView` (`TINY_SIZE`) sits in the lower-right corner of the status panel (right of the mood/cast row, above the system buttons), updating from `CharSheet` purse coins (`gold`, `silver`, `copper`).
- The dark status ground encloses all status rows cleanly and stops above the system buttons, with no overlap at 1280x720, 1600x900, 1920x1080, and 2560x1440.

## Validation

- check: hud_corners_smoke
- check: hud_round3_smoke
- check: stats_bar_smoke
- check: money_view_smoke

## Decisions and evidence

User (2026-12-25): "gold in the right lower corner, small", "xp bar needs tp bar next to it", "i guess add armour % in the ob db pb line". Keeps `UnitFrame` without XP (2026-10-11 decision intact).

## Handoff / resume

Next action: build in dedicated worktree `mume3d-status-panel` (`feat/status-panel-1225`), review, capture screenshot of the updated status panel for the user's look, gate, and hand over.

## Independent review 2026-12-25 · 35da2fa0a6d1 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: 35da2fa0a6d1
- verdict: land
- check: bottom_bars_smoke, status_line_smoke, hud_corners_smoke, hud_lower_right_smoke, key_hints_smoke, hud_targets_smoke, money_view_smoke, xp_floor_smoke
- source: storage/small-fixes-1225/review-788.md
- recorded_by: unregistered
