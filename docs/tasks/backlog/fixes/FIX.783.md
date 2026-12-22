---
id: "FIX.783"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "6e83d66f0 2026-12-01"
closed: "2026-12-12"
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

Updated: 2026-12-01 21:15 CET
Commit: branch fix/launcher-mediums (stacked on fix/launcher-hardening, FIX.781)
Implemented: F6 (the started mark after 180 s of play, PackLoader.STARTED_AFTER_S), F7 (LauncherRun.set_automatic(false) during an automatic run sets installer.hold_back: no further fetch, no switch, AVAILABLE), F8 (automatic off: any change is offered, a removal alone included)
Validation: launcher_install_smoke 143 checks, launcher_run_smoke 59, launcher_http_smoke 27, all passed; quick gate in the hand-over
Next action: none: land, then a look from the user at the toggle
Blockers / unverified: F6 by time, not by 'reached the world' (the game has no such signal yet); recorded in ADR 0207

## Try this (the user)

Landed (see `landed:`); recorded 2026-12-02 by the Release build session from the branches on main.

- Launcher: turning automatic updates off during a download holds it: nothing is installed until you press Update.
- Launcher: with automatic updates off, every change is offered (a removal too), never installed by itself.
- Launcher: Go back is offered once a new release has run 3 minutes.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11 (bulk close of the maybe-covered bugs: later work probably fixed it); not re-verified by picture. Triage evidence: landed 6e83d66f0 2026-12-01; only needs-verification left
