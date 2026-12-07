---
id: "FEAT.510"
kind: "feature"
status: "needs-verification"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
landed: "1e3efec05ebc 2026-12-05"
stage: "shots"
branch: "feat/launcher-wipe"
stage_note: "landed 2026-12-05; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FEAT.510 — Launcher: wipe local settings for a fresh start
## Goal and scope

The user, 2026-12-05 (verbatim): "Add an option to the launcher to completely wipe local settings. For me for testing,
when i will relaunch new versions, to be able to fully re-live the fresh startup."

The launcher gets "Reset to a fresh start…" (a button beside the title, shown when it is idle) and the flags
`--wipe-settings` / `--wipe-game`. A confirmation lists every path deleted and what stays; a second box "Also delete the
downloaded game (re-download everything)" adds the game. Owned paths: src/runtime/launcher/launcher_wipe.gd (new),
launcher_window.gd, export_presets.cfg (Launcher preset files), tests/launcher_wipe_smoke.gd,
tests/test_launcher_export.py, docs/manual/releasing.md ("Re-living a fresh start").

Fact and owner: new: launcher.fresh_start, owner src/runtime/launcher/launcher_wipe.gd:targets

## Acceptance

- After the reset, the next game start is a first install's: the user folder (OS.get_user_data_dir(), `indemma`,
  shared by the launcher and the release's game: override.cfg and project.godot's .launcher override) is emptied,
  the pre-rename folder (UserDataMigration.old_folder, `mume3d`) removed, the launcher's launcher-settings.cfg removed.
- The downloaded game stays by default (install packs, installed manifest, .previous/, .update/, the user folder's
  packs/); with the second box they go too, the launcher's own program files and lock stay, and the next check
  downloads the release again.
- Only paths under the install root and those folders are removed; links are removed, never followed; a running game
  refuses the wipe.

## Validation

tests/launcher_wipe_smoke.gd (fast), tests/test_launcher_export.py (launcher export lists the new scripts; launcher and
game share one user folder), tools/quick_gate.sh. Unverified: a real exported launcher clicked through (needs a release
build), Windows (a file held open, such as the running launcher's log, is reported as not deleted).

## Decisions and evidence

- The game's state is everything in user:// (renderer.cfg, inventory_ui.cfg, profiles/, themes/, overlays/, sync/,
  play/, cache/, shader_cache/, vulkan/, logs/, command history, warm-up stamps, ...): the wipe empties the folder
  rather than listing files, so a new setting is covered without a change here.
- .previous/ (Go back point) counts as downloaded game: kept by default.

## Handoff / resume

Updated: 2026-12-05
Commit: branch feat/launcher-wipe
Implemented: LauncherWipe, the window's button, confirmation and flags, the smoke, the export test, the manual.
Validation: launcher_wipe_smoke passed (53 checks); quick_gate below.
Next action: land.
Blockers / unverified: no exported-launcher click-through; Windows untested.

## Retake 2026-12-07

The verifier could not answer from the pictures (tools/verify_tickets.py apply): no picture at all: the launcher's 'Reset to a fresh start' button and its confirmation are not shown
Missing view: not a room picture: the launcher window idle with 'Reset to a fresh start...' beside the title, and the confirmation listing the deleted paths with the 'Also delete the downloaded game' box
