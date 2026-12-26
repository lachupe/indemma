# 0556 — The shipped keys: left is urgent, right is calm, and a key may be bound by its position
Status: accepted, revised in part by 0564
Date: 2026-12-25   Decided by: the user; Shift+F, Shift+X, unbinding Ctrl+T, Ctrl+D and Ctrl+M, the starters' key choice and item 6 are Claude's, told to the user
Tags: ui, input, hud, client   Tickets: FEAT.780

## Evidence
2026-12-25, the user:
- "We need duplicating keys on keypad and without keypad." "The actions above are normal operations everyone needs."
- "where is look? -> L. Open communiation tag -> N. How do you set target?  -> Y and Z  (opens prompt). How do you set a door? -> X (opens prompt)."
- "Ok, narrate may stay, use C for comms." then "C is score. O is then comms."; "exits - should be Z then and Y for target"
- "Right sight of the keyboard should be for the things needed in calm situations. left side for critical."
- "Is it bindable as a button, not as a symbol? because it differs in different layout, so i need to catch the physical button. that one for stat"
- "Kill should be F1 for every setup. For moods make it like that: H and J switch between aggressive and wimpy, and quick and normal. And ctrl+H and ctrl+J switches on the whole list or cycles through the whole list. alertness is used rarely. pick, break door, block - char settings need to add this. and users themself. This are the basic global keys, they work in map map view. When user enters transcript or log and text input, this is where his own aliases rule"

## Decision
**Which key**
1. The left of the keyboard is for what is urgent (walking, flee, escape, F1), the right for calm moments (look, score, stat, exits, prompts, communications, moods).
2. Every setup: L look, C score, O `#comms`, N narrate, Y the target prompt, X the door prompt, Shift+X `#var door=exit`, Z `#peek exits`, the key left of 1 `#peek stat` held, F1 `kill $target`, Shift+F escape.
3. H goes between aggressive and wimpy, J between quick and normal (`#change mood swap`, `#change cast swap`); Ctrl+H and Ctrl+J are `#cycle mood` and `#cycle cast`. Alertness ships with no key.
4. A plain letter acts, and may open a prompt or swap a mode. Alt with a letter is its alternative. Ctrl with a letter takes the fuller form (a whole list) or sets what is set rarely (Ctrl+W wimpy, Ctrl+L the view).
5. Ctrl+T, Ctrl+D and Ctrl+M ship unbound. `hit` has no key. Pick, break door and block are in the class starters only; an existing character file is not changed.

**Binding by position**

6. `Physical NAME` binds the key standing where NAME stands on a US keyboard, whatever the layout prints on it. Where one key answers a binding by position and one by what it types, the higher layer takes it, and within one layer what it types. Such a key with no Ctrl, Alt or Meta waits while a text field has the keyboard.

## Why
The keys a player needs all the time are on the keyboard itself, not only on the keypad or behind a modifier. A layout changes what the key left of 1 types, not where it is.

## Consequences
- Revises ADR 0483 items 9, 11 and 14 (`cast` now ships on a key). The rest of 0483 stands, the player's own files winning over shipped keys included.
- The plain letters act where the map has the keyboard; a text field takes them as text and the player's aliases rule there.

## Sources
FEAT.780; data/config/system/keys.txt.
