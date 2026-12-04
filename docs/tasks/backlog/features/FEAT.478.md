---
id: "FEAT.478"
kind: "feature"
status: "needs-verification"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "9186efbf31ce 2026-12-03"
stage: "shots"
branch: "feat/bindings-478-s2"
stage_note: "test-only by the verify backlog's reading 2026-12-04 (nothing a room picture shows): python3 tools/verify_tickets.py prove FEAT.478 on a main checkout with a Godot slot"
prove_by: "key_cycles_smoke,key_hints_smoke,key_presses_smoke,peeks_smoke,test_default_bindings.py,test_input_owner.py"
---

# FEAT.478 — Press and release bindings (+cmd / -cmd), combos that fire on the second key, held and switching effects

## Goal and scope

The user, 2026-12-03 (exact words):
"I guess we in general need counter strike like bindings system - on button press and on button up.
I actually requested support for button combinations like W+E.
I mean press W and hold, press E then either it already firest or waits for button release of both -> wield pounding weapons (analogue to my we alias, but since W is taken, i make it W+E binding)

But we should have som econtinuous effects possible or some switching commands possible on button press and button release"

Two-key combos exist (FEAT.45, done: the binding fires when both keys are released). New:
- a binding may have a press command and a release command (Counter-Strike's `+cmd` / `-cmd`), for held effects (show while
  held) and switches (one command down, another up);
