# 0236 — A key runs on press unless a bound combo names it; every key is a rebindable binding
Status: superseded by 0483
Date: 2026-12-03   Decided by: the user (FEAT.478's answers)
Tags: ui, input   Tickets: FEAT.478

## The user's words
> counter strike like bindings system - on button press and on button up

> We can binds keys on press, or on release.
> Per default keys are bound on release.
> W+e i guess binds on w pressed, e pressed bith released within some time.
>
> Combo looks for a combination of keys. When all are released and no key is pressed , then collected combo fires.
> W alone - movement
> Shift+w or alt+w different combos.

On Fable's proposal (press by default):
> But exactly W+E and W for movement on press will not work. But you probably mean for all the other keys, right?
> Will we be able to sort them out and warn in case of switch to on-release? May be as a warn in keybinding dialog?

> All keys have to be redefinable

> But this requires an additional handling of the key presses, also in the bindings language

## Context
Before FEAT.478 a play key ran on press, a combo needed Shift (FEAT.45, `KeyCombos`), and four watchers read held keys
on their own: Space's flee, Alt's ghost return, the key hints' Alt, the explorer's per-frame Alt read (Fable's plan,
`<storage>/fable-1203-review/PLAN.md`, section 0). Escape's repeat, Tab and Ctrl+Shift+Esc were compared by key code.

## Decision
- A key runs on press, unless a bound combo names it (exactly its modifiers); then it runs on release, and the combo
  runs once all its keys are up. With W+E bound, W walks on release. A collected set no combo binds runs each key's own
  binding in the order pressed. A combo is two keys with any modifiers (`W+E`, `Shift+W+E`).
- The language: `press:KEY`, `release:KEY`, `hold:KEY` before an input override the rule (no word: the rule). A key's
  press side (none, press, hold) is one slot, its release side another. `#list` and `#cycle` are FEAT.478 slice 2's.
- Every press gets exactly one release: its key up, a modifier of its chord up, or cut off (the window loses the
  keyboard, a dialog or a text field takes it, the link goes down). A `hold:` command is told the release, and whether
  it was cut off; a cut-off release runs `release:` bindings but never a collected key's deferred binding.
- A repeat never runs.
- Every key the game reacts to is a binding in `data/profiles/default/bindings.txt` and can be rebound, the keys
  window's fallback (Ctrl+Shift+Escape) included; the reset to defaults stays reachable by mouse.
- One owner: `KeyPresses` (when) and `InputBindings` (what), `HeldKeys` (what is down); facts rows `input.binding` and
  `input.held`. A key read elsewhere is forbidden (`tests/test_input_owner.py`, the ceiling only falls).

## Why
The user's: combos like W+E without Shift ("W alone - movement"), held and switching effects, and every key
redefinable. Press by default for keys in no combo keeps movement and the F keys instant (Fable's plan, owner 1).

## Consequences
- Refines 0148 (every input is a binding): the binding now also says when it runs.
- Ctrl+Shift+Escape is a default, not a fixed key, against Fable's plan 2.4, which listed it as reserved.
- Slice 2: `#cycle` and `#list`; the keys window's warning where a binding turns a key to on-release.

## Sources
FEAT.478; `<storage>/fable-1203-review/PLAN.md` sections 1.1, 1.4, 2; `src/runtime/hud/key_presses.gd`,
`src/runtime/hud/held_keys.gd`.
