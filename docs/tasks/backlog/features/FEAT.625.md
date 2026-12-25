---
id: "FEAT.625"
kind: "feature"
status: "done"
priority: "P2"
area: "presentation/graphics"
renamed_from: []
owner: "unassigned"
implementers: ["01a27933-e09a-7701-89c7-569e1def750d"]
verification: {"visual": "Lighting and shadow settings match whole-room results in Bree, outdoors and in the inn.", "scenario": "Switch presets and independent effects in Graphics, reopen and check active values, costs and dependencies."}
topic_plan: "docs/plan/visuals-track.md"
fast_check: "graphics_settings_smoke and lighting_smoke"
deep_check: "Compare fixed Bree rooms, active settings and GPU cost by renderer"
landed: "122348bc15ec 2026-12-15"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.625 — Lighting and shadows — reconcile atmosphere, terrain, bounce light and graphics costs
## Goal and scope

The user, 2026-12-15, Advanced Graphics: “There weere a few approaches at it, I think we have a few half working systems in place. Try to review and bring them together. Also with understandable and coince graphics settings and understandable impact on performance”. Clarification: “Lightining and shadows”.

Apply [ADR 0372](../../../adr/0372-graphics-shows-the-active-lighting-and-shadow-choices-and-explains-the.md) on understandable costs. First implementation of FEAT.624 (advanced graphics). Reconcile FEAT.373 (bounce trial), FEAT.609 (atmosphere), FEAT.610 (lamps), terrain lighting and shadow controls. Preserve the sun cascade setting (ADR 0258), explicit preferences (0031), readable map (0114) and safe presets (0298). Experimental baked light and broad asset changes stay in the epic.

Fact and owner: render.atmosphere in GraphicsSettings, sun.cascades in MapLighting.lay_cascades. The dialog, runtime, land shader selection and capture console must agree.

## Acceptance

- Enhanced and Classic have predictable defaults. Explicit terrain, contact shade and wet reflection choices work independently. Switching modes leaves no stale ambient or occlusion tuning. Reopening Graphics shows the effective result.
- Presets restore known costs even after expensive custom bounce options. Unsupported effects are visibly unavailable, with saved choices retained. Show dependencies and relative GPU and memory impact in plain language. Keep developer names available.
- Demonstrate on a sunlit square and wet street, inspect open land and an interior for lost light or dark patches. Compare warmed frame costs separately from correctness.

## Validation

Capture rooms: 117078, 117089, 117097, 117079

Run graphics_settings_smoke and lighting_smoke. Compare repeated settings transitions, renderer fallbacks and preset resets. Check the menu, active environment and whole rooms. Log GPU and memory results with method and limitations.

## Decisions and evidence

Enhanced previously overwrote SSAO Off and forced Natural over Map. Classic inherited Enhanced occlusion shape. Presets could leave expensive indirect light running. The FEAT.373 bounce trial recorded +1.8 ms SSAO, +5.3 ms SSIL, +3.5 ms SDFGI and +3.6 GB RSS for SDFGI on its November workload. These costs overlap and are hardware dependent. Use qualitative cost hints.

## Handoff / resume

Updated 2026-12-15 Europe/Berlin. Implemented the shared settings resolver, independent contact shadows and surface reflections, preset reset, renderer limits, grouped costs and conditional controls. The original lighting and launcher tests passed. The first graphics run caught an old Laptop file with no atmosphere key. Preset detection now compares only explicit lighting overrides against each candidate. The three targeted tests passed after correction.

The first off-screen performance probe took the manual layout path and reported missing baked ground and room looks. Discard its figures. Use normal game loading, a fixed camera, a warm baseline before and after each toggle, and a separate GPU pass from the gate. Visual and performance verification remain open.

December 15, runtime at 122348bc15. All six Godot checks passed, including 604 graphics checks, 358 lighting checks and 49 launcher checks. The registry check caught the missing generated architecture table update, now regenerated. [Screenshot key and measurement method](../../../plan/graphics-techniques.md#reading-the-evidence). The Forward+ probe exercised the actual controls and captured the four named rooms plus the menu. Sunlight visibly shapes the porch, screen reflections made little difference in this street view. Treat the cost descriptions as relative. Another package started during the run, restored GPU medians varied from 5.9 to 12.2 ms and the runner reported 15 ObjectDB instances at shutdown. Repeat the performance pass in isolation. No new bake or visual approval is implied.

2026-12-15. [Isolated Forward+ repeat and performance guidance](../../../plan/graphics-techniques.md#isolated-lighting-repeat) at f2f3a2fc2f. The menu changed the active effects. Restored daylight GPU medians ran from 5.66 to 6.11 ms. Captures and the shutdown warning are recorded there. Renderer comparisons and independent verification remain open.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
