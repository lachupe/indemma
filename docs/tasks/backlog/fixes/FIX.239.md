---
id: "FIX.239"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "fix"
legacy_id: "FIX.239"
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.239 — Mouse on a figure: same bindings in every view and in the room info panel
## Goal and scope

The user, 2026-10-17, testing FEAT.58 in main: "The right click works on mobs in normal view, but does not work in room
view. It should be consistent. Left click in room info and left click in the world (right click, middle click etc) is
the same as in the world."

Observed: right-click on a mob opens the details dialog in the normal view, but not in the Room view (camera preset).

Wanted: one rule for the mouse on a figure (mob or player): the mouse Bindings (`play:Left on mob`, `Right on mob`,
`Right on player`, middle, ... ; FEAT.58 decision 1, docs/menu-and-keys.md section 12) apply the same
- in every camera view (normal, Room view, Nearby view, Whole map, first person, large map where figures show), and
- on the figure's row in the room info panel (InfoBar's figure rows): left there = left in the world, right there =
  right in the world (details dialog), and so on.
Paths: RoomMenu.show_room_context(), CommandRunner.right_click(), the view's figure picking, src/runtime/hud/info_bar.gd.

## Acceptance

- Right-click on a mob in Room view opens the details dialog as in the normal view.
- Left/right/middle click on a figure's row in the room info panel does exactly what the same button does on the
  figure in the world, including a player's own rebinding.

## Validation

input_routing_smoke / examine_popup_smoke cases per view and for the panel row; quick gate.

## Decisions and evidence

Recorded in the feature discussion session, 2026-10-17. "Room view" read as the camera preset of that name; if the
worker finds the user meant something else, ask.

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree indemma-ui-fixes); gate and SHA in the
coordinator handoff. What changed: (1) `RoomOccupants.figure_at()` picks a figure by its body on screen (the line from feet to head,
BODY_SHARE of its on-screen height to either side, at least the old 42 px) instead of 42 px round three fixed heights;
close cameras (the Room view preset's, and when the camera moves in past the land) show figures far larger than that.
(2) The room info panel's rows answer every button: `RoomList.row_pressed` -> `InfoBar.row_pressed` ->
`InputController.row_pressed()` -> `CommandRunner.figure_press()`, which runs the same mouse Binding as on the figure in
the world ("Left on mob" target and card, "Right on mob/player" the details dialog, a player's own rebinding, e.g.
Middle). A thing's row keeps its left click.
Validation: examine_popup_smoke (Room view close-up: right clicks across the orc's 480 px body open its dialog -- the old
pick fails these; the row's right, left and a rebound middle), input_layer_smoke, room_card_smoke, hover_card_smoke.
Not verified: the user's own Room view failure could not be reproduced headless (there figures were small and the old
pick also worked); the body pick is the likely cause on a large window. Please check in the game.
