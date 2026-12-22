---
id: "FEAT.60"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
legacy_id: "FEAT.60"
owner: "unassigned"
closed: "2026-10-25"
---

# FEAT.60 — One action bar for any command: skills, spells, aliases, commands, with or without a key
## Goal and scope

The user, 2026-10-17 (UI topics round): "skills bar: what is it really for? If we have bindings and aliases. It is not
for the F1 - ... now, is it? What may it be useful for then?" Design only for now; no worker until the user says so.

Study 2026-10-17: twelve cells, two ActionButtons rows (6 skills, 6 spells; src/runtime/hud/hud.gd, src/runtime/hud/action_buttons.gd),
holding only skill/spell names from data/ui/skills.json; filled from KnownSkills (prac) when no choice is saved, by the
SkillPicker (click empty / right-click occupied) or `#slot N`; saved per character in profile.json "slots"; keys
slot.1-12 = F1-F12 (and 1-4) since 29bc37e14, rebindable; state shown: dimmed when ActionModel blocks, cast ring,
press light, Alt hint with key, command, knowledge word and mana. Separate: AliasButtons (FEAT.46, buttons.txt,
mouse-only aliases over OB/DB/PB) and the quick strip (src/runtime/hud/quick_strip.gd, SmartPanel suggestions, View > Quick
actions, on as shipped). Its value over bindings: visible state, mouse use, discoverability, per-character memory.

## Decisions with the user (2026-10-17)

1. One bar for any command: a cell holds a skill, a spell, an alias or any command line. Each cell shows its live
   state (dimmed, cast ring, mana cost on the hint) and its bound key when it has one.
2. A cell does not need a key binding ("not necessarily with a binding"): the bar is first a mouse/visible bar; keys
   are optional, bound with #bind as today.
3. The AliasButtons row (FEAT.46) folds into the bar.
4. Filling: a new character's bar starts filled once from `prac` (its fight skills and spells, as default_names()
   does today); after that only the player changes it (picker, `#slot`, and the new any-command entry). Cells the
   player has not set no longer follow later `prac` changes.
