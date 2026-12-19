# 0238 — A key cycles a list its setting owns; a held key peeks through one owner
Status: accepted, revised in part by 0430 (the view cycle moved from Ctrl+T to Ctrl+L; mood on Ctrl+M)
Date: 2026-12-03   Decided by: the user (FEAT.478's answers; the language as proposed in the session)
Tags: ui, input   Tickets: FEAT.478

## The user's words
> Another idea. Holding CTRL and then pressing T cycles through the modes. Ctrl + T both released switches between the
> world and previous or "selected" mode. Can we do that?
> This would be also interesting for mood, alertness and spellcasting modes - anywhere where we have this list of
> options and toggling between two variants

> But this requires an additional handling of the key presses, also in the bindings language

> Will we be able to sort them out and warn in case of switch to on-release? May be as a warn in keybinding dialog?

## Context
ADR 0236 made every key a binding that says when it runs; `#list` and `#cycle` parsed but did nothing. Ctrl+T toggled
the opened-up log by its own code (`#window transcript`), the key hints timed Alt themselves, and the keys window did
not say when a combo turned a key to on-release.

## Decision
- `#list NAME = a, b, c` (a bindings file's line, or typed) gives a list its options; `KEY = #cycle NAME` puts it on a
  key. A quick tap of the chord toggles between the current option and the last other one chosen. Holding the modifier
  and tapping the key again steps through the whole list, a small strip showing it with the candidate marked; letting
  the modifier go commits it, and the option it left becomes the toggle's partner. Escape while the strip shows, or the
  keys cut off, chooses nothing.
- A list is owned by its setting: the owner says its current option and applies one through its own command (mood,
  spellcasting effort, alertness through `#change`, which sends MUME's `change mood X`; the view through `#mode`).
  `#cycle` only names the list. One owner of the cycling, `KeyCycles` in the bindings owner (facts row `input.cycle`).
- Shipped: `view` (World and the opened-up log; FEAT.481 adds the Transcript mode as one more option) on Ctrl+T, and
  `mood`, `cast`, `alert` with no key (Fable's plan names none).
- What a held key shows is `Peeks`' (facts row `hud.peek`): a row `{name, show_after, min_show, max_show,
  spoiled_by_other_key, show(), hide()}`, asked for by `#peek NAME`. The key hints are its first row; Alt's binding is
  `Alt=#peek reveal`, and only the left Alt with no Ctrl counts (AltGr shows nothing).
- The keys window says on a key's row when a combo turns it to on-release ("W now runs on release: W+E uses it") and
  lists all such keys at the top of its Combos.

## Why
The user's words; one owner each, so FEAT.481's modes, FEAT.479's stat peek and FEAT.485's times add a list option or
a peek row rather than a key watcher of their own (Fable's plan, owners 1 and 2).

## Consequences
- Fable's plan 3.3 (Ctrl+T held 0.35 s peeks the other mode) is set aside on Ctrl+T: holding Ctrl and tapping T steps.
  A peek of the other mode, if wanted, is a `mode` row of `Peeks` on another key.
- `#window transcript` and `#hints` are gone (`#cycle view`, `#peek reveal`).

## Sources
FEAT.478; ADR 0236; `<storage>/fable-1203-review/PLAN.md` sections 1.1, 1.2, 1.4, 3.3; `src/runtime/hud/key_cycles.gd`,
`src/runtime/hud/peeks.gd`.