- a combo may fire on the second key's press instead of on release (per binding), so W+E can wield the pounding weapons at once
  while W alone keeps its own binding (the user's `we` alias as W+E);
- repeat is never sent while held unless the binding asks.
One owner: InputBindings (FEAT.365's resolver); the keys window and `#bind` show and set press/release and fire-on.

## Acceptance

- `#bind` and the keys window take a press and a release command, and a combo's fire-on (press of the last key, or release of all).
- W held then E pressed fires W+E's command at once when so bound, and W's own binding does not fire.
- A press/release pair always sends its release, also when focus is lost while held.

## Validation

input smokes: press/release order, focus loss, combos both ways, the keys window lists them.

## Answer 2026-12-03 (Fable's question)

Fable asked whether W+E may work without Shift. The user (exact words): "didn't quite get it.
We can binds keys on press, or on release.
Per default keys are bound on release.
W+e i guess binds on w pressed, e pressed bith released within some time.

Combo looks for a combination of keys. When all are released and no key is pressed , then collected combo fires.
W alone - movement
Shift+w or alt+w different combos."
So: a binding fires on release by default (on press when bound so). The keys pressed while any is held are collected; when
all are released, the collected set fires as one binding: W alone is W's binding (movement), W+E is the combo, Shift+W and
Alt+W are combos of their own. Check today's movement keys against "release by default" and say in the slice how W
keeps feeling instant.

## Answer 2026-12-03 (Fable's plan, `<storage>/fable-1203-review/PLAN.md`)

Fable proposed keys on press by default, on release only for a key the player puts in a combo. The user:
> But exactly W+E and W for movement on press will not work. But you probably mean for all the other keys, right?
> Will we be able to sort them out and warn in case of switch to on-release? May be as a warn in keybinding dialog?

Decided: a key fires on press, unless it belongs to a combo; then it fires on release, and the combo fires once all its
keys are up (with W+E bound, W moves on release). The bindings dialog warns where a binding turns a key to on-release
("W now fires on release: W+E uses it") and lists the keys that changed so. The PLAN's key table (section 2) is the
default map; the user's own words above override any line of it that differs.

The user, same day: "All keys have to be redefinable". Decided: every key the game reacts to is a binding in the one
bindings owner and can be rebound in the bindings dialog: movement, the F keys, Alt's reveal, Ctrl+T, Keypad Enter's
stat peek, Escape's close, the keys-window fallback (PLAN.md's fixed Ctrl+Shift+Esc becomes a default too; a reset to
defaults stays reachable from Settings by mouse). A contract test forbids a key read outside the bindings owner
(ratchet to 0).

## Answer 2026-12-03: cycle bindings (the user)

> Another idea. Holding CTRL and then pressing T cycles through the modes. Ctrl + T both released switches between the
> world and previous or "selected" mode. Can we do that?
> This would be also interesting for mood, alertness and spellcasting modes - anywhere where we have this list of
> options and toggling between two variants

Decided: a binding kind `cycle` in the bindings owner, over a named list of options (the views of FEAT.481, mood,
alertness, the spellcasting mode). A quick tap of the chord (both keys released) toggles between the current option
and the last other one chosen ("selected"). Holding the modifier and tapping the key again steps through the whole
list, shown in a small strip beside where that setting shows (the views by the log, mood and alertness in the lower
right); releasing the modifier commits the highlighted one, which becomes the toggle's partner. Each list has one
owner (its setting); the cycle binding only names it. Rebindable like every key.

## Answer 2026-12-03: the bindings language (the user)

> But this requires an additional handling of the key presses, also in the bindings language

Proposed in the session and recorded as the language to build (the user may still change it):

```
press:F1      = #cast 1             # event words override the default rule
release:W     = north
hold:KP_Enter = #peek stat          # shown while held, at least 3 s
W+E           = wield pounding weapon
#list view    = world, log, transcript
#list mood    = wimpy, normal, aggressive, berserk
Ctrl+T        = #cycle view         # tap: toggle the last two; hold Ctrl + tap T: step; release Ctrl: commit
```

- The events: press, release, hold, combo (A+B), cycle. No event word: the default rule (on press; on release when
  the key is part of a combo).
- The engine (the one bindings owner) tracks held modifiers, taps while a modifier is held, and the modifier's release
  as the commit.
- A list is owned by its setting (the views, mood, alertness, the spellcasting mode); `#cycle` only names it.
- The bindings dialog edits the same thing as fields (key, event, command), with the combo warning; the text form stays.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: a client worker after the UI package lands (FEAT.479 builds on it)
Blockers / unverified: none

Slice 1 (2026-12-03, branch feat/bindings-478-s1): the engine. `KeyPresses` (replaces key_combos.gd, deleted) and
`HeldKeys` in src/runtime/hud/ under InputBindings: the user's rule (on press unless a bound combo names the key; a
bound set fires once all keys are up; an unbound set runs each key's own in the order pressed), `press:`, `release:`,
`hold:` in bindings.txt and `#bind`, combos without Shift, one release per press (key up, modifier up, focus loss, a
dialog or text field taking the keyboard, link down), repeats never run. Moved onto it, their own key code deleted:
Space (`hold:Space=#aim flee`), the ghost's return (`release:Alt=#ghost home`: Alt's release, not each Alt+key's, so
Alt+W, W, D still walks the ghost three rooms), the key hints (`hold:Alt=#hints`), the explorer's per-frame Alt read,
the camera's free-pointer Ctrl (`hold:Ctrl=#pointer`), Tab (`global:Tab`, `text:Tab=#complete`), Escape's repeat
(any held key's repeat is swallowed), Ctrl+Shift+Esc (`global:Ctrl+Shift+Escape=#window keys`, a default per the
user's answer, against PLAN 2.4). `#list` and `#cycle` parse and say "not yet". Facts rows input.binding and
input.held; tests key_presses_smoke.gd, test_input_owner.py (ceiling 23: the windows' own Escape and Shift reads,
the overlay editor, the demo gallery), test_default_bindings.py; ADR 0236. Left for slice 2: `#cycle`/`#list`, the
keys window's combo warning; Peeks; the windows' own Escape reads (each window's Escape to `dialog:Escape`).

Slice 2 (2026-12-03, branch feat/bindings-478-s2, the finishing slice): `#cycle NAME` and `#list NAME = a, b, c` in the
bindings owner: `KeyCycles` (src/runtime/hud/key_cycles.gd, on InputBindings.cycles; facts row input.cycle). A tap
toggles the current option and the last other one chosen; with the modifier held each further tap steps (CycleStrip,
HudStyle helpers only, beside the setting: the mode row for mood, cast, alert; the log for the view), the modifier's
release commits, Escape while the strip shows and a cut-off choose nothing. The owners apply the choice through their
own command: ModeBadges `mood`, `alert` and StatsBar `cast` through `#change` (MUME's `change mood X`), Hud `view`
(World, the opened-up log) through `#mode world|log`; Ctrl+T is `#cycle view` (the old `#window transcript` toggle
deleted). Shipped lists view, mood (the user's four), cast, alert; the three modes unbound (PLAN 2.1 names no key).
`#list` typed writes the Core/Character profile, bare lists them. `Peeks` (src/runtime/hud/peeks.gd, facts row
hud.peek): rows {name, show_after, min_show, max_show, spoiled_by_other_key, show, hide}; the key hints its first row
(`keys`, in the group `reveal`), `Alt=#peek reveal` replaces `hold:Alt=#hints` (deleted, with KeyHints' own timer);
AltGr (Ctrl+Alt, the right Alt) shows nothing. The keys window: combos under their own Combos head, which first lists
the keys they turn to on-release; each such key's row says "W now runs on release: W+E uses it"
(InputBindings.on_release_keys()). Tests key_cycles_smoke.gd, peeks_smoke.gd (new), key_hints_smoke.gd through Peeks;
ADR 0238. PLAN 3.3's Ctrl+T held-peek set aside by the user's cycle words. Ratchet unchanged at 23 (no key read
removed here). Left: the windows' own Escape reads (ceiling 23), FEAT.481's Transcript as a third `view` option.
