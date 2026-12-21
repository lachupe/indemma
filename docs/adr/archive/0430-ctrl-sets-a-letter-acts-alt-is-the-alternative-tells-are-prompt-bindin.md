# 0430 — Ctrl sets, a letter acts, Alt is the alternative; tells are #prompt bindings over read-only $tell and $tellers
Status: superseded by 0483
Date: 2026-12-19   Decided by: the user (the key rule and the prompt); the keypad kept as is by the user, 2026-12-19 ("Keep keypad as is")
Tags: ui, input, client   Tickets: FEAT.670   Refines: ADR 0148, ADR 0238

## Evidence
The user, 2026-12-19, on the shipped `#bind Alt+T=#tellto`, `#bind R=#reply`, `#bind G=#prompt gtell: tell group $0`:

> Why are this special commands, actually? Should be eithe variables or gmcp state used togethe rwith the normal
> #prompt. Why use extra commands?

and on `Alt+G` (target), `Alt+O` (door), `Alt+P` (wimpy):

> Ctrl should set variables and control modes. Ctrl+L should switch the transcript, log, full transcript. Ctrl+T -
> set target. Ctrl+D set door. Ctrl+W set wimpy. etc etc. Simple letters do some actions, tell, reply, grouptell etc.
> Alt+letter does some alternative action

## Context
`#tellto` and `#reply` were tell-only client commands over `PromptField.ask_whom()`, a second prompt path beside
`#prompt`; `$tell` was a player variable the game wrote. The prompt keys sat on Alt letters, the view cycle on Ctrl+T.

## Decision
- No tell-only commands. The game exposes who told the player something as read-only variables: `$tell` (the last,
  empty before any) and `$tellers` (all of them, newest first, comma separated). `#var` cannot set them.
- `#prompt [-value=WORD] [-pick=VAR] LABEL: COMMAND` is the one prompt path. `-value` fills the field as it opens
  (its variables filled then; one not set reads empty). `-pick` puts a box first whose options are the variable's
  comma-separated list, stepped by Up and Down and listed by its button; its word leads `$0`, and Enter with it empty
  sends nothing. The shipped tell keys: `T=#prompt -pick=tellers tell: tell $0` and
  `R=#prompt -pick=tellers -value=$tell tell: tell $0`.
- The shipped letters follow one rule: a plain letter acts (walk, flee, tell T, reply R, group tell G, narrate N),
  Alt with a letter is its alternative (the ghost on Alt+W A S D Q E, stat on Alt+P beside P's sheet), Ctrl with a
  letter sets a variable or a mode (Ctrl+T target, Ctrl+D door, Ctrl+W wimpy, Ctrl+M mood, Ctrl+L the view: world,
  log, transcript). Ctrl+T and Ctrl+D open with the current `$target` and `$door` to edit.
- Kept as they are: the keypad, a direction pad whose modifiers pick the verb (Ctrl opens, Alt closes, Shift sets
  `$door`, Ctrl+Shift escapes); the function-key row (Ctrl+F orders the followers); the editing keys (Ctrl+C, Ctrl+V,
  the command line's Ctrl+U/W/H) and the developer and keys-window chords. The user's rule names letters; these are
  rows whose modifier picks a verb, and the door keys are taught in the guide. The user, asked whether the keypad should follow the Ctrl rule: "Keep keypad as is" (2026-12-19).
- Players' files are rewritten once (`RulesMigration`, mark `rules-migrated-feat670`, a `.bak` kept): `#tellto [NAME]`
  becomes `#prompt -pick=tellers [-value=NAME] tell: tell $0`, `#reply` the reply prompt. Their own key choices stay.

## Why
The user's: a special command per use duplicates what a variable and the normal `#prompt` already do (ADR 0148:
built-in commands only where client code is needed), and the modifiers should mean one thing each.

## Consequences
- `#tellto`, `#reply` and `PromptField.ask_whom()` are deleted; facts rows `input.prompt` and `comm.tellers` forbid
  them coming back.
- ADR 0238's `view` cycle moves from Ctrl+T to Ctrl+L; `mood` gets Ctrl+M; `cast` and `alert` still ship with no key.
- Alt+T, Alt+N, Alt+G and Alt+O are free; Ctrl+P (stat) moved to Alt+P.

## Sources
FEAT.670; `data/config/system/keys.txt`; `src/runtime/hud/prompt_field.gd`; `src/runtime/app/command_runner.gd`;
`src/runtime/hud/rules_migration.gd`; `tests/last_teller_smoke.gd`.
