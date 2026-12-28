---
id: "FIX.1951"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"test": "play-through or inventory window smoke confirms Offer/Sell clear after leaving shop"}
worker_size: "small"
topic_plan: "self"
fast_check: "inventory_window_smoke"
deep_check: "rented.sh gate"
requests: ["FEAT.731"]
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["inventory_actions_smoke"], "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-1951", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77"
worktree: "bugfix-lead-1227"
stage_note: "reviewed and gated on the joint branch of eight fixes; no bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77", "started": "2026-12-28T00:38:54Z"}
---

# FIX.1951 — InventoryWindow leaves stale Offer/Sell action buttons after selling and leaving a shop
## Goal and scope

Request: Coordinator reply `7e68cd4ba845` (2026-12-26) following `FEAT.731` landing (`7f21d64c93`): "Please file a ticket for the inventory bug you found (stale Offer/Sell buttons after selling and leaving a shop, inventory_window.gd) if none exists."
Outcome: Ensure `InventoryWindow.refresh_action_bar()` (`src/runtime/hud/inventory_window.gd:1022-1023,1333`) clears stale `Offer`/`Sell` shop and inn action buttons after selling items and leaving a shop/inn.
Depends on: none (surfaced during `FEAT.731` pre-Godot review `storage/small-fixes-1225/review-731-pre.md`).
Constraints: Keep shop/inn buttons active while actually trading in a shop or at an innkeeper; only clear stale buttons when the trade context ends.

Fact and owner: `InventoryWindow` action bar (`src/runtime/hud/inventory_window.gd`).

## Acceptance

- After selling an item in a shop and leaving the shop (or leaving an inn after an offer), `InventoryWindow`'s action bar no longer shows stale `Offer` or `Sell` buttons.
- While in a shop or inn, `Sell` and `Offer` continue to appear and function normally.

## Validation

- Fast check: `inventory_window_smoke` (extended to cover selling and leaving a shop/inn).
- Deep check: `rented.sh gate`.

## Decisions and evidence

- Pre-Godot review of `FEAT.731` (`storage/small-fixes-1225/review-731-pre.md`) found `InventoryWindow.refresh_action_bar()` leaves stale `Offer`/`Sell` buttons visible after selling and leaving a shop (`src/runtime/hud/inventory_window.gd:1022-1023,1333`), which can even intercept `InnDialog`'s `Offer` lookup.

## Handoff / resume

Updated: 2026-12-26 CET
Commit: not started
Implemented: ticket filed only
Validation: pending
Next action: fix `refresh_action_bar()` in `src/runtime/hud/inventory_window.gd` and cover leaving a shop/inn in `inventory_window_smoke`
Blockers / unverified: none

## Independent review 2026-12-28 · 18c79aca452f · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 18c79aca452f
- verdict: land
- check: inventory_actions_smoke
- remaining: the smoke has not run yet
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: inventory_actions_smoke
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
