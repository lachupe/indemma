---
id: "FIX.2353"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "UX & UI track"
verification: {"live": "News -> Viewed & Maps shows Warlords and Explorers buttons that open each honour roll"}
topic_plan: "self"
fast_check: "wave4_dialogs_smoke.gd checks Warlords and Explorers quick buttons"
deep_check: "none: two constant entries in VIEWED_QUICK_ACTIONS; live MUME click confirms both honour rolls render"
implementers: ["92f36bc5-a2f5-4678-a4f7-544817fe9a28", "UX & UI track"]
stage: "handed-over"
branch: "fix/viewed-warlords-explorers-1229"
worktree: "mume3d"
stage_note: "Ready to land @ bf2568aaf07f60888f412ec7f9509194d98fbf67 (no-bake)."
assignment: {"session": "92f36bc5-a2f5-4678-a4f7-544817fe9a28", "name": "UX & UI track", "machine": "archalpha", "worktree": "mume3d", "branch": "fix/viewed-warlords-explorers-1229", "started": "2026-12-29T19:38:55Z"}
---

# FIX.2353 — News/Viewed quick actions: add Warlords (view warlords) and Explorers (view explorers)
## Goal and scope

Request: "Warlords list is missing" / "and travellers or something." (the user, 2026-12-29)
Outcome: Add `Warlords` (`view warlords`) and `Explorers` (`view explorers`) quick buttons beside `War` and `Conquerors` in `GlobalReaderWindow.VIEWED_QUICK_ACTIONS`.
Depends on: none
Constraints: `TextReaderState.note_command` already routes `view warlords` and `view explorers` to `SCOPE_GLOBAL` / `"viewed"` with monospace forced.

## Acceptance

- News -> Viewed & Maps shows a `Warlords` button that sends `view warlords`.
- News -> Viewed & Maps shows an `Explorers` button that sends `view explorers`.

## Validation

- `tests/wave4_dialogs_smoke.gd` checks that `Warlords` and `Explorers` buttons appear in `global_reader.viewed_row` and emit `view warlords` / `view explorers`.
- `rented.sh gate fix/viewed-warlords-explorers-1229 --landing --add-test=wave4_dialogs_smoke.gd` PASSED (4/4 Godot smokes, 11/11 Python, gdlint 0, gate record on arch).

## Decisions and evidence

- MUME's three honour-roll `view` commands are `view conquerors`, `view warlords`, and `view explorers` (per `mume.org/help` `CONQUERORS`).

## Handoff / resume

Updated: 2026-12-29 +01:00
Commit: `fix/viewed-warlords-explorers-1229` @ `bf2568aaf07f60888f412ec7f9509194d98fbf67`
Implemented: Added `Warlords` (`view warlords`) and `Explorers` (`view explorers`) to `GlobalReaderWindow.VIEWED_QUICK_ACTIONS` + smoke assertions in `tests/wave4_dialogs_smoke.gd`.
Validation: `indemma-reviewer` `f4ff6a37` LAND; landing gate PASSED on `vast-9950x`.
Next action: Coordinator lands `fix/viewed-warlords-explorers-1229` @ `bf2568aaf07f60888f412ec7f9509194d98fbf67`.
Blockers / unverified: none

## Review

indemma-reviewer f4ff6a37 LAND at bf2568aaf07f60888f412ec7f9509194d98fbf67; gate PASSED (4/4 Godot smokes incl. wave4_dialogs_smoke, 11/11 Python, gdlint 0, gate record on arch).
