---
id: "FIX.817"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "Release build"
---

# FIX.817 — Character select: the loading panel covers it (wider, shorter); the window too narrow (last login, retired lost); the character's info to the right, not below
## Goal and scope

The user, 2026-12-03, on a picture of the Characters window with the shader panel open (exact words):
> The window is covered by shader loading status. Shader loading may be wider, take less vertical space.
> The window is also to narrow, dropped important information from the original list - last login, retired or not.
> Info for character appears BELOW, while there is plenty of space to the right

- The loading panel (LoadingPanel, src/runtime/hud/loading_panel.gd; FEAT.220 stood it centred along the bottom):
  wider and lower, so it never covers the Characters window's rows or its Play button (one or two lines tall; the long
  explanation behind Details).
- The Characters window (src/runtime/hud/account_screen.gd, COLUMNS name/level/availability, FEAT.436): wider; the
  list shows again what MUME's own list shows that matters: last login and whether the character is retired (read
  what MUME's account list gives; the entry's fields), as columns.
- The selected character's details stand in a panel to the RIGHT of the list (plenty of room there), not in the line
  below it; Info and Play stay reachable.

Fact and owner: the account list's fields: AccountScreen (it reads MUME's list); LoadingPanel only places itself.

## Acceptance

- With the loading panel showing, no row, the details or Play is covered at 1280x1040 and at the smallest window.
- Last login and retired show for each character in the list.
- The details sit right of the list.

## Validation

The account screen's and loading panel's smokes; an off-screen picture of the character select with the loading panel
showing (1280x1040 like the user's); the user's look online.

## Decisions and evidence

- The user's picture: <storage>/ui-1203/characters-window.png (2026-12-03).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: a client slice when a worker slot is free
Blockers / unverified: none
