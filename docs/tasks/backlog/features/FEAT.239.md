---
id: "FEAT.239"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
closed: "2026-11-29"
---

# FEAT.239 — Button order and danger emphasis in dialog feet
## Goal and scope

Dialog feet disagree: login is left-aligned [Log in][Use the terminal], inn left-aligned [Offer][Rent][Retire] with no primary, log off right-aligned [Rent][Cancel] (`00-before-login.png`, `13-inn.png`, `17-log-off-dialog.png`). One order: foot right-aligned, [Cancel/Close] [secondary] [Primary] with the `focus` brass edge; destructive (Quit, Delete, Reset) apart at the far left in `danger`; Enter = primary, Escape = dismiss.
Files: login_dialog.gd, inn_dialog.gd, loot_dialog.gd, log_off_dialog.gd, shop_window.gd (Sell/Keep), account_screen.gd, profile_screen.gd, keys_dialog.gd.

## Acceptance

- Every foot is right-aligned with dismiss left of the primary.
- Quit, Delete and Reset stand apart at the left in `danger`.

## Validation

A rule test on each dialog's foot order; shots of login, inn, log off.

Source: Fable UI/UX review 2026-11-12, T15. Review: storage-notes/reviews/fable-ui-ux-2026-11-12.md (screenshots: storage-notes/reviews/fable-ui-ux-2026-11-12/).

## Decisions (decided by Fable, 2026-11-12, user asleep)

1. Enter = primary only where the dialog already holds the keyboard (login, account create, profiles, the gag editor's
   fields, start/offline screens; the log-rule editor has no field, so no Enter); in play (log off, inn, loot, shop confirm) the command line keeps Enter and the
   windows take the mouse and Escape. The primary still has the `focus` edge. ui-style.md amended.
2. Destructive means irreversible loss only: Quit… (all its confirm steps), profile Delete (and its "Move it aside"),
   log rule Delete, Reset keys to defaults. Not destructive: Disable default, Drop the link, inn Retire.
3. Log off: [Quit…] … [Cancel][Drop the link][Rent], Rent primary. Inn: [Retire][Offer][Rent], Rent primary; its
   confirmation replaces that foot: [Not now][Rent now] / [Not now][Retire], the confirming button primary. Shop
   confirm: [Keep][Sell], Sell primary.
4. Keys: [Reset keys to defaults] apart at the left in danger, then [Open folder][Import][Export][Reload] as plain
   secondaries with no primary; Close is the head's "×".

## Handoff / resume

Updated: 2026-11-12 (ThinkPad UI-2 worker, branch fix/ui-package-2)
Commit: fix/ui-package-2 (one squashed commit with FEAT.234, FIX.452, FEAT.239)
Implemented: see the commit message and the Decisions above; shots before/after in storage-notes/ui-package-2-2026-11-12/
Validation: tests/window_frame_smoke.gd, tests/hud_targets_smoke.gd, tests/test_hud_window_rules.py; quick_gate + handover_check on arch
Next action: land; morning live check by the user (docs/manual/live-play.md)
Blockers / unverified: no live check (user asleep)
Closed 2026-11-29 on the user's word ("Close the records"). Landed on main by f5d3018d8 and in play since; its named smokes pass on main 751b0fca4 (evidence: storage/ui-close-1129/).
