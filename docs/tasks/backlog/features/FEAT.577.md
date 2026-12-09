---
id: "FEAT.577"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.577 — Shipped templates: Mr. Azazello's, the class variations and a troll's
## Goal and scope

The user, 2026-12-09: "we need the initial "proposed by mr.Azazello" config, and a few additional variations for mage,
warrior, troll etc".

Design section "Templates": `azazello` (recommended; from today's shipped default, the `aza` include and the user's own
powwow files), `warrior`, `ranger`, `scout`, `healer`, `mage` (each includes azazello's base and adds its class's), `troll`,
`empty`. Each has a one-line description the setup field shows. The slot keys (`#bind F1=#slot 1` ...) live here, not in
system (FEAT.578).

Fact and owner: none new: data under data/config/templates/, read by FEAT.575's resolver

## Acceptance

- Every template reads with no diagnostic and no chord bound twice in one context.
- The user plays a warrior and a mage on theirs and says what is missing.

## Validation

A test reads every shipped template through the resolver; the user plays.

## Decisions and evidence

ADR 0302 (the user, 2026-12-09; the design by Fable on the user's "There i leave the design to you"). Design: docs/tasks/client-language/design-1209.md.

## Handoff / resume

Updated: 2026-12-09 CET
Commit: none
Implemented: nothing
Validation: none
Next action: with FEAT.575; the user's powwow files are on the edit machine
Blockers / unverified: the user's own powwow files for azazello's content
