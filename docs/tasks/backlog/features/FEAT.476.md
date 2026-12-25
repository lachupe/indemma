---
id: "FEAT.476"
kind: "feature"
status: "done"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
---

# FEAT.476 — Character list filters: by side (three sides), by race and by class

## Goal and scope

The user, 2026-12-03, answering Fable's Q5 on the character list's columns (FEAT.475, relayed by the coordinator; exact
words): "Adding filters by side (3 sides), by race and by class would be nice."
The Characters window (AccountScreen, character select; FIX.817's layout from the UI package) gets filters in its head:
side (the three sides), race and class, built from what MUME's account list already gives. "Retired" and its sorting
stay as decided (ADR 0227).

## Acceptance

- Filter chips or menus for side, race and class narrow the list; the count says how many are shown of how many.
- Off by default; the choice is remembered per account.

## Validation

account_select_smoke with a mixed list: each filter and their combination.

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none
Implemented: none
Validation: none
Next action: after feat/ux-package lands (it owns account_screen.gd's layout)
Blockers / unverified: which side a race belongs to: from the game's own data, never a hand list if MUME gives it

## Refresh 2026-12-22

Built, against "Implemented: none": 11bf1e9566 (2026-12-03), and again in the roster of 100 characters, 55f16a97c9 (2026-12-13). Left: the third side (`SIDE_CHIPS` in src/runtime/hud/account_screen.gd has Free Peoples and Dark Side) and the choice kept per account.

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25. Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
