---
id: "FEAT.576"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.576 — Profile setup: a new character picks a template; the Keys window shows the layers and where each rule comes from
## Goal and scope

The user, 2026-12-09: "How the user creates profile, where he selects his config - UI part".

Design section "Setup in the interface". ProfileScreen's creation view gains a "Setup" field listing the templates with a
line of description each, preselected from class and race. The Keys and aliases window gains the layer header
(System, Template with a chooser, Core, Character), shows for each rule the layer it comes from, writes an edit to Character
or Core, overrides a shipped row instead of editing it, and offers "Copy into my character", "Open the config folder" and
"Manual".

Fact and owner: client.config_layers (FEAT.575); the template a character plays on: its `#template` line, one owner

## Acceptance

- A new character plays at once on the template chosen; changing the template in the Keys window changes the keys without a restart.
- Every row of the Keys window names its layer; a shipped row cannot be edited in place.

## Validation

Rule tests on a made profile and made templates; the user looks at both windows.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: after FEAT.575
Blockers / unverified: FEAT.575

### 2026-12-09 (ADR 0304)

Changed by ADR 0304 items 6-7 (the user's words there). First setup: the proposed setup explained once by the template's sections; then "Use Azazello's" (copies core and one player file), "Bring my own" (the prompt and manual, then Import, which makes the files the player's core and player), or "Start empty". Editors: a tab a kind, the whole effective list sortable by name, key or file, a "From" column, a file filter, in-place edit of the player's own line, an override in "Save to" for a system line, "Open file". Design section 6 as rewritten.

### 2026-12-09 (ADR 0305)

Setup copies core and one character template into the new character's file; Import takes a core and character files.
