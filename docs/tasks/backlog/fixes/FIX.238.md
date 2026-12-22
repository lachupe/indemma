---
id: "FIX.238"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
legacy_id: "FIX.238"
owner: "unassigned"
closed: "2026-10-25"
---

# FIX.238 — Action bar: a choice made from a clicked cell lands in the first free cell
## Goal and scope

The user, 2026-10-17, testing FEAT.60 in main: "I click on F6, drop an action, but it places it into at the time free
slot F5."

Wanted: the SkillPicker opened from a cell (click on an empty cell, right-click on an occupied one) puts the chosen
skill, spell, alias or command into that very cell (slot), whatever cells before it are free. Only `#slot` without a
number, if any such path exists, may pick the first free cell. Paths: src/runtime/hud/action_buttons.gd, the SkillPicker,
ActionBar (src/runtime/hud/action_bar.gd).

## Acceptance

- F5 empty, click F6, choose an action: it stands in F6, F5 stays empty; the same in the spells' row and the
  commands row, for a skill, an alias and a free command.

## Validation

action_bar_smoke case (empty cell before the clicked one); fight_keys_smoke; quick gate.

## Decisions and evidence

- Closed 2026-10-25 by test: action_bar_smoke (F5 empty, click F6: the skill, alias and command stand in F6, F5 stays empty), fast tier passed on 9bbb62649.

Recorded from the user's FEAT.60 check, 2026-10-17 (feature discussion session).

## Handoff (2026-10-17)

Branch `fix-ui-defects-2026-10-17` (worktree mume3d-ui-fixes); gate and SHA in the
coordinator handoff. What changed: the action rows (src/runtime/hud/action_buttons.gd) keep each entry's cell (`place`); an empty cell before
a held one is kept as "" in the profile's "slots" list (trailing ones trimmed). An empty cell's click opens the picker
for that very cell; `put()`/`put_command()` put the choice there in cells mode; emptying a cell leaves it empty instead
of moving the later ones left; the cells are laid out in place order; FightKeys' positional plan uses the place, so
F6 stays the cell's key. `#slot N` puts in cell N as well. ActionBar's buttons.txt move takes the first empty cell.
Validation: action_bar_smoke (F5 empty, click F6: the skill stands in F6; an alias in the spells' row; a free command
in the commands row; F6's key), fight_keys_smoke, action_buttons_smoke, skill_slots_smoke, action_cutover_smoke.
