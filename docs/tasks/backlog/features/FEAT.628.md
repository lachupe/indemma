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
checked: {"scenario": {"condition": "Left drag pans, clicks and other bindings still work, Reset view follows the character again", "landed": "763918dba760 2026-12-15", "evidence": "client1215g, gate 2497382, package land.log. input_layer_smoke passed 70 checks including default left drag without orbit, click preserving focus and custom bindings. input_routing_smoke passed 238 checks including Reset view restoring actor follow and leaving the quick bar."}}
visual_proof: {"landed": "763918dba760 2026-12-15", "pictures": ["<keep>/finds/after-pictures/FEAT.628/f9beea481b729b7c64e9866b4816b192aa6fc067d9e086fa7baea0a3e22e2aa3-2026-12-17-119746-play-north.png", "<keep>/finds/after-pictures/FEAT.628/e34f986592c491cc843405603ba8750c6727d6a7cc38c64769d6e1b847559097-2026-12-17-119746-play-south.png", "<keep>/finds/after-pictures/FEAT.628/57f4092b831544df2dcf1f59b3331c72f2253a7fd4a8749e3cb55ec81bc9b0b8-2026-12-17-119746-overview.png", "<keep>/finds/after-pictures/FEAT.628/1702b95483b3a5c5dba199703c763ced0187087b60df05595ab5126b12c90452-2026-12-17-119746-close.png"], "scope": "1ff6637f91235e86255aaaaf29e217198559163b1ce76cc72a3525546b05e6b7", "condition": "Artwork sits under the right edge of the minimap and room mode is accessible through the gear", "head": "3c061f3ae089c9983e1d8ac161e3c590e7fd1fbd", "reason": "yes: artwork thumbnail sits at the right edge directly under the minimap, and the room title row carries only a gear with no Modern/Classic button (all four pictures)"}
review: {"reviewer": "bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485", "model": "sonnet", "day": "2026-12-18", "scope": "c64a121dbcbafb77500fad610c4107ab054f64d70c5e6a41ffa89476199ebbcd", "topic": {}, "checks": {"ticket-1": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "ticket-2": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "ticket-3": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "ticket-4": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "fast_check": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "deep_check": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "scenario": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "visual": ["pass", "Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button."], "regression": ["pass", "Primary drag now pans: orbit, selection and custom bindings kept, asserted in input_layer_smoke and input_routing_smoke; header/info-bar changes covered by wave5_ux_smoke."]}}
stage: "user"
branch: "ui/view-pan-dec15"
stage_note: "Visual checks and independent review passed"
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

## Verification 2026-12-17: passed

The pictures the verifier passed it on (kept, FIX.791):
- <keep>/finds/after-pictures/FEAT.628/f9beea481b729b7c64e9866b4816b192aa6fc067d9e086fa7baea0a3e22e2aa3-2026-12-17-119746-play-north.png
- <keep>/finds/after-pictures/FEAT.628/e34f986592c491cc843405603ba8750c6727d6a7cc38c64769d6e1b847559097-2026-12-17-119746-play-south.png
- <keep>/finds/after-pictures/FEAT.628/57f4092b831544df2dcf1f59b3331c72f2253a7fd4a8749e3cb55ec81bc9b0b8-2026-12-17-119746-overview.png
- <keep>/finds/after-pictures/FEAT.628/1702b95483b3a5c5dba199703c763ced0187087b60df05595ab5126b12c90452-2026-12-17-119746-close.png

## Independent review 2026-12-18 · 763918dba760 2026-12-15 · sonnet · bd5b4bb8-3ae3-5b43-b4f3-73012f7f6485

- ticket-1 pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- ticket-2 pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- ticket-3 pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- ticket-4 pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- fast_check pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- deep_check pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- scenario pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- visual pass · Reviewed landed diff 763918dba760 (camera_controller.gd, camera_rig.gd, hud.gd, info_bar.gd, room_name_line.gd); smoke asserts added in tests/input_layer_smoke.gd, input_routing_smoke.gd, wave5_ux_smoke.gd; builder's recorded run client1215g passed 70 and 238 checks (checked.scenario). Picture play-north (119746, kept after-pictures/FEAT.628) shows the artwork thumbnail at the right edge directly under the minimap and a gear beside the room title with no Modern/Classic button.
- regression pass · Primary drag now pans: orbit, selection and custom bindings kept, asserted in input_layer_smoke and input_routing_smoke; header/info-bar changes covered by wave5_ux_smoke.
