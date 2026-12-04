---
id: "FIX.872"
kind: "fix"
status: "open"
priority: "P1"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.872 — portal_icons_smoke red on main: new_hobbit_hole's smial ground and four Shire hobbit holes with a house entrance model (after the folk sizes)
## Goal and scope

tests/portal_icons_smoke.gd (map tier) is red on main (found 2026-12-04 by the Blue Mountains session at main f07576c37, run alone in a
set-up worktree of main's code; the same two checks red on fix/drawn-models-851, so no branch's):
- "The new_hobbit_hole fits a smial's ground on a cell: [P: (-8.0, -8.0), S: (16.0, 16.0)]"
- "Every Meshy entrance on the map is where its look belongs": space:fishing-supplies-store, space:house-3079, space:maggot-s-farm,
  space:mayor-of-newbury-s-office: "a model for a house house (hobbit-hole true)".
The last main commits touching what it reads are the folk sizes (ADR 0215 slice 1): 6c4eb9c38 "SmialModel: read FolkSize directly",
636422cbc "WIP folk sizes ... cave_shell and SmialModel read it". Find which rule moved, fix it at its owner (never re-record the check).

Fact and owner: <tools/facts.py who SmialModel / FolkSize>

## Acceptance

- portal_icons_smoke green on main with no check loosened.
- The four Shire places draw a hobbit hole (or the house the rule says), and the check says why.

## Validation

portal_icons_smoke alone (`-- --map=...`); quick_gate.

## Decisions and evidence

Logs: <storage>/jobs/main-portal-icons2.log (main's code), <storage>/houses-sides-1202/fix851/portal_icons_smoke.log (FIX.851's branch).
Filed at the Coordinator's word, 2026-12-04.

## Handoff / resume

Updated: 2026-12-04 (CET)
Commit: none
Implemented: nothing
Validation: red on main as above
Next action: diff SmialModel's ground/fit and the entrance look rule before and after 636422cbc
Blockers / unverified: whether the folk sizes are the cause (the likeliest, not proven)
