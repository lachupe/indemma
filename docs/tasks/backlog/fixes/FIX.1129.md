---
id: "FIX.1129"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1129 — Looting does not work (ground loot / click / dialog)
## Goal and scope

The user, 2026-12-13, from their install `10947ad3` (client `0.2.1`, request `c80006723df9108913ca9c19412384f7`, Halls of Mandos `123251`), verbatim:
"looting does not work"

The request picture shows the player standing in Halls of Mandos (`123251`) with ground items visible (`torch`, `throne of mandos`, and an item below them) and attempting to loot from the ground. Investigate and fix why ground looting fails (check `GroundLoot` / `LootDialog` / `CommandRunner` bindings in `data/config/system/keys.txt` (`Left on item=#select $item`, `Right on item=#examine $item`, `Double Left on item=#take $item`), `GroundItemsView.loot_at()`, `GroundLoot.open()`, `GroundLoot.take()`, `LootRows`, and online `send_get` / `press(&"get")` gating).

Picture: `<keep>/finds/request-pictures/c80006723df9108913ca9c19412384f7.webp`

Fact and owner: not looked up (`tools/facts.py who loot`, `who ground_loot`)

## Acceptance

- Clicking or double-clicking a ground loot icon / heap reliably opens the loot dialog or picks up the item as bound (`#select`, `#take`, `LootDialog` row click and `Grab all`).
- Looting works in live MUME play as well as in automated loot smoke tests.

## Validation

`tools/quick_gate.sh` plus targeted loot smokes (`ground_loot_smoke`, `loot_dialog_smoke`) and live verification.

## Decisions and evidence

- 2026-12-13, UX & UI track (Neon): filed from the user's Cloudflare Worker request `c80006723df9108913ca9c19412384f7` (arrived `2026-12-13T00:12:22Z`, install `10947ad3`, client `0.2.1`).

## Handoff / resume

Updated: 2026-12-13 CET (Neon, UX & UI track)
Commit: branch `chore/ux-intake-1213` (intake filing only)
Implemented: ticket filed and request picture saved to `<keep>/finds/request-pictures/c80006723df9108913ca9c19412384f7.webp`.
Validation: `tools/task_index.py check`
Next action: reproduce ground looting failure in `src/runtime/hud/ground_loot.gd`, `src/runtime/hud/loot_dialog.gd`, `src/runtime/app/command_runner.gd`, and `data/config/system/keys.txt`, and fix the root cause.
Blockers / unverified: none
