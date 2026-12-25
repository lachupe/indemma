---
id: "FEAT.278"
kind: "feature"
status: "done"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
user_word: {"quote": "Close", "day": "2026-12-25", "source": "in chat to Orga Small, 2026-12-25 (pasted cities and instances list)", "recorded_by": "927ad807-151c-5fc8-8bcf-b5815dc2ebac"}
closed: "2026-12-25"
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

## Map-edit package 2026-12-21

MAPEDIT.580, west of 13303 in Ost-in-Edhil. The user: "literally every hole" in the 3x3 block gets a filler house in ruined elven stone, at the size of the houses there. No hand layer can put a building in a cell with no room, so it waits for this feature.

Capture lines: `ost-in-edhil:13303:orbit:270:0.7:80`

## Closed by the user, 2026-12-25

> Close

Source: in chat to Orga Small, 2026-12-25 (pasted cities and instances list). Recorded by 927ad807-151c-5fc8-8bcf-b5815dc2ebac.
