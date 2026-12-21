# 0026 — Model and API spending needs the user's yes; first rounds are schematic
Status: superseded by 0485
Date: 2026-10-25; restated 2026-11-22, 2026-11-23   Decided by: the user
Tags: models, meshy, spending   Tickets: FEAT.91

## The user's words
> We have a bit of meshy budget, but please do first round as schematic, if possible. To show how it might look like and then we will look for models.

## Context
Sides packages (FEAT.91) were about to order models before anyone had seen the shapes in the game.

## Decision
- A first round is built from generated meshes and existing kits, with pictures for the user; candidate pieces for
  Meshy are listed in the record, never generated before the user picks.
- Every Meshy, Tripo, picture or API spend waits for the user's yes on the price, also when the user is away.
- A generated special-place model: a place study first (rooms around, lore, exits and leaves), an adviser reviews the
  prompt, the user approves the price, `tools/gem_spec.py check` at install.

## Why
See the shape in the game before spending credits; pick models for what earns them.

## Consequences
Check stock first ([0058](0058-reuse-existing-models-first.md)); model requests are rows in docs/model-requests.md
(docs/current/model-process.md).

## Sources
The coordinator's notes, 2026-10-25, 2026-11-22, 2026-11-23; AGENTS.md "Integrate".
