---
id: "FIX.1998"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Bugfixing Ten 1227"
verification: {"scenario": "Room water foam is finite and symmetric either side of the crest before masking, with the same peak and width"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Evaluate the foam falloff on both sides of 0.35 and at its peak"
deep_check: "Compile both water_surface variants including Compatibility and compare the edge profile"
review: {"reviewer": "Opus reviewer ae327460290f42766 (independent, read only)", "model": "opus", "day": "2026-12-28", "sha": "6aa5af2f2b91", "verdict": "land", "check": ["test_water_sheet_look.py"], "source": "storage/bugfixing-ten-1227/review.md, Round 3", "topic": {}, "recorded_by": "ded4d561-b1d6-4c56-a017-a64247ae6413"}
implementers: ["Bugfixing Ten 1227", "Sonnet worker fix-1998", "ded4d561-b1d6-4c56-a017-a64247ae6413"]
stage: "handed-over"
branch: "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77"
worktree: "bugfix-lead-1227"
stage_note: "reviewed and gated on the joint branch of eight fixes; no bake"
assignment: {"session": "ded4d561-b1d6-4c56-a017-a64247ae6413", "name": "Bugfixing Ten 1227", "machine": "dmitrijs-barbarins-thinkpad-t14", "worktree": "bugfix-lead-1227", "branch": "fix/bugfixing-ten-joint-1228@d0814097f36cfacd79a7787b7036e87e8f177b77", "started": "2026-12-28T00:39:00Z"}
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
