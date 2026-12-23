---
id: "FIX.1485"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "lighting_smoke day_strength_checks: outside from a house equals open air at noon, moon, dusk and rain"}
topic_plan: "self"
fast_check: "lighting_smoke"
deep_check: "landing gate"
landed: "62666bae86f8 2026-12-23"
landed_work: "62666bae86f8"
implementers: ["5d41b73e-f4e6-4b85-ae2b-9225aafc4f9e", "FIX.1485: outside too dark seen from a house", "fix-1485-6b2466", "fix-1485-house-daylight"]
review: {"reviewer": "fresh Opus reviewer", "model": "opus", "day": "2026-12-23", "sha": "62666bae86f8", "verdict": "land", "check": ["lighting_smoke"], "source": "<storage>/topics/stabilize-1223/FIX.1485-review.md", "landed": "62666bae86f8 2026-12-23", "topic": {}, "recorded_by": "5d41b73e-f4e6-4b85-ae2b-9225aafc4f9e"}
closed: "2026-12-23"
---

# FIX.1485 — From inside a house the world outside is drawn half as bright as standing in it
## Goal and scope

Request: found by the review of [FEAT.712, daylight](../features/FEAT.712.md), 2026-12-22 (`<storage>/topics/light712/review-half.md`, finding 4). Not asked for by the user.
Outcome: seen from a room of a house with an open door, the land outside has the sun it has when you stand in it. Today at a clear noon it gets about half: 1.42 of 2.72, before FEAT.712 0.97 of 1.70.
Constraints: The change alters a settled view, so the user looks at it before it lands. The view from a cave's mouth is right and stays. No light may jump in one frame on the way in or out.

## Acceptance

- At a clear noon, the outside seen through a house's open door is as bright as in the open, within 5 percent.
- Night, dusk and rain keep their relation to the open air. The house's own room does not change.

## Validation

lighting_smoke gets a check for a house instance beside the one for a cave's mouth (`day_strength_checks`). One picture through an open door before and after.

## Decisions and evidence

Cause, read in code: `open_sun_light` in `src/runtime/render/map_lighting.gd`, `apply_outside()`, lacks `RenderPath.sun_gain()` (2.3 on Forward+ and Mobile), which the main sun has.

## Handoff / resume

Updated: 2026-12-22, Europe/Berlin
Commit: none
Implemented: nothing
Validation: none
Next action: build it when the Bree plan allows
Blockers / unverified: none

## Note 2026-12-23

Cause: MapLighting.apply_outside() added the open air's sun less the room's to OUTSIDE_LAYER without RenderPath.sun_gain(), which the main sun on the same layer has (0.18 x 2.3 + 1.004 = 1.42 of 2.72). A second fault showed with it: leaving the instance swaps it for the world in one frame, and the world started from the roof's sun (1.42 to 0.41 before, 2.72 to 0.41 with the gain alone), so enter() now carries the strength seen from inside over. Branch fix/1485-house-daylight-1223 @ 62666bae86. The user looks before it lands.

## Independent review 2026-12-23 · 62666bae86f8 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 62666bae86f8
- verdict: land
- check: lighting_smoke
- remaining: the user looks at the view before it lands
- source: <storage>/topics/stabilize-1223/FIX.1485-review.md
- recorded_by: 5d41b73e-f4e6-4b85-ae2b-9225aafc4f9e

## Note 2026-12-23

Ready, waits for the user's look; PLEASE LAND not sent. fix/1485-house-daylight-1223 @ 62666bae86f8d1acdc15052b51ccf1abc6e1cca1. Landing gate passed on arch (19 of 19), six light smokes passed, lighting_smoke fails without the fix (1.42 of 2.72). Contains land/small-fixes-1223 and lands with or after it. View: room 110627, look south through the opened door to 110430, clear noon, Enhanced; then walk out south once. Follow-up FIX.1607.

## Note 2026-12-23

The user, 2026-12-23, relayed by the session Laptop Stabilization. Asked "Take before-and-after pictures of the daylight fix?" (take pictures / land without): "Take pictures / And land / Already now". So the landing does not wait for the look.

## Note 2026-12-23

Pictures at 12:30, clear, Enhanced, same camera, before cbf4099e53 and after 62666bae86: <storage>/topics/stabilize-1223/pictures-1485/before.png and after.png (110627 looking south), the same from above, and standing-outside.png. The land through the door is 1.8 times as bright (linear), the room and the sky measure the same. The surround there is bare land without trees, so the pictures do not show how flat shadows of trees or houses become.

## Independent review 2026-12-23 · 62666bae86f8 · fresh Opus reviewer

- reviewer: fresh Opus reviewer
- model: opus
- day: 2026-12-23
- sha: 62666bae86f8
- verdict: land
- check: lighting_smoke
- source: <storage>/topics/stabilize-1223/FIX.1485-review.md
- recorded_by: 5d41b73e-f4e6-4b85-ae2b-9225aafc4f9e
