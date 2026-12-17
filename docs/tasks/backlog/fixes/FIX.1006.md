---
id: "FIX.1006"
kind: "fix"
status: "done"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
landed: "a4e9eec18c4f 2026-12-11"
stage: "shots"
branch: "fix/1006-codex"
stage_note: "landed 2026-12-11; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply"
---

# FIX.1006 — Profile selector: the Role column says only "plays Idwar", repeating the profile's name
## Goal and scope

The user, 2026-12-08 evening, verbatim: "Also ticket, sort of - what is \"Role\" in profile selector. \"plays Idwar\"?"

The offline screen's profile list (src/runtime/hud/offline_screen.gd, COLUMNS and role_of) has a Role column: the MUME
character the profile plays, or the profile's own name when no character is set. A profile named after its character
shows "plays Idwar" beside "Idwar": the column tells nothing.

## Decisions

- **Bug Fixes** chose Character as the column heading. Show the observed race, class and level where available, for example
  “Elf warrior, level 32”. Include the observed character name only where it differs from the profile name. An empty
  observed record gives an empty cell.

## Acceptance

- The Character column shows available observed facts and never repeats the profile's name.
- A profile with no observed character facts has an empty Character cell.

## Handoff / resume

The branch already had the one-name profile migration from ADR 0307. The offline list now labels that name as Name
and puts the stored observations in Character. ProfilesController records account class and level and retains observed
facts when a later status message omits them. Existing records can display partial facts and a different observed name.

The fast `offline_start_smoke.gd` covers the account observation, a later partial observation, matching and differing
names, and an empty Character cell. Godot, the headless smoke and the gate are pending the user's run.

## Closed 2026-12-11

Closed on the user's order of 2026-12-11: a landed commit carries the Fixes: trailer (a4e9eec18c 2026-12-11 Profile list: a Character column with what MUME told of the character,); not re-verified by picture.
