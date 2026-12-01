---
id: "FIX.677"
kind: "fix"
status: "needs-verification"
priority: "P2"
area: "ui/input"
renamed_from: []
owner: "unassigned"
stage: "shots"
stage_note: "landed 2026-11-29; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.677 — Dialogs in first and third person keep the pointer held; no key frees it but Escape
## Goal and scope

The user, 2026-11-28: "check why alt or ctrl do not free mouse pointer when dialog shows up in first person or possibly third
person also".

Today (origin/main 68d930301): `MouseLook` (`src/runtime/world/mouse_look.gd`) holds the pointer while the view looks (first
person always; third person with "Mouse turns the camera"). Only Escape (`InputController.escape()`) and a hand list of
screens free it: the large map, character sheet, inventory, profile and start screens (`set_looking(false)` callers). A
dialog opened through `DialogStack` (Settings, keys, cards, editors, confirmations, a MUME dialog) leaves the pointer held, so
the dialog cannot be clicked. Alt is the ghost peek (`navigator.end_peek()` on release) and Ctrl has no pointer role, so
neither frees it.

- Any dialog that DialogStack shows frees the pointer while it is open; when the last one closes, looking resumes only if
  it was looking before (never grab the pointer back into a view that was not looking).
- A held modifier frees the pointer for as long as it is held (the common game convention). Alt already peeks, so the
  free key is Ctrl by default, a Keys binding (`pointer.free_hold`), not hard-coded. Design call recorded below.
- Third person with the setting on behaves the same.

## Acceptance

- First person: open Settings (or any DialogStack dialog): the pointer is free and the dialog is clickable; close it: looking
  resumes.
- Holding Ctrl in first person frees the pointer; letting go takes it back (unless a dialog is open).
- Alt still peeks; Escape still toggles as today.
- Same in third person with "Mouse turns the camera in third person" on.

## Validation

Unit test over MouseLook + DialogStack (open/close order, nested dialogs, hold key); hud_smoke updated; plain quick_gate.

## Decisions and evidence

- Ctrl as the hold key: Alt is taken by peek (InputController._input, map_explorer.process_frame_work). Decided by Fable,
  2026-11-28; the user may pick another. Hard-coded (`CameraController.FREE_POINTER_KEY`) until FEAT.365 makes it a binding.
- The character sheet keeps looking (its 2026-09-30 design: glanced at while looking around, Escape frees the pointer
  first): it is marked `DialogStack.KEEPS_LOOK`. Every other dialog frees the pointer while open.
- One rule with the large map's: `CameraController.keep_map_pointer()` each frame.

## Handoff / resume

Updated: 2026-11-28 Europe/Berlin
Commit: fix/677-pointer
Implemented: an open DialogStack dialog (but the sheet) or held Ctrl frees the pointer while the view looks; looking resumes when
both are gone, only if it was looking. input_routing_smoke checks Settings open/close and Ctrl hold in first person.
Validation: tests/run_all.sh --no-cache input_routing_smoke first_person_smoke character_sheet_smoke thing_card_smoke
mouse_look_smoke menu_smoke inventory_smoke: 7/7 on arch; quick_gate at landing.
Next action: none.
Blockers / unverified: the user's feel in the game; Ctrl as a rebindable key waits for FEAT.365.
