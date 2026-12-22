---
id: "FEAT.48"
kind: "feature"
status: "done"
priority: "P2"
area: "hud"
legacy_id: "FEAT.48"
owner: "unassigned"
closed: "2026-10-16"
---

# FEAT.48 — Free space of room info and Log passes the mouse to the world

*(the user, 2026-10-16: "Click, right clicks etc - all mouse events landing on 'free' space in room info and log (may
be not transcript, dont know) should be passed further to the underneath surface - the main game rendering view. Right
now right click and rotation does nothing etc.")*

## Goal and scope

Over the parts of the room info panel (`InfoBar`) and the Log window (`ConsolePanel`: the compact Log view and the
Main transcript) that show nothing to take the mouse, every mouse event reaches the 3D view as on the open view: left
click (InputController / the play context's picks), right click (the room menu), right drag (orbit), middle drag
(pan) and the wheel (zoom). Text you can select, a Log line (its right-click menu), a list row, a button, the name's
tooltip and the scroll bar keep the mouse.

Owned paths: `src/runtime/hud/passing_text.gd` (new), `src/runtime/features/console_panel.gd`, `src/runtime/hud/info_bar.gd`,
`src/runtime/hud/room_list.gd`, `tests/input_layer_smoke.gd`.

## Acceptance

- Under the last line of the compact Log and of the Main transcript, over the room's description, under the rows of a
  room list that fits, and over the panels' margins: click, right click, right drag, middle drag and wheel reach the
  world.
- Over a Log line, a Main line and a list row they stay in the panel: a Log line's right click opens the Log menu, a
  row click picks its figure, a left drag begun on a line stays the transcript's below the line too.
- A Log long enough to scroll keeps the wheel, also at its end (FIX.23: no zooming the game behind).
- No window covers the room info panel (layout untouched).

## Validation

`./run.sh --headless --script tests/input_layer_smoke.gd` (new section `panels_pass_the_mouse()`, run first in the
test while the Log holds one line), and `tools/quick_gate.sh input_layer_smoke input_routing_smoke`. Synthetic
InputEventMouseButton/Motion through `Input.parse_input_event()`; the baseline is the same five gestures over the open
view. Before the change every free point failed all five (red run reproduced the report).

## Decisions and evidence

- Swallowers found: the Log's and transcript's `RichTextLabel`s (default STOP, covering the whole body under the lines),
  the room list (`RoomList`, STOP over its whole rect, which expands to fill the card's lower part), and the room's
  description (`RichTextLabel`, STOP, not selectable). Containers (`PanelContainer`, `VBoxContainer`) were already
  PASS; they are now set IGNORE explicitly.
- No forwarding: the free space is simply not part of the control (`_has_point()`), so the engine sends the event on
  and it becomes unhandled input for the existing handlers (`OrbitRig._unhandled_input`, `InputController`). No second
  camera path.
- `PassingText` (RichTextLabel): its lines are a row the whole label wide, their short end included; free space is
  only below the last line drawn (top margin + content height − scroll). A Log line is a row with its own right-click
  menu, so a per-glyph cut was not wanted.
- `RoomList._has_point()`: the rows, or the whole list while it scrolls (its wheel, FIX.23); under the last row of a
  list that fits, and over its dim message, the pointer is the world's.
- Description: `mouse_filter = IGNORE` (selection is off and it has no links); the name keeps PASS for its tooltip,
  exits and doors were already PASS.
- **Main transcript decision:** treated the same as the Log: its lines are text (selection), the free space under the
  last line and the panel's margins pass through. Once the transcript is full there is no free space left but margins.

## Handoff / resume

Updated: 2026-10-16 (Europe/Riga)
Commit: `ddbbebd25` on `claude/hud-mouse-passthrough` (cut from origin/main `28a7482f2`)
Implemented: PassingText for the Log/transcript labels, RoomList._has_point, IGNORE on the panels' grounds, columns and
the description; the input_layer_smoke section.
Validation: `tools/quick_gate.sh input_layer_smoke input_routing_smoke wheel_panels_smoke room_card_smoke room_window_interaction_smoke session_smoke hud_smoke` PASSED on ddbbebd25 (10 of 10, 189 s, none cached; log copied to the coordinator's side-session notes as feat48-gate-2026-10-16.log).
Next action: the user's check (docs/revision.md, coordinator section of 2026-10-16, Online).
Blockers / unverified: real mouse on screen not tried (headless only). A synthetic left drag selects nothing headless
with or without the change, so the check is that the press and drag reach the transcript, not that text gets selected.
Proposed TODO / changelog text: "FEAT.48: the free space of the room info panel and the Log (under the last line, the description, under a short list's rows, the margins) passes clicks, right clicks, right/middle drags and the wheel to the 3D view; lines, rows, buttons and a long Log's wheel stay the panel's (FIX.23). The user's check: docs/revision.md, Online."

The user, 2026-10-16: "Mouse events propagation works." Done.
