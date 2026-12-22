---
id: "FIX.781"
kind: "fix"
status: "done"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "5de338f27 2026-12-01"
closed: "2026-12-12"
---

# FIX.781 — Launcher: no older signed release, a half-done switch is undone, Windows file names (review 2026-12-01 F1, F2, F14)
## Goal and scope

The user, 2026-12-01 20:50: "Fix launcher right now" (relayed by the Coordinator). From the Fable launcher review of 2026-12-01 (main d7d62d8a6), findings file ~/mume/storage/launcher-review-1201/findings.md (F-numbers there; each was
checked against the code by the reviewer, F1, F2 and F6 also by the Release build session).

- F1 (HIGH): an older signed release, an older delta of the same base, or the base alone while a newer delta is
  installed (the delta host answering 404) was installed again: nothing ordered releases. Now every published manifest
  carries a signed `serial` and `kind`; the installed manifest keeps `newest`; a lower serial is not installed.
- F2 (HIGH): a switch that stopped half way (a file held by the game or a virus scan) left a mixed install with
  neither Offline start nor Go back. Now the done steps are undone and the journal deleted.
- F14 (LOW): the path check missed Windows case folding, trailing dots and spaces, and the launcher's own files.

Owned: src/runtime/launcher/launcher_plan.gd, launcher_installer.gd, src/runtime/core/release_manifest.gd,
tools/release/packer.py, merge.py, ADR 0207.

## Acceptance

- A release (base or delta) whose signed serial is below the installed `newest` is not installed; the launcher
  stays on the installed release and says so; Go back keeps `newest`.
- A base manifest of kind delta is refused; a delta of kind base ignored.
- packer.py writes `kind: base` and a serial (build time in seconds or --serial); merge.py the highest input's.
- A switch step that fails leaves the install whole on the release it was, the journal gone, the staged files kept.
- safe_path refuses `.Update/x`, `.previous./x`, a piece ending in a dot or space, an empty piece, and
  launcher.cfg, launcher-settings.cfg, packs/manifest.json in any case.

## Validation

tests/launcher_install_smoke.gd (plan rules: serials, kinds, the new unsafe paths; end to end: base then delta,
the delta 404, an older signed delta, Go back keeping newest; a two-move switch undone); tests/test_release_merge.py
(serial, missing serial). Quick gate.

## Decisions and evidence

- The serial is the build time in UTC seconds by default: no state to keep, and it only grows. A delta (delta.py,
  plan-updates-service.md step 3, not built) must write kind delta and a serial above its base's.
- Manifests made before this count as serial 0: an install that has taken a serial never goes back to one.
- Not done here (FIX.782-784): a running game during a switch, the lock, fsync, Go back timing, the toggle mid-run.

## Handoff / resume

Updated: 2026-12-01 21:30 CET
Commit: branch fix/launcher-hardening (this commit)
Implemented: F1, F2, F14 as above
Validation: launcher_install_smoke 125 checks passed; test_release_merge passed; quick gate below in the hand-over
Next action: land; then FIX.782
Blockers / unverified: Windows renames (F2's real cause) are untested on Windows (ADR 0207's own ticket)

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Launcher: an update older than what is installed is not installed; the launcher stays on your release and says so.
- Launcher: an update that stops half way (a file held open) is undone; the game starts on the release you had.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (obsolete): the fix is on main. Evidence: landed 5de338f27d (launcher refuses older signed releases); status needs-verification.
