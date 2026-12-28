---
id: "FIX.2114"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "The menu entry hides and shows the toolbox column"}
topic_plan: "self"
fast_check: "menu_smoke"
deep_check: "landing gate"
---

# FIX.2114 — The Toolbox column switch in Settings does nothing
## Goal and scope

Request: found by the independent review of FEAT.828 on 2026-12-27 (feat/comms-see-through-1227b @ a293b43d11), not reported by the user.
FEAT.832 asks: "The column can be hidden, and that is kept between starts."
Outcome: Settings > Interface & HUD > Toolbox column hides the column and brings it back.

Cause: `src/runtime/app/main_menu.gd:331` calls `set_toolbox_shown(not toolbox_hidden)`. The argument means "shown", so the switch sets
the state the column already has. The same line is on feat/side-buttons-1227c @ 5a67d108c1 and fix/zone-toolbox-2108 @ 790e1de09f.

## Acceptance

- The menu entry hides a shown column and shows a hidden one; its tick follows.
- The state is kept between starts.

## Validation

menu_smoke runs the registry entry `view.toolbox` twice. Today it calls the setter directly and misses the bug.

## Decisions and evidence

Read in the code on all three branches; not tried in the running game.

## Handoff / resume

Updated: 2026-12-27 CET
Commit: none
Implemented: nothing
Validation: none
Next action: pass `toolbox_hidden` instead, with the smoke, on the toolbox branch or right after it lands
Blockers / unverified: none
