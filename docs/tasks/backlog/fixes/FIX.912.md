---
id: "FIX.912"
kind: "fix"
status: "needs-verification"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "dac59524029e 2026-12-05"
stage: "shots"
prove_by: "key_presses_smoke,test_key_names.py"
branch: "fix/headless-load-hang"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.912 — Shipped bindings refuse a bare Alt on macOS (Godot names it Option): the FEAT.478 peeks and the ghost's way home are lost
## Goal and scope

The shipped default bindings (data/profiles/default/bindings.txt) must parse on every system. On the macOS test app
(GitHub run 47417343720, job "macOS test app", app-arm64.log) Godot warned for each profile load:
`bindings.txt:31: release:Alt is not a key, a mouse button or a click` and `bindings.txt:156: Alt is not a key, ...`:
FEAT.478's peeks (`Alt=#peek reveal`) and the ghost's way home (`release:Alt=#ghost home`) were dropped there.

Cause: InputBindings.parse_chord() read a key's name with OS.find_keycode_from_string(), and Godot names the modifier
keys per platform (core/os/keyboard.cpp: on macOS KEY_ALT is "Option" and KEY_META "Command"; on Windows KEY_META is
"Windows"). A bare `Alt` (no key after it) was looked up as a key name and found nothing on macOS; on Linux it parsed,
so key_presses_smoke never saw it. `Ctrl`/`Shift` alone parse everywhere; a bare `Meta` failed on macOS and Windows.

Owned paths: src/runtime/hud/input_bindings.gd (the one key-name reader and writer), src/runtime/hud/keys_dialog.gd.

Fact and owner: none new (key names are InputBindings' own parsing; no facts.json row decides them).

## Acceptance

- `Alt`, `release:Alt`, `Ctrl`, `Shift`, `Meta` alone parse on every system under the files' names; the system's own
  words (Option, Command, Windows, Super, Control, Cmd) are read as them.
- Every line of every shipped profile file parses with no refusal.
- No code in src/ names or reads a key through OS.get_keycode_string()/find_keycode_from_string() except InputBindings.

## Validation

key_presses_smoke (modifier names, the system's words, every shipped profile file read with no refusal);
tests/test_key_names.py (forbids OS key-name calls outside input_bindings.gd); quick_gate.

## Decisions and evidence

- InputBindings.key_name()/keycode_named()/modifier_word() are the one way: modifiers from a table of the files'
  words, any other key through Godot.
- Log: `gh run download 47417343720 --repo lachupe/indemma -n macos-app-logs` (app-arm64.log).

## Handoff / resume

Updated: 2026-12-04 CET
Commit: fix/headless-load-hang
Implemented: the modifier table, the parser's three modifier readers on it, keys_dialog through InputBindings.
Validation: see the branch's gate
Next action: none (the macOS app job's rerun shows no bindings warning)
Blockers / unverified: the macOS run itself (the coordinator reruns the job)

Note 2026-12-06: the macOS test app and the installed game start with no "is not a key" line on arm64 and x86_64
(run 47669328362; appcheck.sh fails on any such line).
