---
id: "FIX.1017"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "30003d975ba5 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1017 — Shipped keys: R replies, F flees; the reply field picks the name with Up and Down
## Goal and scope

The user, 2026-12-09, reviewing the guide slides (relayed by the UX/UI session, verbatim): "ALSO: rebind! r is reply, g is
group tell, f is flee -> tell it to the buildin client session!" and "when you press G you are prompted to quickly type your
text. If you press R you can quickly select name with up/down and type text to reply. Anything may be added as prompting
binding. Setting variables, quickly extending some alias or command before sending it etc."

1. Shipped keys (the system config, after FEAT.575 moves it): `R=#reply`, `F=flee`; `G=#prompt gtell: tell group $0` stays;
   `Alt+R=#reply` goes (one key a command in the shipped file). Keypad 0 and held Space keep fleeing.
2. The reply field (`PromptField.ask_whom`): Up and Down in the name box step through who told you something, newest first;
   today the names are only in a drop-down pressed with the mouse. Tab or typing moves on to the words.
3. `#prompt LABEL: COMMAND $0` already covers "extending an alias or command before sending": no change, a rule test says so.

Fact and owner: the player's bindings (the shipped system file); the reply field, `src/runtime/hud/prompt_field.gd:ask_whom`.

4. The guide follows in the same branch (asked by the UX/UI session, FEAT.585): in data/guide/pages.json, page
   `keys_in_the_world` says F flees; page `prompting_keys` says "R: pick a name with Up and Down, type, Enter replies" in
   place of its Alt+R line. The keys and the guide never disagree.

## Acceptance

- In play R opens the reply field with the last teller, Up and Down change the name, Enter sends; F flees.
- Neither key fires while the command line, the full transcript or a prompt field has the focus.

## Validation

Rule tests on the bindings and on the field with made tellers; quick_gate. The guide's pages `keys_in_the_world` and
`prompting_keys` (branch feat/guide-words, UX/UI) wait for this.

## Decisions and evidence

Design: docs/tasks/client-language/design-1209.md. After FEAT.575 (it moves the shipped bindings file).

## Handoff / resume

Updated: 2026-12-10 CET
Commit: branch fix/keys-reply-1017 (cut from pkg15/client)
Implemented: `R=#reply` and `F=flee` in data/config/system/keys.txt, `Alt+R` gone; PromptField.step_whom() and Up/Down
in both boxes of a tell; the guide's two lines, the player guide's table and the core template's comment follow.
Validation: tests/last_teller_smoke.gd extended (R, Up/Down, F, letters while the field has the focus); not run when
written: the landing package held arch's Godot slots. Lint and JSON checks pass.
Next action: run last_teller_smoke and the gate once the package has landed, then hand over
Blockers / unverified: the test run

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (30003d975b 2026-12-10 FIX.1017: R replies and F flees in the shipped keys; Up and Down pick ); not re-verified by picture.
