# 0318 — Any prop may stand anywhere: a piece with a gem block is no gem-only piece
Status: accepted
Date: 2026-12-10   Decided by: the user
Tags: props, gems   Tickets: MAPEDIT.1182

## The user's words
> Wtf?
> Any prop should be usable anywhere.

## Context
tests/test_gems.py held `test_gem_models_only_in_sockets`: a piece with a `gem` block in data/props/imported_pieces.json
could not be named by the word rules (data/props/rules.json), the registry or any other overlay, so a hand row in
data/overlays/gems_hand.json could not use a piece the rules also place (the broken Numenorean arch fragment for the Dark
Hallway 5622, the study's hearth and shelves). Nothing in the bake or the game needed that; only the test held it.

## Decision
A piece's `gem` block is its measured footing for sockets (size, floor, sink, doors), nothing more. Any piece may stand in a
gem row, a word rule, a kit or anywhere else at the same time. No test or tool forbids a piece being used in two systems.

## Why
The user: any prop should be usable anywhere.

## Consequences
The exclusivity test is deleted. Hand rows may use rule pieces (add the gem block when a row first uses one).

## Sources
MAPEDIT.1182; tests/test_gems.py; data/overlays/gems_hand.json.
