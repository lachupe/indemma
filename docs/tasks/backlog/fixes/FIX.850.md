---
id: "FIX.850"
kind: "fix"
status: "open"
priority: "P2"
area: "fix"
renamed_from: []
owner: "unassigned"
---

# FIX.850 — Rule output left in the hand layer: house_in_place flags, wave space lines and joins (FIX.797 H1 follow-up)
## Goal and scope

FIX.797 H1 moved the models a rule chose out of data/overlays/layout_hand.json into the house census. The rest of the rule output tools/house_spaces.py writes into the hand layer stays there: rooms' `house_in_place` flags, the wave space lines (`house_model: true`, `front`, `portals` with "FEAT.271 wave N, by rule" evidence), `house_join`/`add` of join rows. 'The hand wins' then still protects a rule's line. Move them to a layer of their own (the census or found.json's rules) so the hand layer holds the user's lines only.

Fact and owner: hand.model (owner tools/place_by_hand.py:write_layer); a new row for the rule's place lines

## Acceptance

- No hand line's words name a rule (place_by_hand.who_chose() over every line, not only model lines).
- Pictures do not move (the H1 probes: probe_models.gd, space_dump, room_fingerprint --against).

## Validation

test_fact_owners HandModels widened; quick_gate; the H1 proofs.

Named checks: tests/test_fact_owners.py asserts that no hand line's words name a rule (HandModels widened to every line, not only model lines).

## Decisions and evidence

Risk R4 of the H1 plan (<storage>/houses-sides-1202/h1/PLAN.md); out of H1's scope (models only).

## Handoff / resume

Updated: 2026-12-03 CET
Commit: none (filed from fix/chooser-types, FIX.797 H1)
Implemented: nothing yet
Validation: none yet
Next action: decide the layer (census or found) with the Coordinator
Blockers / unverified: none
