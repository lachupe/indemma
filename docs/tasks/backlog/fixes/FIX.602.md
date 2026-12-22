---
id: "FIX.602"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
closed: "2026-11-27"
---

# FIX.602 — Verifier red: HUD and menu: the corner buttons reach over the minimap, the player's frame out of its layer order, the menu document misses 40 entries
## Goal and scope

Found by the verifier's first full run since 54467107c, at main 69ae7bd64 (2026-11-21, about 2,150 commits later, so the landing was not searched). Triage: storage-notes/verifier-red-2026-11-21.md (sibling folder). Logs: the verifier's run of 69ae7bd64 (`<git common dir>/verifier/runs/69ae7bd64/{fast,map,serial}/NAME.log`).

- hud_smoke: `in the top-right corner, over the minimap: [P: (1135.0, 0.0), S: (50.0, 24.0)]` (its bottom below the minimap corner's top).
- unit_frame_smoke: `the frame comes after the opponent marker and right after the room panel` (hud.base children order).
- menu_smoke (41 checks): `the player's entries are what the document lists, in its order`; not in the document: Game > Data collection program..., Settings > Interface > High view, Third person, First person, Letters follow the camera, Mouse turns the camera in third person, Frame times, Walking camera in third person (Off/Gentle/Normal), Labels in third person: Place names, ...: the menu document is behind the menu (or entries were added that the user did not agree).

Landing guess: unsearched (the camera rows: the third-person camera work of 2026-11).

## Acceptance

- hud_smoke, unit_frame_smoke and menu_smoke green.
- Fix the rule's cause; never re-record a number or golden to pass (AGENTS.md Principle 2).

## Validation

The named smokes through `tools/quick_gate.sh NAME...`; NO SLOT is incomplete, never a pass.

## Decisions and evidence

Triage 2026-11-21 (branch fix/verifier-red-triage). Failing lines quoted from the verifier's logs.

## Handoff / resume

Updated: 2026-11-22 CET
Commit: branch fix/verifier-ui (FIX.602 commits 12c2af378, e46f716cf, 0e2c339a6; rebased SHAs in the hand-over)
Implemented: the three smokes were behind features the user asked for; the code is right, the tests and the menu document are updated. hud_smoke: FEAT.266 (the user, 2026-11-12: "yes" to the clock moving) puts the game clock in the very top-right corner and the menu's buttons left of it; the check now holds that. unit_frame_smoke: FEAT.266's corner grounds (HudCorners) are base's first child, under every block; the order check is grounds 0, marker 1, frame right after the room panel. menu_smoke: PLAYER_TREE is the menu as it is (Game > Data collection program… of FEAT.281 in place of Share map requests; FEAT.291's High view / Third person / First person in place of Room view and First-person view; FEAT.307/309/316's third-person rows; Frame times), the moves of the old bars follow the renames, First person shows no key (V is Next view), the Game menu holds five entries. docs/current/hud-and-input.md's menu table names the new entries.
Validation: red reproduced on main 6ff034652 (arch); green on the branch: `tests/run_all.sh hud_smoke unit_frame_smoke menu_smoke` (each passed).
Next action: land (tests and docs only, no bake)
Blockers / unverified: none
