---
id: "FEAT.366"
kind: "feature"
status: "done"
priority: "P1"
area: "gameplay/input"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.366 — Client language 1b: selection apart from the target; $target and $door the player's; door clicks; one #examine

Area: gameplay/input
Depends on: FEAT.365
Owner: unassigned

## Goal and scope

Spec: [docs/tasks/client-language/spec.md](../../client-language/spec.md), "Selection and target" and "Variables".

- Selection apart from the target: new state beside `TargetState.selected` (`target_state.gd:32`), which today holds
  both (`command_runner.gd:389-394`, `input_controller.gd:398-401`). `#select X` sets what cards and dialogs show;
  `#target X|next|prev|ally|clear` sets whom fight commands hit; the fight's own pick keeps working.
- Shipped mouse bindings: `Left on mob=#select $mob`, `Double Left on mob=#target $mob`, `Right on mob=#examine $mob`,
  `Left on item=#select $item`, `Double Left on item=#take $item`, `Tab=#target next` (same for players).
- `$target` and `$door` become the player's variables: `CommandRunner.game_var()` (`command_runner.gd:377-383`) no
  longer fills them; `door_word()` stops feeding `$door`. The Target/Door line shows the player's values.
- A click on a door sets `$door`: `thing_at()` (`command_runner.gd:562-594`) gains a door branch, so
  `Left on door` bindings fire.
- One `#examine X`: a figure opens the details dialog, a thing is examined as typed; `#examine_dialog` goes (the
  migration rewrites it). `#card` takes an optional argument.

## Acceptance

- `#select` leaves `$target` unchanged; `#target` leaves the card unchanged; Tab changes only the target.
- A bound command with an empty `$door` says "There is no door here." and sends nothing.
- `Left on door=#var door=$door` sets the variable from a click.

## Validation

Input layer and target smokes; `tools/quick_gate.sh`.

## Decisions and evidence

Split out of T1 by Fable, 2026-11-27 (the split needs new state); `#examine` merge and `$door` precedence (click, then `#var`) decided by Fable, 2026-11-27.

## Handoff / resume

Updated: 2026-11-28 (built on feat/selection-target)
Commit: see the branch head
Implemented: `TargetState.shown` (selection) beside `selected` (target); `#select`, `#target X|clear`, `#card [X]`, one `#examine` (`#examine_dialog` removed, rewritten by a second RulesMigration pass with its own marker); `$target` and `$door` the player's variables (`game_var()` no longer fills them; `$target` follows the target in `CommandRunner._begin()`); a door branch in `thing_at()` (`CommandRunner.door_at()`); shipped mouse bindings changed; Door of the variables line shows the player's `$door` first.
Validation: tests/selection_target_smoke.gd (new, fast); thing_card, room_card, keeper_card, examine_popup, input_routing smokes adapted (a click selects, no longer targets); scripts_compile_smoke; quick gate.
Next action: coordinator lands.
Blockers / unverified: thing_card_smoke's chest menu checks fail on main too (not from this ticket). The door hit test (screen box of the leaf or doorway) is not exercised against a baked room by a test. The row marked on the room card is the selection only (an opponent taken as target no longer marks its row).

2026-11-29, the user's try: "targeting works, tab works"; door clicks set $door once, then no more: FIX.695.
