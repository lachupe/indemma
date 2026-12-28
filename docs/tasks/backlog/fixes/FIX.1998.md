---
id: "FIX.1998"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Room water foam is finite and symmetric either side of the crest before masking, with the same peak and width"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Evaluate the foam falloff on both sides of 0.35 and at its peak"
deep_check: "Compile both water_surface variants including Compatibility and compare the edge profile"
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-1998", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
landed: "fd651e68dd09 2026-12-28"
landed_work: "e8dffe2b7985"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["test_water_sheet_look.py"], "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413", "landed": "fd651e68dd09 2026-12-28"}
user_word: {"quote": "Yes", "day": "2026-12-28", "source": "chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody", "recorded_by": "aa55e664-a0ca-5ae3-9c90-6bfe7efdd737"}
closed: "2026-12-28"
---

# FIX.1998 — Define shoreline foam for negative distances from its crest
## Goal and scope

User on 2026-12-27 requested a shader math review. Keep the intended shoreline foam profile. The shared water_surface_body shader owns that calculation. No change to wave motion, width, opacity or shader variants.

## Acceptance

- A margin on either side of 0.35 yields finite, symmetric unmasked foam at equal distances. Preserve peak and width in both surface variants.
- Use the signed offset times itself in place of a power with a potentially negative base. Preserve reachable positive values and the existing discard.

## Validation

Check the two sides at 0.2 and 0.5 plus the peak, compile both water surface shaders for all renderers. No evidence yet of a player-visible defect on a specific device.

## Decisions and evidence

At 7f21d64c93 water_surface_body.gdshaderinc lines 52–59 and 108 allow margin below 0.35 to reach pow with a negative base, undefined by the [Godot shader function reference](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/shader_functions.html). At 0.2 the base is -0.45. This is a portability correction, with no speed claim.

## Handoff / resume

2026-12-27. Small follow-up after the high-impact changes.

## Independent review 2026-12-28 · fd651e68dd09 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: fd651e68dd09
- verdict: land
- check: test_water_sheet_look.py
- remaining: both water shaders still have to compile on every renderer
- source: storage/bugfixing-ten-1227/review.md
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Independent review 2026-12-28 · 6aa5af2f2b91 · Opus reviewer ae327460290f42766 (independent, read only)

- reviewer: Opus reviewer ae327460290f42766 (independent, read only)
- model: opus
- day: 2026-12-28
- sha: 6aa5af2f2b91
- verdict: land
- check: test_water_sheet_look.py
- source: storage/bugfixing-ten-1227/review.md, Round 3
- recorded_by: ded4d561-b1d6-4c56-a017-a64247ae6413

## Closed by the user, 2026-12-28

> Yes

Source: chat with the session Bugfixing; the question was: shall I also close the 352 landed tickets that belong to other sessions or to nobody. Recorded by aa55e664-a0ca-5ae3-9c90-6bfe7efdd737.
