---
id: "FIX.1260"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "At start-up with the mouse never moved, no prop tooltip shows behind the start screen; a pointer moved over the world and rested still names the prop"}
topic_plan: "self"
fast_check: "prop_tooltip_pointer_smoke"
deep_check: "live start-up with a still mouse"
landed: "3db8bc1dffac 2026-12-18"
implementers: ["db542ac0-5eb8-5e4d-b6e7-e5644d9a611e"]
review: {"reviewer": "Orga reviewer subsession 2026-12-22 (Claude)", "model": "claude-opus-5-6", "day": "2026-12-22", "sha": "3db8bc1dff", "verdict": "land", "check": ["prop_tooltip_pointer_smoke"], "source": "<storage>/orga-audit-1221/review-30.md", "landed": "3db8bc1dffac 2026-12-18", "topic": {}, "recorded_by": "de1f7735-7aa1-43a8-b8e6-bbcdf0609d17"}
---

# FIX.1260 — At start, with no mouse movement, a hover tooltip of the hidden scene behind shows (a mural)
## Goal and scope

The user, 2026-12-18, verbatim: "Small issue - when game just starts up and there is no mouse movement, at some point a tooltip of the hidden scene BEHIND may show up. Mural, for example"

At start-up, before the mouse has moved, the hover pick still runs and names an object of the scene hidden behind the start screen (a mural). A tooltip must come only from a real pointer over the visible world: no pick while the scene is hidden or covered by the start UI, and no pick from a pointer position the user never moved to. Fix it at the one place hover tooltips are decided.

Outcome: the prop tooltip names something only under a pointer the user has moved, over no covering control; a cover
(the start screen's veil) shown or taken away under a resting pointer re-reads what the pointer is over. No timers.

## Acceptance

- At start-up with no mouse movement no prop tooltip shows, whatever the scene behind the start screen holds.
- A pointer moved over the start screen or any covering control names nothing behind it; the veil coming back under a
  resting pointer puts the label away.
- In play, a pointer moved over the world and rested still names the prop under it after the usual wait.

## Validation

tests/prop_tooltip_pointer_smoke.gd (fast; fails on the old prop_tooltip.gd at "a pointer never moved names nothing").
Live follow-up: start the game, leave the mouse still on the start screen for a while: no tooltip.

## Decisions and evidence

Cause: PropTooltip.update() took viewport.get_mouse_position() as the pointer without any motion and judged cover by
gui_get_hovered_control(), which Godot updates only on a mouse motion event; at start-up it is null under the full-screen
veil (MapGate), so after the rest the pick named the hidden scene's props. Fix: PropTooltip counts the pointer only after
a real motion (not the engine's internal one) and checks it every frame; MapGate calls
Viewport.update_mouse_cursor_state() when the veil changes so the hovered control is current under a still pointer.

## Handoff / resume

Updated: 2026-12-18
Commit: see branch fix/start-tooltip-1218
Implemented: pointer rule in PropTooltip, hover refresh on veil change in MapGate, smoke test.
Validation: prop_tooltip_pointer_smoke, far_ways_smoke, login_dialog_smoke, start_service_window_fit_smoke pass headless.
Next action: land.
Blockers / unverified: not seen live on a real display; the figure hover card (hover_card.gd) has its own pointer read, not changed.

## Independent review 2026-12-22 · 3db8bc1dff · Orga reviewer subsession 2026-12-22 (Claude)

- reviewer: Orga reviewer subsession 2026-12-22 (Claude)
- model: claude-opus-5-6
- day: 2026-12-22
- sha: 3db8bc1dff
- verdict: land
- check: prop_tooltip_pointer_smoke
- source: <storage>/orga-audit-1221/review-30.md
- recorded_by: de1f7735-7aa1-43a8-b8e6-bbcdf0609d17
