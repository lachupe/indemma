---
id: "FIX.233"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.233"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.233 — Escape closes dialogs out of opening order (figure card + examine popup)
## Goal and scope

The user, 2026-10-16: "escape first closes the last open dialog, then the previous open dialog. If you
examine the mob, you first right click the mob, then click on examine. two dialogs open".

Wanted: each Escape closes only the most recently opened dialog, then the one before it, in reverse
opening order (a stack: `DialogStack`, CONTEXT.md "Close dialog"). A dialog that opens another stays below
it; Escape with no dialog open stays Play escape.

Owned paths: `src/runtime/hud/dialog_stack.gd`, `src/runtime/hud/examine_popup.gd`, `src/runtime/hud/thing_card.gd`,
`src/runtime/hud/character_sheet.gd`, `src/runtime/hud/trade_windows.gd`, `src/runtime/app/command_runner.gd` (join_known only),
`tests/input_layer_smoke.gd`.

## Acceptance

- Figure card up, Examine pressed, the examine popup up: Escape closes the examine popup only; the next
  Escape closes the card; the next is Play escape.
- Room details window, then the Gag editor: Escape closes the Gag editor, then the details window.
- A dialog shown again while already up (a new examine replacing the popup, the card moved to another
  subject, a trade window brought to the top) counts as opened then.
- The character sheet and the trade windows close through the same stack, in their opening order among
  the other dialogs (the sheet keeps freeing the first-person pointer first).

## Validation

`tests/input_layer_smoke.gd` (new cases); `tools/quick_gate.sh input_layer_smoke hud_smoke`.

## Decisions and evidence

- Closed 2026-10-25 by test: examine_popup_smoke and input_layer_smoke (Escape closes the examine card, then the figure card, then the dialogs in reverse opening order), fast tier passed on 9bbb62649.

Cause: the examine popup (FEAT.33, `ExaminePopup`) never joined `DialogStack` ("No key of its own (no
Escape)"), so with the card and the popup up Escape closed the card, the older one, and the popup stayed
under every further Escape (Play escape ran instead). The character sheet and the trade windows read
Escape themselves after the stack, so any joined dialog was closed before them whatever the order.
Opening order was a microsecond clock read at visibility_changed; two dialogs opened in one tick could tie,
and a dialog shown again while already visible kept its old place.

## Handoff / resume

Updated: 2026-10-16 (local time)
Commit: 056c8b473 on `claude/esc-dialog-order` (from origin/main 78e37c98f); handoff edit on top
Implemented: the examine card (`CommandRunner.join_known()`), the character sheet (`CharacterSheet.back()`) and
the trade windows join `DialogStack`; `DialogStack.raise()` for a dialog shown again while up (new examine, the
thing card moved to another subject, a trade window brought forward); the opening order is a count kept on the
main loop instead of `Time.get_ticks_usec()` (ties). CONTEXT.md "Close dialog" says top-most = opened last.
Validation: `tools/quick_gate.sh examine_popup_smoke input_layer_smoke hud_smoke character_sheet_smoke
trade_windows_smoke input_routing_smoke keeper_card_smoke room_card_smoke` PASSED, 11 of 11, 264 s, at 056c8b473
(log: side-session-notes/local_c4a5e84c-.../fix233-gate-2026-10-16.log). New checks in examine_popup_smoke: card +
Examine → Escape closes the examine card only, then the card; examine card raised by a new examine; room details
window + Gag editor → Escape closes the Gag editor, then the details window.
Next action: the user's revision rows (docs/revision.md, FIX.233).
Blockers / unverified: not tried in the live client. The right-click room menu is Godot's own PopupMenu: it closes
itself on Examine and takes its own Escape, so it never stacks with the examine card. The inventory (with the doll)
was already in the stack and is untouched (FEAT.25 owns those files).
Proposed TODO / changelog text: FIX.233 — Escape closes only the dialog opened last, then the one before it: the
examine card (Examine on a figure's card or in the right-click menu) now joins the dialog stack and goes before the
figure's card; the character sheet and the shop/guild/inn/trophy windows close in the same order. Check: the
revision rows.
