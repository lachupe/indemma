---
id: "FEAT.450"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-12-09"
---

# FEAT.450 — The launcher as one archive per platform, with its default sources compiled into launcher.pck
## Goal and scope

A player downloads only the launcher (FEAT.424; the user, 2026-11-30), but today the launcher is three or four loose
files: the executable (`launcher.x86_64` / `launcher.exe`), `launcher.pck`, `launcher.cfg` and on Linux
`launcher.sh`; without `launcher.cfg` it fails with "no launcher.cfg beside the program" (review
`storage/reviews/2026-12-01/launcher.md`, finding 14). Make the launcher one download per platform:

- One archive per platform (zip for Windows, tar.gz for Linux) built by `tools/release/build.sh` (or a step after it)
  and published on the game repository's GitHub Releases beside the base release (FEAT.425).
- The default sources (the base on GitHub Releases, the delta on R2) compiled into launcher.pck, so that
  `launcher.cfg` is an override only; a launcher update can then move its sources.
- Revisit then the install root (ADR 0207 keeps the folder of the executable, no subfolder).

## Acceptance

- Unpacking the one archive and starting the launcher installs the release with no other file.
- A launcher update that names new sources is followed by the next start.

## Validation

`tests/launcher_run_smoke.gd` (a launcher without launcher.cfg uses the compiled sources); a real build into scratch.

## Decisions and evidence

- 2026-12-01: filed from FEAT.424 slice 3; related to FEAT.425 (the release repository and R2) and FEAT.441 (names).

## Handoff / resume

Updated: 2026-12-01 CET
Commit: none
Implemented: nothing
Validation: none
Next action: decide the archive's layout with FEAT.425
Blockers / unverified: the repository and R2 names (FEAT.441, FEAT.425)

## Closed 2026-12-09

The user, 2026-12-09, looking at the release track on the status page: "It seems lots of release tickets are actually
done. Launcher, releases on windows, linux and mac etc. Clean up". v0.1.0 ships one launcher archive per platform: indemma-launcher-linux.tar.gz, indemma-launcher-windows.zip, indemma-launcher-macos.zip. This record's own hand-off was never updated; the work was done under FEAT.424 and FEAT.425.
