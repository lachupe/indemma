---
id: "FIX.2108"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "UX toolbox"
verification: {"scenario": "At both sizes the sliding, resting and fading zone card never covers or takes input from toolbox buttons, including after toggles and queued cards."}
topic_plan: "self"
fast_check: "zones_smoke"
deep_check: "hud_lower_right_smoke"
review: {"reviewer": "Codex zone_second", "model": "gpt-6.2-sol", "day": "2026-12-27", "sha": "790e1de09f81", "verdict": "land", "check": ["zones_smoke"], "source": "storage/mapedits-1227/zone-review2.md", "topic": {}, "recorded_by": "01a2b849-5b39-7700-85b4-8a0a16b65ae4"}
implementers: ["01a2b849-5b39-7700-85b4-8a0a16b65ae4", "UX toolbox"]
stage: "handed-over"
branch: "fix/zone-toolbox-2108@790e1de09f81dae01de23d6fc85608df27df8302"
worktree: "mume3d-toolbox-check-1227"
stage_note: "Both reviews LAND. zones_smoke 143 checks, real viewport clicks at both sizes, hud_lower_right_smoke passed. 91/91 landing gate and handover_check passed."
assignment: {"session": "01a2b849-5b39-7700-85b4-8a0a16b65ae4", "name": "UX toolbox", "machine": "archalpha", "worktree": "mume3d-toolbox-check-1227", "branch": "fix/zone-toolbox-2108@790e1de09f81dae01de23d6fc85608df27df8302", "started": "2026-12-27T19:02:40Z"}
---

# FIX.2108 — Keep the New zone found card clear of the right-hand toolbox during slide and display
## Goal and scope

The user asked “Do the buttons not clash with the notifications?” and then “Fix it now” on 2026-12-27. Keep the discovery card and the toolbox usable together. Depends on FEAT.832.

Hud.strip_reserve owns the space for the toolbox. ZoneNotice owns the discovery card animation. Keep the effect notices and other HUD rows unchanged.

## Acceptance

- At 1280×720 and 1920×1080, a New zone found card stays clear of the toolbox while entering, resting and fading. Buttons must remain clickable.
- A queued notice follows the same rule. Hiding or showing the toolbox updates the available space while a card is open.
- Preserve the card's click action, timing and original placement with the toolbox hidden.

## Validation

Use zones_smoke for animation and interaction and hud_lower_right_smoke for adjacent HUD notices.

## Decisions and evidence

The original notice used the viewport edge with a 16 unit inset and ignored the toolbox reservation.

## Handoff / resume

Work follows the reviewed toolbox branch.

## Note 2026-12-27

User: "Do the buttons not clash with the notifications?" Code inspection of FEAT.832 at 5a67d108c1. ZoneNotice.advance uses viewport width less 16 at 68% height, overlapping the 24-wide column inset 8 by 16 logical pixels at rest. PopupLayer is above the buttons and stops mouse input. Check 1280x720 and 1920x1080 with a discovery card, from slide through fade, including repeated notifications, hidden toolbox and click access. Keep the four effect notices on their existing reserved edge. No live reproduction yet.

## Independent review 2026-12-27 · 790e1de09f81 · Codex zone_second

- reviewer: Codex zone_second
- model: gpt-6.2-sol
- day: 2026-12-27
- sha: 790e1de09f81
- verdict: land
- check: zones_smoke
- source: storage/mapedits-1227/zone-review2.md
- recorded_by: 01a2b849-5b39-7700-85b4-8a0a16b65ae4
