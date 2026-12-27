---
id: "FEAT.802"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "Small fixes"
verification: {"scenario": "wizard completes MUME create flow with output/input fallback and refreshes list"}
worker_size: "medium"
topic_plan: "self"
fast_check: "account_screen_smoke"
deep_check: "rented.sh gate"
review: {"reviewer": "indemma-reviewer-medium (2dd007e7-6a2c-4dea-b3f4-b9fc69ac8fc3)", "model": "inherit", "day": "2026-12-27", "sha": "c3c7d57f742e", "verdict": "land", "check": ["char_create_wizard_smoke", "account_screen_smoke", "account_profiles_smoke", "profiles_smoke"], "source": "storage/small-fixes-1225/review-802-final.md (identical tree to 3b3efa7e78; commit-message-only Duplicate-touched trailer added)", "topic": {}, "recorded_by": "unregistered"}
implementers: ["Small fixes"]
stage: "handed-over"
branch: "feat/802-char-create-wizard-1226@c3c7d57f742e"
worktree: "mume3d-char-create-802"
stage_note: "Gated (landing), final review LAND, handover_check OK, user visual look approved"
assignment: {"session": "Small fixes", "name": "Small fixes", "machine": "archalpha", "worktree": "mume3d-char-create-802", "branch": "feat/802-char-create-wizard-1226@c3c7d57f742e", "started": "2026-12-27T00:18:11Z"}
---

# FEAT.802 — MUME character-creation wizard driven by interactive create dialog
## Goal and scope

Request: the user, 2026-12-26 (chat, with full powwow character-creation transcript):
> "And there is your log of char creation dialog.
> If we do the wizard, i think this needs to be secured with the text input and mume output subwindow. Consider it at least"

Outcome: Build an interactive MUME character-creation wizard driven by MUME's live `create` dialog (reference log saved in `indemma-knowledge/studies/char-creation-2026-12-26/README.md` and `mume-create-dialog.txt`), backed by an embedded MUME output and text input subwindow so unexpected prompts, taken-name retries, stat edits, and errors can always be read and answered safely.
Depends on: `FIX.1952` (so characters created with MUME's accented name suggestions parse in `AccountLines`).
Constraints:
- Current `AccountScreen.create_character()` (`src/runtime/hud/account_screen.gd:991-998`) prompts for a name first and sends legacy `create <name>` instead of bare `create` (MUME 2026 `create` takes no argument and asks for the name at the end).
- `AccountScreen` also does not re-send `list` when returning to `Account>` after creation (`ask_list()` skips when `list_sent` is true or `chars` is non-empty).
- Include the text input and MUME output subwindow inside/beside the wizard (per the user's requirement) so no prompt can trap the player.

Fact and owner: `AccountScreen` character creation (`src/runtime/hud/account_screen.gd`).

## Acceptance

- Pressing `Create character…` sends bare `create` (no legacy name argument) and drives or displays MUME's 12-step creation sequence (allegiance, race, subrace + confirm, hometown, sex, alignment, archetype + trait, stats review/edit, physique roll, text encoding, name with accented suggestions + taken-name error, final confirmation).
- The wizard keeps a live MUME output and text input subwindow reachable throughout creation as a fallback for any prompt, error, or stat edit.
- After creation returns to `Account>`, `AccountScreen` refreshes `list` so the newly created character (level `00`, logon `new`, area `nowhere`) appears automatically.

## Validation

- Fast check: `account_screen_smoke` (extended with bare `create`, interactive fallback subwindow, and post-creation `list` refresh).
- Deep check: `rented.sh gate`.

## Decisions and evidence

- Sanitized MUME IX 2026 creation transcript and step summary: `indemma-knowledge/studies/char-creation-2026-12-26/README.md` and `mume-create-dialog.txt`.
- Existing `AccountScreen` defect notes: `src/runtime/hud/account_screen.gd:991-998` sends `create <name>` and never re-requests `list` after creation finishes.

## Handoff / resume

Updated: 2026-12-26 CET
Commit: not started
Implemented: ticket filed and transcript archived in `indemma-knowledge`
Validation: pending
Next action: design and implement the bare-`create` wizard with embedded MUME output/input subwindow and post-creation `list` refresh
Blockers / unverified: none

## Note 2026-12-26

For the character-creation wizard (session Small fixes, Antigravity), from the user, 2026-12-26: live log of what follows creation, a new level 1 dwarf's first login and the whole tutorial; the user: 'Some lines might be important'. On arch: ~/mume/keep/mume-logs/tutorial-2026-12-26/ (README.md, tutorial-readable.txt, tutorial-full.log with GMCP; login lines removed). Key lines: 'Press enter to skip the introduction'; 'Type look to see where you are'; 'Type open exit ...'; 'Type say yes ...'; 'Type pray to skip the tutorial and enter the Halls of Mandos'; in Mandos 'look sign', then 'pray TOWN' picks the starting town. The user also reported that the room name did not arrive on entering the Halls of Mandos. No creation dialog in it.

## Independent review 2026-12-26 · 3b3efa7e7859 · indemma-reviewer-medium (2dd007e7-6a2c-4dea-b3f4-b9fc69ac8fc3)

- reviewer: indemma-reviewer-medium (2dd007e7-6a2c-4dea-b3f4-b9fc69ac8fc3)
- model: inherit
- day: 2026-12-26
- sha: 3b3efa7e7859
- verdict: land
- check: char_create_wizard_smoke, account_screen_smoke, account_profiles_smoke, profiles_smoke
- source: storage/small-fixes-1225/review-802-final.md
- recorded_by: unregistered

## Independent review 2026-12-27 · c3c7d57f742e · indemma-reviewer-medium (2dd007e7-6a2c-4dea-b3f4-b9fc69ac8fc3)

- reviewer: indemma-reviewer-medium (2dd007e7-6a2c-4dea-b3f4-b9fc69ac8fc3)
- model: inherit
- day: 2026-12-27
- sha: c3c7d57f742e
- verdict: land
- check: char_create_wizard_smoke, account_screen_smoke, account_profiles_smoke, profiles_smoke
- source: storage/small-fixes-1225/review-802-final.md (identical tree to 3b3efa7e78; commit-message-only Duplicate-touched trailer added)
- recorded_by: unregistered
