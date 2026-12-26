---
id: "FEAT.781"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"test": "top_strip_smoke: the number fields keep their width and the strip is no wider than the default minimap"}
topic_plan: "self"
fast_check: "tests/top_strip_smoke.gd"
deep_check: "tests/hud_corners_smoke.gd"
stage: "handed-over"
branch: "feat/strip-icons-1225@9fbb15eb117a30bfe0b17a749f09091d39976f91"
worktree: "mume3d-strip-icons"
stage_note: "reviewed LAND, quick_gate --landing PASSED (16/16 + hud_targets_smoke)"
assignment: {"session": "5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-strip-icons", "branch": "feat/strip-icons-1225@9fbb15eb117a30bfe0b17a749f09091d39976f91", "started": "2026-12-25T13:54:20Z"}
implementers: ["5ecc9e93-87be-5f95-9c96-cd78e101d8e7", "Small fixes"]
review: {"reviewer": "indemma-reviewer (fresh read-only agent)", "model": "inherit", "day": "2026-12-26", "sha": "4bcefcf46264", "verdict": "land", "check": ["top_strip_smoke", "pk_switch_smoke", "hud_targets_smoke"], "source": "storage/small-fixes-1225/review-781.md", "topic": {}, "recorded_by": "unregistered"}
---

# FEAT.781 — Top right strip: icons and steady numbers, no wider than the minimap; the clock and moon on the minimap
## Goal and scope

Request (the user, 2026-12-25, in the session Fixes):
"Lets reduce and make the output of that panel up there on the right more predictable. What do we have there / Music button / Capture button and text, reduce to button / FPS, reduce to stable fps number and median frame time, rolling window - whats the most useful frame time number here / Ping: just two numbers X ms, 20%, ping and packet loss, / examine - invent an icon for that and only place an icon / clock and day time, moon phase move to the right lower corner of the minimap"
"This panel should be about as wide as default minimap, not wider"
"Agreed. On click or tooltip - explain more, add more data, with more text" ("Agreed" answers the proposal: average FPS, and beside it the frame time 99 of 100 frames stay under over the last 10 seconds, instead of the median)
"Capture and examine should be placed together"
"May be separators are needed to split numbers like ping, network etc"
Outcome: from left to right: music, capture, examine, FPS, ping, link, report, settings. Capture and examine are icons only. The two number fields have a fixed width. The game clock, the day's phase and the moon stand in the minimap's lower right corner.
Depends on: FEAT.775, FEAT.778 (the branch is built on them).
Constraints: ADR 0276 (the sound strip); HudStyle owns sizes and colours.

Fact and owner: none

## Acceptance

- Music, capture, examine, link, report and settings are icon buttons; capture and examine stand side by side; each one's state is seen in its icon and said in its tooltip.
- FPS shows the average and the slow-frame time ("60 fps 17 ms"), ping shows the ping and the loss ("45 ms 0%"). Neither field changes width or moves its neighbours when its numbers change, and the numbers are rewritten once a second.
- Thin vertical lines separate the groups: music; capture and examine; FPS; ping and link; report and settings.
- Hovering a number field explains it in plain words with more data; a click opens the same as a small panel that stays open and keeps updating until it is closed.
- At a window height of 1080 and above the strip is not wider than the default minimap.
- The clock, the day's phase and a drawn moon with its phase are in the minimap's lower right corner and nowhere else.

## Validation

- tests/top_strip_smoke.gd, tests/hud_corners_smoke.gd, tests/link_quality_smoke.gd, tests/live_capture_smoke.gd

## Decisions and evidence

The assistant chose the order of the strip, the panel on click, and that windows lower than 1080 may show a strip slightly wider than the minimap.

## Handoff / resume

Next action: implement on feat/strip-icons-1225.

## Independent review 2026-12-25 · 3aab0f71a6 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: 3aab0f71a6
- verdict: land
- check: top_strip_smoke, hud_corners_smoke
- source: storage/small-fixes-1225/review-781.md
- recorded_by: unregistered

## Independent review 2026-12-25 · 9fbb15eb117a · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: pro
- day: 2026-12-25
- sha: 9fbb15eb117a
- verdict: land
- check: top_strip_smoke, hud_corners_smoke, hud_smoke, hud_targets_smoke
- source: storage/small-fixes-1225/review-781.md
- recorded_by: unregistered

## Independent review 2026-12-26 · 4bcefcf46264 · indemma-reviewer (fresh read-only agent)

- reviewer: indemma-reviewer (fresh read-only agent)
- model: inherit
- day: 2026-12-26
- sha: 4bcefcf46264
- verdict: land
- check: top_strip_smoke, pk_switch_smoke, hud_targets_smoke
- source: storage/small-fixes-1225/review-781.md
- recorded_by: unregistered
