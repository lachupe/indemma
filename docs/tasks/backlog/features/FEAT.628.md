---
id: "FEAT.628"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "Left drag pans, clicks and other bindings still work, Reset view follows the character again", "visual": "Artwork sits under the right edge of the minimap and room mode is accessible through the gear"}
topic_plan: "self"
fast_check: "input_layer_smoke, input_routing_smoke and wave5_ux_smoke"
deep_check: "Headless world input over panels, custom bindings and room art hover, then visual inspection of the corner"
implementers: ["01a27b34-5e86-7440-85d9-f7ba645d2c56"]
landed: "763918dba760 2026-12-15"
checked: {"scenario": {"condition": "Left drag pans, clicks and other bindings still work, Reset view follows the character again", "landed": "763918dba760 2026-12-15", "evidence": "client1215g, <storage>/tmp/indemma-gate-2497382/tests. input_layer_smoke passed 70 checks including default left drag without orbit, click preserving focus and custom bindings. input_routing_smoke passed 238 checks including Reset view restoring actor follow and leaving the quick bar."}}
stage: "shots"
branch: "ui/view-pan-dec15"
stage_note: "Verifier \u00b7 visual \u00b7 Artwork sits under the right edge of the minimap and room mode is accessible through the gear \u00b7 capture --queue"
---

# FEAT.628 — Pan the main view with left drag and simplify room controls
## Goal and scope

User, 2026-12-15

> In the main window.
> Left mouse click + hold + move -> pan the view. Same as minimap does.
> And add quick action "reset view"
>
> Also move the artwork button to the cornerm right below the minimap on the right side.
>
> Change the look of the "Modern" and "Classic" button. Actually just hide it. Keep the wheel for settings and thats it

Independent client change. ADR 0117 preserves the letter keys. Existing owners are OrbitRig.pan,
CameraController.reset_view and Hud.layout. No new map or profile fact.

## Acceptance

- Default left drag moves the world with the pointer. A tap does not pan or reset. Keep selection, panel drags, orbit and custom bindings.
- Reset view appears as a quick action after panning and restores camera follow.
- The artwork thumbnail aligns under the minimap at right, previews and opens the art. No thumbnail for missing art.
- The room header keeps its gear without a Modern or Classic button. The gear can still switch modes.

## Validation

input_layer_smoke, input_routing_smoke and wave5_ux_smoke. Inspect the room header and minimap corner together.
Capture rooms: 119746

## Decisions and evidence

ADR 0381. Offer reset while detached to leave quick slots free during normal play.

## Handoff / resume

Updated 2026-12-15 CET. Verify the HUD in the landed client before closing.
