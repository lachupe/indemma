# 0483 — Every key is a rebindable binding; a plain letter acts, Ctrl sets, Alt is the alternative
Status: accepted, revised in part by 0556 and 0598
Date: 2026-12-21 (merge; the decisions date from 2026-09-23 to 2026-12-21)   Decided by: the user
Tags: ui, input, hud, client   Tickets: FEAT.365, FEAT.478, FEAT.619, FEAT.670, FEAT.370, FIX.1113, FIX.1278, FIX.1397, FIX.2081
Replaces: 0117, 0236, 0238, 0430, 0452, and the key rules of 0148, 0164, 0338 and 0359

## Evidence
- 2026-09-23, of the room view, whole map, facing north, see-through walls and projection: "They should not be hotkeys".
- 2026-12-03: "All keys have to be redefinable". "Combo looks for a combination of keys. When all are released and no key is pressed , then collected combo fires."
- 2026-12-19: "Ctrl should set variables and control modes." "Simple letters do some actions". "Alt+letter does some alternative action". "Keep keypad as is".
- 2026-12-21: "actually unbind default keys from slots. Only say that they ARE bindable." "Remove F11 bind, make it MINE only."
- 2026-12-27: "Add back F11 default for bugreport".

## Decision
**When a key runs**
1. (revised by ADR 0598) On press, unless a bound combo names it with exactly its modifiers; then on release, and the combo runs once all its keys are up. A collected set no combo binds runs each key's own binding in the order pressed. A combo is two keys with any modifiers. (from 0236)
2. `press:KEY`, `release:KEY` and `hold:KEY` override this. A key's press side (none, press, hold) is one slot, its release side another. (from 0236)
3. Every press gets exactly one release: its key up, a modifier of its chord up, or cut off (the window loses the keyboard, a dialog or text field takes it, the link drops). A `hold:` command is told the release and whether it was cut off. A cut-off release runs `release:` bindings but never a collected key's deferred one. A repeat never runs. (from 0236)
4. One owner each for when, what and what is held; a key read elsewhere is forbidden. (from 0236)

**Binding**

5. Every key the game reacts to is a binding in the shipped key file and can be rebound, the keys window's own shortcut, the shortcut to Settings, the function keys, the command line shortcuts and the camera gestures included. Reset stays reachable by mouse. (from 0236, 0359)
6. The command line has its own context, so history takes no arrow key from other text fields. Typing stays available: no key that types a character is bound while typing. A drag needs a mouse button. (from 0148, 0359) Developer commands run only with the developer switch on. A later file takes a key and says from whom. (from 0148)
7. The game ships the default keys only: no other layout and no selector. (from 0338)
8. The keys window says on a key's row when a combo turns it to on-release, and lists all such keys at the top of its Combos. (from 0238)

**What the shipped keys mean**

9. (revised by ADR 0556) A plain letter acts, Alt with a letter is its alternative, Ctrl with a letter sets a variable or a mode. (from 0430)
10. A camera, view, display or interface function goes in a menu or another clickable control, never on a letter key or Tab, unless the user names the letter. Named: M (large map) and I (inventory), each also in a menu; V (first person) "for now"; the Ctrl letters of 11. If it is unclear whether a function counts as play, ask the user. (from 0117, 0430)
11. (revised by ADR 0556) T tell, R reply, G group tell, N narrate; the ghost on Alt+W A S D Q E; stat on Alt+P beside P's sheet; Ctrl+T target, Ctrl+D door, Ctrl+W wimpy, Ctrl+M mood, Ctrl+L the Log and the transcript (two modes since ADR 0554). Ctrl+T and Ctrl+D open with the current value to edit. (from 0430)
12. Rows whose modifier picks a verb keep it: the keypad (Ctrl opens, Alt closes, Shift sets `$door` to `$map.door.DIR DIR`, Ctrl+Shift escapes) and Ctrl+F for the followers' orders. The editing keys and the developer and keys-window chords stay. (from 0430; the value of `$door` from 0164)
13. (revised 2026-12-25, FEAT.786, and 2026-12-27, FIX.2081) F1 to F10 and F12 press the action bar slot of the same number. F11 files a bug report as shipped, so slot 11 ships with no key; the flag stays. Alt+1 to Alt+6 are `#quick 1` to `#quick 6`; a button keeps its number while it stands and shows its key. The class starters' F2 to F4 attacks and F1, F5 to F8 stay. (from 0452)

**Lists, peeks and prompts**

14. `#list NAME = a, b, c` gives a list its options; `KEY = #cycle NAME` puts it on a key. A tap toggles the current option and the last other one chosen. Holding the modifier and tapping steps through the list, a strip marking the candidate; letting go commits, and the option left becomes the partner. Escape, or keys cut off, chooses nothing. The setting owns the list and applies a choice by its own command. `cast` and `alert` ship with no key (`cast`: revised by ADR 0556). (from 0238, 0430)
15. What a held key shows is a row of one owner, asked for by `#peek NAME`. Alt is `#peek reveal`; only the left Alt with no Ctrl counts. (from 0238)
16. `#prompt [-value=WORD] [-pick=VAR] LABEL: COMMAND` is the one prompt path. `-value` fills the field as it opens (a variable not set reads empty). `-pick` puts a box first with the variable's comma-separated list, stepped by Up and Down and listed by its button; its word leads `$0`, and Enter with it empty sends nothing. No tell-only commands: `$tell` (the last teller) and `$tellers` (all names, best first) are written by the game and are ordinary variables: `#var` may set them (FIX.2056, 2026-12-27; ADR 0481 point 7 keeps read-only values under `$gmcp.` and `$map.` alone). (from 0430)

## Why
The letters and the keypad are the player's hands on the game. (0117) A special command per use duplicates what a variable and `#prompt` do. (0430)

## Consequences
- A quick number taken over from another button rests one second; one taken over by a button of the same command does not
  (FEAT.370, 2026-12-22). Flee keeps Space, F and keypad 0 and has no number. (0452)
- 0381 (left drag pans) stands beside this record.

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0117 | 10 | Its Tab clause stands in 10. |
| 0164 (the pick keys' value) | 12 | The rest: ADR 0481. |
| 0148 | 6 | "No Camera or Windows command on an F key", "no key a text field keeps", native inputs: 0236 and 0359 make them bindings. The rest: ADR 0481. |
| 0236 | 1 to 5 | Slice notes: built. |
| 0238 | 8, 14, 15 | `view` on Ctrl+T, `mood` with no key: 0430. |
| 0338 | 7 | The rest: ADR 0486, ADR 0480. |
| 0359 | 5, 6 | The rest: ADR 0480. |
| 0430 | 9, 11, 12, 14, 16 | The one-time rewrite of players' files and the freed keys: done. |
| 0452 | 13, Consequences | Nothing. |
