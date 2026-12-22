---
id: "FIX.149"
kind: "fix"
status: "done"
priority: "P1"
area: "hud/window-interaction"
legacy_id: "FIX.149"
owner: "unassigned"
closed: "2026-11-02"
---

# FIX.149 — Room, details and transcript windows: contextual resize grips, foreground details and Escape

## Goal and scope

User feedback, 2026-10-13 (Europe/Berlin), on FEAT.26. Fix the window behavior
alongside the presentation work in [FEAT.27](../features/FEAT.27.md).

- Room information, Details and transcript/log resize corner marks should not
  sit on the screen permanently. Reveal resize affordances when the user clicks
  into/activates that window, interacts with a resize edge, or is dragging it;
  hide them again when the window is inactive. Exact activation/hover policy
  is an implementation detail; always-visible faint corner notches are rejected.
- Details must appear above other HUD windows and cover their contents where
  they overlap. The covered controls must not draw or receive pointer actions
  through Details. This includes top-level grip controls and later-opened windows;
  Details should remain a usable floating window, following/pinning as before.
- Escape closes the open Details window. Route it through the existing HUD
  dismissal/input path so the handled key does not also trigger unrelated game
  actions or close another window. Reopening still works, with existing pin/
  room-following behavior preserved.

Relevant implementation: `src/runtime/hud/dock_grip.gd`, `info_bar.gd`,
`room_details_window.gd`, `hud.gd`, `src/runtime/features/console_panel.gd` and the
existing window/Escape input routing.

## Acceptance

- Inactive room, Details and transcript/log panels have no permanent corner
  handles. Activation/edge interaction reveals usable resize affordances and
  dragging keeps them visible until completed. Size persistence still works.
- Open Details overlaps room information, transcript/log and other HUD panels
  in front, blocking pointer input to covered controls, including their grips.
- Escape dismisses Details once, consumes the dismissal, and does not also
  dismiss unrelated windows or affect gameplay. Details can then be reopened.
- Pinning, following the viewed room, copy text/JSON, scroll and resize remain
  functional, with developer visibility unchanged.

## Validation

Focused hud_resize_smoke (real pointer capture), room_card_smoke, hud_smoke,
console_lines_smoke, input_routing_smoke and room_window_interaction_smoke. Add regression coverage for
inactive/active/dragging grip states, overlapping input, draw ordering and Escape.
Run tools/quick_gate.sh with the changed/named checks once for the combined UI
work. Visual acceptance: overlapping windows, inactive/active handles, drag,
Escape/reopen, long Details content and Developer on/off.

Development: hud_resize_smoke passed 22 checks; the new map-free
room_window_interaction_smoke passed 36 checks with real pointer and key events.
The new smoke covers grip visibility/capture/reset, covered controls and resize
edges, later popup layers, outside-window input, Escape and key repeats, parent
card hide/show, reopening, pin/follow, developer copy filtering and scrolling.
Input-routing regressions also cover command/search focus, camera/minimap state,
inventory/expanded-map preservation and first-person pointer capture.
Final worker gate: tools/quick_gate.sh hud_resize_smoke room_card_smoke hud_smoke
console_lines_smoke PASSED in 204 s: 9/9 Godot checks (none cached), 5 Python
modules, JSON/UID checks. Includes changed input_routing_smoke and the new
room_window_interaction_smoke, plus script compile and architecture/overlay checks.
In-game visual acceptance is still required.

## Decisions and evidence

- User screenshot shows the Details window over A Dusty Trail. Feedback rejects
  permanently visible resize controls and asks for foreground Details/Escape.
  Reference is preserved by FEAT.27.
- FEAT.26 describes a faint corner notch always visible and a non-modal Details
  window beside room info; this feedback updates that intent. Edge hit areas can
  remain usable while their decoration is hidden.
- Clicking a HUD window need not give its buttons keyboard focus: preserve the
  client's existing play-key ownership while tracking active pointer interaction.

- Implementation decision: resize decoration is shown only on edge/corner hover
  or during drag. No permanent active-window notch; hit areas stay available.
- Details uses an InfoBar-owned foreground CanvasLayer (5), above the ordinary
  popup layer (4), with an opaque panel and its grips on the same canvas.
  Hiding the room card also hides this canvas. It remains non-modal outside its
  rectangle; native file pickers keep their existing input priority.
- Escape is handled before command/search fields or other HUD dismissals through
  the shared Details.dismiss() path. A consumed dismissal preserves focus/text;
  holding Escape does not subsequently release the command line on key repeat.
  With Details absent, ordinary Escape routing remains available.

## Handoff / resume

Updated: 2026-10-14 (Europe/Berlin).
Branch/worktree: `opencode/feat-27-room-ui`, `/home/db/mume/mume3d-feat27` (the double-check;
the implementation itself landed from `codex/room-ui-followup`).
Double-checked 2026-10-14 (the user: "double check FIX.146", the number this fix had before
the renumbering): code review of dock_grip.gd, info_bar.gd, room_details_window.gd,
input_controller.gd and console_panel.gd against the acceptance, and the focused smokes on
main. room_window_interaction_smoke 36/36, hud_resize_smoke 22/22, room_card_smoke 137/137,
console_lines_smoke, hud_smoke 159 and input_routing_smoke 222 (the last two need an
explicit `-- --map=`, a run.sh detail, not a defect). One real defect found and fixed here:
`src/runtime/hud/dock_grip.gd`'s hide-reset handler called `queue_redraw()` with a stray extra
paren. One narrow gap left open, recorded rather than changed: with a native file picker
open, `input_controller._input` returns before the Details dismissal, so an Escape goes to
the picker instead of Details (echoed Escapes are dropped before it either way); no smoke
covers that case and Details is not open during a picker in normal play.
Implemented: contextual resize decoration; foreground/opaque Details and its
resize grips; unified close-button/icon/Escape dismissal with key consumption and
repeat suppression. FEAT.27 layout, tooltips, stats and icon wiring remain separate.
Development logs: `/home/db/mume/storage/room-ui-followup-2026-10-13/fix146-hud-resize-development.log`
and `fix146-room-window-development.log` (22 and 36 checks passed).
The synthetic window smoke's cleanup reports static GDScript/JSON resource leaks;
verbose `fix146-room-window-cleanup.log` identifies no leaked Nodes. It does not
show orphan Details/grip windows; all functional assertions pass.
Final gate: PASSED (204 s, 9 Godot checks and 5 Python modules). Summary at
`/home/db/mume/storage/room-ui-followup-2026-10-13/fix146-final-gate.log`; full logs
from `/tmp/mume3d-gate-323055` copied to `storage/room-ui-followup-2026-10-13/fix146-gate/`.
Shared-engine shutdown also reports cached resource/RID cleanup diagnostics;
there are no SCRIPT ERRORs or failed test assertions. Commit/SHA is the branch
implementation commit carrying this record.
Next action: designated integrator lands the branch, then user checks visuals in-game.
Unverified: in-game appearance and overlap readability; no screenshot/live run requested.
Proposed changelog: resize handles appear only on hover/drag; room Details covers
other HUD windows and closes on Escape without losing typed input or changing the view.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
