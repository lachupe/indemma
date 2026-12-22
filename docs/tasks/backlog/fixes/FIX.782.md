---
id: "FIX.782"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "0e49b9910 2026-12-01"
closed: "2026-12-12"
---

# FIX.782 — Launcher install safety: a running game, the lock, power loss, needless rewrites, journal holes (review 2026-12-01 F3-F5, F9, F13)
## Goal and scope

From the Fable launcher review of 2026-12-01 (main d7d62d8a6), findings file ~/mume/storage/launcher-review-1201/findings.md (F-numbers there; each was
checked against the code by the reviewer, F1, F2 and F6 also by the Release build session).

- F3 (MEDIUM-HIGH): the switch runs under a running game (Linux renames succeed; Godot reads packs by path with the
  offsets of the start: broken resources or a crash). Fix: PackLoader writes its pid to <root>/.update/game; switch and
  Go back are refused while it lives ("close the game to install the update"), the staged files kept.
- F4 (MEDIUM): the lock: a pid left by a closed window blocks updates while any process has that pid; two launchers
  started together both pass. Fix: accept a holder only when it is a launcher; unlock on the window's close; read the
  lock back after writing.
- F5 (MEDIUM): nothing is fsynced: after a power cut a right-sized zero-filled pack counts as installed. Fix: record the
  last switch's files; the next start hashes them once.
- F9 (LOW): every start rewrites the journal and the manifest even with nothing to do.
- F13 (LOW): journal holes: a journal without a manifest writes {}; a move whose staged file is gone is skipped;
  clear_previous() before the journal write; journal paths not through safe_path.

## Acceptance

- A running game is never switched under; the player is told to close it.
- A stale lock does not block; two launchers at once do not both install.
- A pack damaged by a power cut after a switch is found and fetched again at the next start.
- An up-to-date start writes nothing.
- The four F13 holes closed.

## Validation

tests/launcher_install_smoke.gd, tests/launcher_run_smoke.gd: a planted game pid, a stale lock of another process,
two installers at once, a zero-filled pack after a switch, an up-to-date start writing no file. Quick gate.

## Decisions and evidence

F3 rests on Godot's FileAccessPack behaviour from the 4.x sources, unchecked on 4.7.2; check it first (a small
off-screen trial: a pack replaced under a running Godot).

## Handoff / resume

Updated: 2026-12-01 21:15 CET
Commit: branch fix/launcher-mediums (stacked on fix/launcher-hardening, FIX.781)
Implemented: F3 (.game-running mark from PackLoader; switch and Go back refused while that process lives under that name), F4 (a lock counts only while a launcher holds it, process_named; two launchers settle on the last writer after two frames), F5 off Windows (sync before the manifest), F9 (an up-to-date start writes nothing), F13 (a journal without a release or with a path out of the root is dropped; a move with neither file undoes the switch; clear_previous after the journal is written)
Validation: launcher_install_smoke 143 checks, launcher_run_smoke 59, launcher_http_smoke 27, all passed; quick gate in the hand-over
Next action: none (F5 on Windows done on fix/launcher-leftovers: .update/unproven.json hashed at the next start)
Blockers / unverified: F3's engine behaviour (Godot reading a pack replaced under it) still unchecked on 4.7.2; the mark protects either way. The window does not unlock on close: the name check makes a stale lock harmless.

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Launcher: with the game running, Update and Go back say "close the game to install the update" and wait.
- Launcher: a start when nothing changed writes nothing (starts at once).
- Launcher: two launchers opened at once do not lock each other out.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed 0e49b99108 and 6e83d66f07; status needs-verification.
