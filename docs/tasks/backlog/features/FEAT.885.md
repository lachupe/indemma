---
id: "FEAT.885"
kind: "feature"
status: "open"
priority: "P3"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {}
---

# FEAT.885 — A drying rack for the pipe-weed shop in Felak-Narbulum (room 76)
## Goal and scope

Request: rest of MAPEDIT.1584. The user rejected the old rail with pots ("this model has to go", 2026-12-28); it is gone from every room.
The room's words: "pipeweed leaves and plants ... hanging from strings and racks all over the shop". The strings are drawn, the racks are not.
Outcome: a rack that fits a dwarven shop, with leaves hung to dry, stands where the room's words name it.

## Acceptance

- Look first for a fitting model among those we have. A new model costs credits: ask the user before ordering.
- The user has seen the rack before it is placed.

## Validation

test_rejected_drying_rail.py stays green; a picture of room 76.

## Handoff / resume

Next action: search the kept models.
