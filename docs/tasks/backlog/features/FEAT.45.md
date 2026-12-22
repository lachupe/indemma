---
id: "FEAT.45"
kind: "feature"
status: "done"
priority: "P1"
area: "gameplay/input"
legacy_id: "FEAT.45"
owner: "unassigned"
closed: "2026-11-02"
---

# FEAT.45 — Two-key combos: hold two letters together, the binding fires when both are released
## Goal and scope

The user, 2026-10-15, after reviewing their Powwow warrior setup for mume3d. Two-letter aliases (we, ws, wd: wield main, defensive, in-between weapon) as key combos: "pressed w + pressed
e, then released both". A new Binding kind beside keys and chords (CONTEXT.md: Binding). Single-letter aliases are
on Shift+letter (the user's Core profile, bindings.txt); W A S D Q E without Shift still walk. Design problem to
settle with the user first: W and E walk on key-down today, so a combo would walk before it is known to be a combo
(options: letters of a combo act on release, or a short wait only for letters that start a combo, or combos only
with a modifier held). Typed in the command line, the aliases keep working as text.

## Acceptance

- Holding two keys together and releasing both runs the combo's Command, once.
- Walking with a key that starts a combo still feels immediate (the agreed option), and a test shows both.

## Validation

`tests/key_combos_smoke.gd` (pure KeyCombos/InputBindings checks, then the explorer with no map and a recording
link): a combo fires once whichever key is let go first; Shift+W alone runs its single binding; plain W walks on its
press before any release; repeats swallowed; a third key that makes no combo acts as usual.

## Decisions and evidence

Decided 2026-10-15: the coordinator's recommendation, the user said "continue building" (record kept open to
revisit): combos are written with Shift held, `Shift+W+E`, so plain W/E walking stays instant. Holding Shift and two
keys, then releasing both (any order), runs the combo's Command once. Only a Shift+key that starts some combo waits
for its release; released alone it runs its own Shift+key binding (the user's single-letter aliases on Shift+A/W/Q/E/
Z/X/C/Y). Exactly two different keys, Shift required (Ctrl/Alt/Meta may be added), order-insensitive, play context
only. Not done: a combo typed via the window's Press… capture (combos are typed as text), and combos without Shift.

## Handoff / resume

Updated: 2026-10-15 evening (local time)
Commit: 9ef5e9597 on branch `claude/input-combos-buttons-slots` (worktree /home/db/mume/mume3d-keys), from origin/main b5319495a
Implemented: `InputBindings` parses `Shift+W+E` (Spec.combo); `KeyCombos` (src/runtime/hud/key_combos.gd, pure) holds the press/release state; `InputController` asks it in `_unhandled_key_input` (press) and `_input` (release); `CommandRunner.key_layers()` refreshes it from the bindings in effect; `#bind` help and docs/menu-and-keys.md §12.
Validation: key_combos_smoke PASS (26 checks). Branch gate: quick_gate at a83222be4 PASSED 7/7 (alias_buttons, input_layer, key_combos, slot_bindings, scripts_compile, architecture, overlay_source; /tmp/mume3d-gate-124769); the wider run at 9faf63d07 passed 17 of 18 (key_layers, slot_keys, key_map, fight_keys, key_hints, menu, hud_round3, skill_slots, action_buttons, hud_lower_right, command_engine, input_layer and the new smokes; /tmp/mume3d-gate-80116), the one failure alias_buttons_smoke's leak check (an orphan node in the test), fixed in a83222be4.
Next action: none; the user tries the combos in real play.
Blockers / unverified: real keyboards (key rollover with Shift and two letters, OS/IME), live MUME.
Proposed TODO / changelog text: FEAT.45: two-key combos `#bind Shift+W+E=we` run once when both keys are released; a Shift+letter that starts a combo acts on release and still runs its own binding alone; plain WASD walking unchanged. Decision (Shift-held combos) open to revisit. Unverified on real keyboards.

## Review 2026-11-02

The user's look (tools/verify_tickets.py review page): approve.
