---
id: "FIX.1012"
kind: "fix"
status: "done"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "daf96326e3e9 2026-12-10"
stage: "shots"
stage_note: "landed 2026-12-10; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1012 — A profile has one name, the MUME character's: no Role column, no separate Character field
## Goal and scope

The start list showed a Role column reading "plays Idwar" beside the profile Idwar, and the profile form asked for a name and, separately, the MUME character. A profile now has one name, the character's name in MUME (ADR 0307). Paths: `src/runtime/profile/profile_store.gd`, `src/runtime/hud/offline_screen.gd`, `src/runtime/hud/profile_screen.gd` and the readers of the old field.

Fact and owner: none (a profile's fields are owned by `ProfileStore`; no registry row decides them)

## Acceptance

- The start list has the columns Character and Discovery, no Role.
- The profile form has one name field; editing a profile leaves the name fixed.
- A profile saved with a `character` reads back with that as its name and without the field.
- A second profile with a taken name is refused.

## Validation

`tests/profiles_smoke.gd`, `tests/offline_start_smoke.gd`, `tests/account_screen_smoke.gd`, `tests/avatar_profiles_smoke.gd`; quick gate.

## Decisions and evidence

The user, 2026-12-09: "We should probably simplify this. There is one name - mume name." ADR 0307.

## Handoff / resume

Updated: 2026-12-09
Commit: branch fix/start-screens
Implemented: `character` removed from the profile; `ProfileStore.one_name` folds an old profile on read; Role column and Character field deleted.
Validation: the named tests and the quick gate on the branch
Next action: none
Blockers / unverified: no picture taken yet

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (daf96326e3 2026-12-09 Start screens: one profile name, details on top, guide dots that work); not re-verified by picture.
