---
id: "FEAT.670"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"test": "last_teller_smoke, client_bindings_smoke, key_cycles_smoke and fight_keys_smoke pass on the test machine"}
topic_plan: "self"
fast_check: "last_teller_smoke"
deep_check: "client_bindings_smoke (migration); quick_gate --landing"
implementers: ["14989315-757d-4c8e-b754-f2ecd2226a98"]
landed: "1d0b164e3516 2026-12-19"
user_word: {"quote": "Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.", "day": "2026-12-25", "source": "chat with the verify-overwatch session, 2026-12-25", "recorded_by": "945cc9a8-eb81-5f35-9327-70f9596533ec"}
closed: "2026-12-25"
---

# FEAT.670 — Default keys by modifier (Ctrl sets, letters act, Alt alternates); tells as #prompt with $tell/$tellers
## Goal and scope

Request: the user, 2026-12-19, on the shipped `#bind Alt+T=#tellto`, `#bind R=#reply`, `#bind G=#prompt gtell: tell group $0`:
"Why are this special commands, actually? Should be eithe variables or gmcp state used togethe rwith the normal #prompt. Why use extra commands?"
Then on `#bind Alt+G=#prompt target: #var target=$0`, `#bind Alt+O=#prompt door: #var door=$0`, `#bind Alt+P=#prompt wimpy: wimpy $0`:
"This also do not make much sense as selected letters, do they? We probably should switch keys (watch out, changes in the wizard!) Ctrl should set variables and control modes. Ctrl+L should switch the transcript, log, full transcript. Ctrl+T - set target. Ctrl+D set door. Ctrl+W set wimpy. etc etc. Simple letters do some actions, tell, reply, grouptell etc. Alt+letter does some alternative action"
Outcome: `#tellto` and `#reply` deleted; read-only `$tell` (last teller) and `$tellers` (all, newest first); `#prompt -value=WORD -pick=VAR`; the shipped keys follow the rule; players' files migrated once.
Depends on: none
Constraints: ADR 0148 (every input a binding to a command; built-in commands only where client code is needed), ADR 0236, ADR 0238 (cycles), ADR 0338 (only the shipped keys), ADR 0359. Decision: ADR 0430.

Fact and owner: new `input.prompt` (src/runtime/hud/prompt_field.gd) and `comm.tellers` (src/runtime/app/command_runner.gd).

## Key moves (every shipped binding checked against the rule)

Moved:
- `Alt+T=#tellto` -> `T=#prompt -pick=tellers tell: tell $0` (tell is an action: a plain letter)
- `R=#reply` -> `R=#prompt -pick=tellers -value=$tell tell: tell $0`
- `Alt+N=#prompt narrate: narrate $0` -> `N`
- `Alt+G=#prompt target: ...` -> `Ctrl+T=#prompt -value=$target target: #var target=$0`
- `Alt+O=#prompt door: ...` -> `Ctrl+D=#prompt -value=$door door: #var door=$0`
- `Alt+P=#prompt wimpy: ...` -> `Ctrl+W=#prompt wimpy: wimpy $0` (the command line's own `line:Ctrl+W` word delete stays while typing)
- `global:Ctrl+T=#cycle view` -> `global:Ctrl+L=#cycle view` (world, log, transcript)
- `Ctrl+P=#peek stat` -> `Alt+P=#peek stat` (the alternative of P's sheet; a held peek, not a setter)
Added: `Ctrl+M=#cycle mood` (Ctrl controls modes; `cast` and `alert` still have no key).
Kept, fitting the rule: W A S D Q E walk and Alt+them ghost; F flee; G group tell; Ctrl+Tab next ally (sets $target); V, M, I, P windows (ADR 0117's named letters).
Kept as exceptions (rows whose modifier picks a verb, not letters): the keypad doors (Ctrl opens, Alt closes, Shift sets $door), Ctrl+Shift+keypad escape, Ctrl+F orders, Ctrl+C/V copy and paste, the command line's Ctrl+U/W/H/C/V, Ctrl+Shift+E/B developer, Ctrl+Shift+Escape keys window. The user, 2026-12-19, asked whether the keypad door keys should follow the Ctrl rule: "Keep keypad as is".
Free now: Alt+T, Alt+N, Alt+G, Alt+O, Ctrl+P.

## Acceptance

- `#tellto` and `#reply` are unknown; T and R open the tell field with a pick box of `$tellers`, R holding `$tell`.
- `$tell` / `$tellers` read the tellers, empty before any, refused by `#var`.
- `#prompt -value=` fills the field (an unset variable empty); `-pick=` takes any variable's comma list.
- Ctrl+T, Ctrl+D, Ctrl+W, Ctrl+L, Ctrl+M, N, Alt+P work as listed; no input bound twice.
- A player's `#tellto` / `#reply` lines are rewritten once with a `.bak`; shipped copies untouched.
- Guide, manual, player guide, keys window (reads keys.txt) and the new-character template show the new scheme.

## Validation

Smokes: tests/last_teller_smoke.gd (variables, #prompt -value/-pick, T R G N Ctrl+T/D/W), tests/client_bindings_smoke.gd (migration), tests/key_cycles_smoke.gd (Ctrl+L), tests/fight_keys_smoke.gd (Alt+P), tests/hud_smoke.gd, tests/input_routing_smoke.gd, tests/transcript_mode_smoke.gd, tests/window_front_smoke.gd; tests/test_default_bindings.py; tests/test_fact_owners.py.

## Decisions and evidence

- ADR 0430 (the user's rule and words above). The variable stays `$tell` (already read by players' `te` aliases) rather than a new `$teller`; `$tellers` added beside it.
- Keypad kept as is: the user's answer, 2026-12-19.
- The setup wizard writes `#include core` and a class template only (ADR 0338): the only key text it carries is core.txt's example, now `#bind L=look` (Ctrl+L is taken).

## Handoff / resume

Updated: 2026-12-19
Commit: branch feat/ctrl-keys-prompt-1219
Implemented: see Key moves
Validation: pending
Next action: tests on the test machine, gate, hand-over
Blockers / unverified: none

## Closed by the user, 2026-12-25

> Ok, i verified like 30+ tickets, and almost all of them were well done. We have to move on, so I'd say - i accept all of them, move all tickets open for verification to closed.

Source: chat with the verify-overwatch session, 2026-12-25. Recorded by 945cc9a8-eb81-5f35-9327-70f9596533ec.
