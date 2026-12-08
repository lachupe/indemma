---
id: "FIX.1006"
kind: "fix"
status: "open"
priority: "P3"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.1006 — Profile selector: the Role column says only "plays Idwar", repeating the profile's name
## Goal and scope

The user, 2026-12-08 evening, verbatim: "Also ticket, sort of - what is \"Role\" in profile selector. \"plays Idwar\"?"

The offline screen's profile list (src/runtime/hud/offline_screen.gd, COLUMNS and role_of) has a Role column: the MUME
character the profile plays, or the profile's own name when no character is set. A profile named after its character
shows "plays Idwar" beside "Idwar": the column tells nothing.

Decide with the user what the column should show (race, class and level from the profile's observed record, or the
character only where it differs from the profile name, or no column), then change it.

## Acceptance

- The profile list shows no column that only repeats the profile's name.
