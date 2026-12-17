---
id: "FEAT.580"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.580 — Scripting: GDScript from the player's own folder, run by a command
## Goal and scope

The user, 2026-12-09: "As a cheat card, we offer gdscript support, somehow wired through command" and then "Scripting
support? Later i guess."

Design section "Scripting (later)": `#gd EXPRESSION` and `#script NAME ARGS` over files in `config/scripts/`, with a small
API (send, print, variables, gmcp, events). Off by default, switched on by the player, never run from an include or an
imported file: a script has the machine's whole access.

Fact and owner: new: client.scripts, one owner; the building branch adds the row

## Acceptance

- With the switch off no script runs; a script in an imported or included file never runs.

## Validation

Rule tests; quick_gate.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: none until the user asks
Blockers / unverified: later, by the user's word
