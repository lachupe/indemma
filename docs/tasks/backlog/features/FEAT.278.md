---
id: "FEAT.278"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.278 — S8 City holes: filler buildings in the empty cells inside a city block, in the city's culture and state

## Goal and scope

S8 City holes (low priority). Empty cells inside a city block get filler buildings in the city's culture and state. Ost-in-Edhil 13303 was asked by hand first (MAPEDIT.580: ruined elven stone, same scale as the drawn houses, no rooms, no exits).

## Acceptance

- Rule-driven fillers for empty cells inside a city block; count of empty cells inside city blocks before -> 0.
- Fillers use the city's culture/state; they are marked as fillers (provenance) and never carry exits.

## Validation

Census of empty city cells, `tools/quick_gate.sh`.

## Decisions and evidence

Related: MAPEDIT.580 (hand version); FEAT.271 (houses as models on sockets). Source: HANDOVER-2026-11-13, S8.

## Handoff / resume

Updated: 2026-11-13 (Europe/Berlin)
Commit: none (filed from the ThinkPad lead's queue, docs/tasks only)
Implemented: nothing yet
Validation: none yet
Next action: after MAPEDIT.580 shows what the user accepts, generalise
Blockers / unverified: none; evidence is from the user's walk and not yet re-checked on main
