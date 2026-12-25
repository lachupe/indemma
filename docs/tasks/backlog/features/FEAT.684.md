---
id: "FEAT.684"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"scenario": "A window dragged and resized in the HUD stands where left after its settings are read back", "live": "The user moves and resizes windows in play; after a restart they stand where left"}
topic_plan: "self"
fast_check: "tests/window_move_resize_smoke.gd: move, resize, least size, reopen, settings round trip"
deep_check: "Room Details and Field Intel smokes on the shared frame"
implementers: ["3998b205-81cc-50a1-b751-3a9f4c397f13"]
landed: "398fc2b7cc88 2026-12-20"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.684 — Game windows move, resize and keep their place between starts
## Goal and scope

Request: the user, 2026-12-19 (HUD): "Lets make all dialog windows used in game (at least the main playable time)
resizable (from certain min size) and movable. Rememner sizes and positions for the next start."
Outcome: one owner, `WindowFrame` (src/runtime/hud/window_frame.gd), gives every game window a move (drag its title or
free background), a resize (right, bottom and corner grips, the room card's `DockGrip`), a least size, and a kept place
saved in the HUD settings (`hud.windows`); a double-click puts a window back. Windows: every popup `WindowPlace` places
(login, account, profile, start, character sheet, inventory, readers, skills, trade windows, keys, docs, log-off,
fate, char copy/reset, graphics and others), the group window, Settings, the log's settings, the loot dialog, Room
Details, and Field Intel. Room Details' own dragged size and Field Intel's own drag and saved offset are removed.
Exclusions: cards tied to a point (examine, thing card, hover card), the room card and the log (own grips, ADR 0394),
native `AcceptDialog` windows.
Depends on: FEAT.526 (rewrites Field Intel; Field Intel moves to WindowFrame on top of it once it lands).
Constraints: ADR 0435 (this decision); ADR 0394 (room card width, unchanged); ADR 0433 (Field Intel's default place).

Fact and owner: new: ui.window_rect, owner src/runtime/hud/window_frame.gd:settle

## Acceptance

- Dragging a game window's title or free background moves it; its size stays.
- Dragging its right edge, bottom edge or corner resizes it; it never goes under 240 x 140 or what its content needs,
  and its scrolling body shrinks to the height given.
- Closing and reopening a window brings it back where it was left; after a restart (settings read back) too.
- A kept place outside a smaller screen is brought inside it.
- Double-clicking the window's free background puts it back at its own place and size.
- Buttons, lists and fields inside windows work as before (a press on them does not move the window).
- No window keeps its own drag or size code (fact ui.window_rect's forbid).

## Validation

- tests/window_move_resize_smoke.gd (new): move, resize, least size, reopen, settings round trip, small screen, double-click.
- tests/room_window_interaction_smoke.gd: Room Details grips on the shared frame.
- tests/wave4_dialogs_smoke.gd: Field Intel drag and reset on the shared frame.
- Live: the user drags and resizes a few windows in play and restarts.

## Decisions and evidence

- The user's request above; ADR 0435.

## Handoff / resume

Updated: 2026-12-19
Commit: feat/hud-movable-windows-1219 @ 398fc2b7cc
Implemented: WindowFrame (move, resize grips, least size, kept place in hud.windows, double-click reset) for every
WindowPlace popup, the group window, Settings, the log's settings, loot, Room Details and Field Intel (on top of
FEAT.526); Room Details' and Field Intel's own drag/size code removed; ADR 0435; fact ui.window_rect.
Validation: quick_gate passed 5/5 (window_move_resize_smoke 10 checks, room_window_interaction_smoke,
wave4_dialogs_smoke, scripts_compile, overlay_source) and handover_check ok. Also passed by hand: settings_window,
log_settings, group_window, loot_dialog, window_frame, account_screen, character_sheet_layout, info_window, menu
smokes. window_region_smoke fails on main as well (FIX.1290), not from this branch.
Next action: land; then the user moves and resizes windows in play and restarts (live check).
Blockers / unverified: not yet tried in the live game; UI-scale changes between starts keep the place in HUD units.

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
