# 0332 — A hand-chosen bridge model is never swapped out by a fix or a verifier; only the user's words drop it
Status: accepted
Date: 2026-12-11   Decided by: the user
Tags: models, bridges, verify, hand   Tickets: FIX.600, FEAT.120   Refines: 0151, 0216

## The user's words
> last causeway screenshot shows different models used for different parts. left one is correct, right one is correct. Middle one looks different.
> Check and make sure that hand-set models are NEVER overridden without questioning via tickets or so

## Context
The Great Causeway is drawn by the dwarven causeway span model (FEAT.120, the user's request). On 2026-11-22 FIX.600 answered a verifier's
"an intact flat slab" by dropping the model of room 12138 (`model_swapped_out` in data/props/bridges.json) and drawing it with the
procedural ruined viaduct stand-in, lighter grey and a different shape. The span before and after it kept the model, so one causeway
showed two looks. ADR 0151 and ADR 0216 protect hand models at building fronts and in the land; nothing protected a bridge row.

## Decision
1. A `model` in a bridge row (data/props/bridges.json) is never dropped, swapped out or replaced by a fix, a verifier's verdict or a rule.
   A picture that says the model does not show the words is a ticket to the user (a question, stage ask-user), not an edit.
2. Only the user's words drop it: the row then carries `model_swapped_out` and `dropped_by_user` quoting them.
3. tests/test_bridge_hand_models.py fails on any `model_swapped_out` without `dropped_by_user`.

## Why
The user's words above: a hand-set model is the user's choice, and a fix or a verifier that disagrees with it asks instead of acting.

## Consequences
- 12138 draws the span model again (the FIX.600 swap is undone); the ruined look waits for prop:dwarven-causeway-ruined-span
  (docs/model-requests.md), which stays asked of the user.
- Refines ADR 0151 and ADR 0216 for bridge rows.

## Sources
The user, 2026-12-11 (the causeway screenshot round); FIX.600; FEAT.120; ADR 0151; ADR 0216.
