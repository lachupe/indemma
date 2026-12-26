---
id: "FEAT.799"
kind: "feature"
status: "open"
priority: "P2"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "an independent review reads each dressed room against its words and matched pictures show throne, forge, barracks and pit"}
topic_plan: "self"
fast_check: "tests/test_overlay_check.py"
deep_check: "independent review and pictures after the bake"
---

# FEAT.799 — Moria's orc quarters are dressed as their words say: Durghash stronghold, prison, Burzruth, Uruk-Moragog, Black Chasm
## Goal and scope

Request: the user, 2026-12-26: "Implement next sections, start work on further orcish locations accross the map. / Build the list and start"; "Check places where orc mobs are known to be, just in case."
Outcome: the orc rooms of Moria hold what their words name, district by district; first the Durghash stronghold (43 rooms). Hand rows of props only: no layout, wall kit or rock change.
Depends on: FEAT.776 (orc models). Child of FEAT.302.
Constraints: ADR 0083, 0504; hidden rooms and doors stay hidden; Moria stays dwarven under the orcs.

Fact and owner: data/overlays/readings.json, hand rows; no new fact.

## Acceptance

- Each dressed room shows what its words name, and nothing the words do not name.
- The throne, forge, barracks and pit are recognised at a glance in pictures after the bake.

## Validation

test_overlay_check.py, test_readings_*.py, test_hand_*.py; pictures after the bake; an independent review.

## Decisions and evidence

Study with corrections: indemma-knowledge readings/orc-caves-2026-12-25/moria-orcs.md.

## Handoff / resume

Updated: 2026-12-26 CET
Implemented: study; first package in work
Next action: proofread the first package


## Acceptance

- Each dressed room shows what its words name, and nothing the words do not name. - The throne, forge, barracks and pit are recognised at a glance in pictures after the bake.
