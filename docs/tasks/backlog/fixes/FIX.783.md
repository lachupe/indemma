---
id: "FIX.783"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.783 — Launcher Go back timing and the automatic-update toggle mid-run (review 2026-12-01 F6-F8)
## Goal and scope

From the Fable launcher review of 2026-12-01 (main d7d62d8a6), findings file ~/mume/storage/launcher-review-1201/findings.md (F-numbers there; each was
checked against the code by the reviewer, F1, F2 and F6 also by the Release build session).

- F6 (MEDIUM): Go back ends when the game loads its packs (PackLoader writes .previous/started at once), before the
  player has seen the new release; a release that crashes at login or draws a broken world cannot be gone back from.
  Fix: write the mark when the game reached the world once, or on a clean quit (narrows "started" in ADR 0207).
- F7 (MEDIUM): unticking "Update automatically" during a check or download does not stop it (the user: "Automatic
  updating should be togglable. right away on start"). Fix: the installer reads the setting before each fetch and
  before the switch; off: stop with pending, the staged files kept for the Update click.
- F8 (LOW): with automatic off, an update with nothing to download (a pack dropped, files adopted) is still switched.

## Acceptance

- Go back is offered until the game has reached the world on the new release.
- Unticking the box mid-download stops before the next file and before the switch.
- With automatic off nothing is switched without a click.

## Validation

tests/launcher_run_smoke.gd and launcher_install_smoke.gd: the toggle off mid-fetch, a removal-only update with
automatic off, the started mark's moment. Quick gate.

## Decisions and evidence

F6 changes what "started" means (ADR 0207): the moment proposed is the first reach of the world.

## Handoff / resume

Updated: 2026-12-01 21:30 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: F7 (the user's own words)
Blockers / unverified: none
