---
id: "FEAT.467"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Release build"
---

# FEAT.467 — News and board reader
## Goal and scope

The user, 2026-12-03 (exact words):
> Another feature request - news, board reader

A reader for MUME's news and its boards inside the client: a window that lists posts (MUME's news, the boards in reach:
the board commands' lists), opens one, and keeps what was read. To design: what MUME exposes (news command, board
`read`/`list`, any GMCP for them), how the client fetches without spamming (once on login, on request), and where the
window lives (Game menu or the top bar). Study first (indemma-research), then the user picks the shape.

Fact and owner: new.

## Acceptance

- The player can read MUME's news and a board's posts in a window, without typing the commands.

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
Next action: a short study of what MUME offers (help pages in keep/mume-help, GMCP), then a proposal to the user
Blockers / unverified: none
