---
id: "FEAT.458"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "release-build"
---

# FEAT.458 — Logo and icon: the game's mark for the window, launcher, start screen and desktop entry
## Goal and scope

The user, 2026-12-02 ("Colours, fonts, logo? Startup screen?", then on filing: "Do and queue them"): a logo and icon for Indemma.

One mark for Indemma: the window and taskbar icon (Linux .png, Windows .ico in the export), the launcher, the start
(logo) screen of ADR 0209, the boot splash (tools/make_boot_splash.py draws text today) and a desktop entry. One source
file (SVG) and one tool that writes every size; no hand copies.

Fact and owner: new rows in docs/contracts/facts.json by the building branch.

## Acceptance

- Every place shows the same mark, made from one source by one tool.
- The Windows build carries the .ico; Linux the desktop entry and icon sizes.

## Validation

Off-screen pictures of each place it shows; quick_gate. The user looks before it lands as a first visible change.

## Decisions and evidence

- Queued on the Release build session's client/UI track (the user, 2026-12-02: "you keep working on Release topics,
  client stuff and UI").
- Related: ADR 0192 (the name Indemma), ADR 0209 (the logo screen), FEAT.441 (places that still say mume3d), FEAT.238
  (DejaVu Sans Mono shipped).

## Handoff / resume

Updated: 2026-12-02 CET
Commit: none
Implemented: nothing yet
Validation: none
Next action: three or four drafts of the mark for the user to choose from (a picture batch, skill indemma-picture-batches), then the tool
Blockers / unverified: none
