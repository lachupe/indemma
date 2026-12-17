---
id: "FEAT.162"
kind: "feature"
status: "open"
priority: "P3"
area: "map/data"
legacy_id: "FEAT.162"
owner: "unassigned"
---

# FEAT.162 — Mapper's audit: 152 unmapped ways back and 184 bent ways that the client calls one-way

## Goal and scope

Type: research. Depends on: none.

From the one-ways study (`indemma-knowledge/proposals/oneways-2026-10-29/README.md` §3.9; rows of kinds `reverse-unmapped` and `bent-way` in `oneways.tsv`, with
samples):

- 152 exits whose room across has an exit back that nobody mapped: most likely two-way in MUME;
- 184 exits whose room across leads back to another room: the map bends, or a mapping slip;
- also the 274 silent one-ways (FEAT.161) where a missing exit is possible.

Make one list, grouped by area, for a live check in MMapper (walk back, record the exit). Corrections go into the
map through MMapper, not into the client. Hand-written exceptions are not this ticket.

## Acceptance

- The list exists, and each checked row says confirmed one-way, two-way (mapped now) or bent.

## Validation

The one-ways census re-run on the new map shows the change.

## Decisions and evidence

- Study: `indemma-knowledge/proposals/oneways-2026-10-29/README.md` §3.9, §5 step 8.

## Handoff / resume

Updated: 2026-10-29 CET
Commit: docs/oneways-study (this record)
Implemented: nothing
Validation: none
Next action: make the grouped list
Blockers / unverified: needs live play in MUME
Proposed TODO / changelog text: none