5. The quick strip is hidden for now ("it needs more work"): off as shipped, its code kept.
6. (2026-10-17, after testing in main) "it should be possible to set that alias or commands needs input or variable.
   Right now you just drop it into the slot and thats it." When a cell is set (picker's Command line, an alias, or
   `#slot`), it can be marked as asking for input, with a label (`tell:`, `target:`): a click opens the same Prompted
   field as a Prompted binding, Enter runs the cell's command with the typed text as `$0`/`$1`..., Escape cancels.
   Variables in the command (`$target`, `$mob`, the player's own `#var`) are filled at the click; when one is unset the
   click opens the Prompted field for it instead of sending a broken line. Both kept per cell in the profile's slots.

## Open questions (answered by the implementation, 2026-10-17; the user may overrule)

- How a cell is given an alias or a free command: all three ways except dragging. The SkillPicker has a "Command" line
  (label + command line, "Set") over the pictures and a "Your aliases" list (a click puts that alias in the cell under its
  own name); `#slot N =command` and `#slot N LABEL=command` do the same by typing. Dragging an alias in is not built.
- How many cells and whether 6 + 6 stays: 6 + 6 stays (slots 1-12, F1-F12 as before). A third row, the commands row
  (slots 13-24, no keys, 12 cells, one empty cell to add the next), takes what the twelve cannot hold; it stands while it
  holds a cell, or while the twelve are full (so the mouse can start it).
- What becomes of buttons.txt: it stays the data of `#button` and the Keys window's Buttons tab, and is moved into the bar
  once, label by label (ActionBar.migrate(): free cells of the skills' row, the spells' row, then the commands row; the
  labels done are kept in the profile's slots as "migrated", so a later `#button` arrives in the bar too and a cell
  taken off stays off). Sections (`#button |rings`) have no cell and are skipped.

## Check by the user (2026-10-17)

Tried in main. Missing: decision 6 (cells asking for input / variables), the next step of this ticket. Defect filed:
FIX.238 (a choice made from a clicked cell lands in the first free cell).

## Acceptance

- A cell marked as asking for input opens the Prompted field with its label on click and runs with `$0`; a cell
  whose variable is unset asks for it instead of sending.

- A cell can hold an alias or a command and sends it on click; a cell with no key works by mouse.
- A new character's bar is filled once from prac; a later prac change does not move cells.
- Alias buttons no longer stand as a separate row; the quick strip is hidden as shipped.

## Validation

fight_keys_smoke, hud_smoke, a new action_bar_smoke (alias/command cells, no-key cells, fill-once), alias buttons
tests migrated.

## Handoff / resume

Updated: 2026-10-17 Europe/Berlin
Branch: claude/feat-60-action-bar (the sha is in the handover message to the coordinator).
Implemented:
- ActionButtons (src/runtime/hud/action_buttons.gd): a cell may be a command cell, `{"label", "command"[, "icon"]}` kept in the
  same list as the names (profile.json "slots"/<Character>/skills|spells|extras). `use_command()` sends the line through the
  command runner (`run`: aliases, `;`, `#do ...`), also out of the game; it is not dimmed by the action model nor held by a
  cast under way. Keys: a cell of the twelve shows its slot's key in the corner (a rebinding shows); a cell with none, and
  every cell of the commands row, works by mouse. New kind "extras" (the commands row).
- Fill once: a character's first `prac` table fills the skills' and the spells' places from default_names() and the filled
  set is saved (not before the character is named); later tables move nothing; an emptied cell stays empty.
- SkillPicker: a Command line (label, command, Set) and a "Your aliases" section (`commanded` signal).
  CommandRunner: `#slot N =COMMAND` / `#slot N LABEL=COMMAND` (slots 1-24; "slot" is now a RAW client command so `$` stays
  for the click).
- ActionBar (src/runtime/hud/action_bar.gd): the buttons.txt move described above. Hud: `extra_buttons`, `action_bar`; the
  AliasButtons row no longer stands (Hud.aliases, its layout and the corner rule are gone; the class stays for the Keys
  window's icons and for tests/alias_buttons_smoke.gd, wired by CommandRunner.wire_alias_row()).
- Tests: tests/action_bar_smoke.gd (new); tests/alias_buttons_smoke.gd, status_line_smoke, bottom_bars_smoke,
  hud_round3_smoke, input_layer_smoke adjusted to the missing row.
Not done / unverified: nothing captured or shown on screen (no windows by the user's rule); the commands row's width in a
window narrower than twelve cells is not folded; the Keys window's Buttons tab still edits buttons.txt (its entries arrive
in the bar, but a button removed there is not removed from a cell); dragging an alias into a cell; hud.gd edits touch the
corner layout that FEAT.59 also edits (expect a small merge there).

## Handoff — decision 6, cells that ask (2026-10-17)

Updated: 2026-10-17 Europe/Berlin
Branch: feat60-prompted-cells-2026-10-17 (cut from origin/main ea1ba36f9, which holds FIX.238's 0b822183d; merges
origin/feat-discussion-2026-10-17 for this record). The sha is in the handover message to the coordinator.
Implemented:
- A command cell may carry `ask`, the Prompted field's label, kept per cell in profile.json "slots"
  (`{"label", "command", "ask"}`; src/runtime/hud/action_buttons.gd entry_of_item()/saved_of()/put_command()). The cell reads
  "Tell…" and its Alt hint "asks tell:".
- `#slot N -ask LABEL: NAME=COMMAND`; `-ask` without a label asks under the cell's name ("greet:"); `-ask` on a skill is
  refused (src/runtime/app/command_runner.gd put_slot(), slot_ask()). SkillPicker: an "asks" field on the Command line, used for
  the line set and for an alias picked from "Your aliases" (`commanded` now carries the label).
- A click (or the slot's key) goes to CommandRunner.run_cell(): the line's variables, its aliases' too
  (CommandEngine.variables_of(); not $0-$9, not a definition's, not one a `#var` earlier in the line sets) are read at the
  click and kept for the run; one unset or empty opens the Prompted field under its name ("mob:") instead of sending,
  and the text typed stands for it in this click only (no `#var` is set; an empty answer sends nothing). Then a cell with
  `ask` opens the Prompted field under its label; Enter runs the line with the text as $0, $1 ...; Escape sends
  nothing. PromptField.ask() takes an optional handler for this; Escape drops it.
- docs/menu-and-keys.md §12: "Command cells" and "Cells that ask".
- Test: tests/action_bar_smoke.gd prompted_cell_case.
Choices the user may overrule: a typed value for an unset variable is used for that click only, not kept as a `#var`;
an empty value counts as unset (no target picked gives an empty $target). Not done / unverified: nothing shown on the
screen (no windows by the user's rule); changing an existing cell's mark needs the cell set again (picker or `#slot`);
the Keys window does not show the mark.

## Decisions and evidence

- Closed 2026-10-25 by test: action_bar_smoke (alias and command cells with and without a key, cells that ask, fill-once from prac, the alias row no longer in the HUD), fast tier passed on 9bbb62649.
