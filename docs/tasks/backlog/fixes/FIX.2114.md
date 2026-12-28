---
id: "FIX.2114"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "The menu entry hides and shows the toolbox column"}
topic_plan: "self"
fast_check: "menu_smoke"
deep_check: "landing gate"
review: {"reviewer": "Opus reviewer (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "1cacf5220829", "verdict": "land", "check": ["menu_smoke"], "source": "storage/bugfixing-ten-1227/review-2114.md", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-nobake-1228@782faabb88"
worktree: "bugfix-lead-1227"
stage_note: "ready for the coordinator, no bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-nobake-1228@782faabb88", "started": "2026-12-28T04:05:03Z"}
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

Updated: 2026-12-28 CET
Commit: branch fix/bugfixing-ten-nobake-1228
Implemented: src/runtime/app/main_menu.gd passes toolbox_hidden
Validation: menu_smoke green, runs view.toolbox Logs: storage/bugfixing-ten-1227/.
Next action: land
Blockers / unverified: none

## Independent review 2026-12-28 · 1cacf5220829 · Opus reviewer (independent, read only)

- reviewer: Opus reviewer (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 1cacf5220829
- verdict: land
- check: menu_smoke
- source: storage/bugfixing-ten-1227/review-2114.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413
