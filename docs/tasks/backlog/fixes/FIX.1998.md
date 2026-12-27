---
id: "FIX.1998"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Room water foam is finite and symmetric either side of the crest before masking, with the same peak and width"}
topic_plan: "docs/plan/shader-track.md"
fast_check: "Evaluate the foam falloff on both sides of 0.35 and at its peak"
deep_check: "Compile both water_surface variants including Compatibility and compare the edge profile"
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
