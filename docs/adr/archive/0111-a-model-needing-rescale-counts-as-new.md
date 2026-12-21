# 0111 — An existing model that only fits after rescaling counts as new; a retexture fit needs a yes
Status: superseded by 0485
Date: 2026-11-12   Decided by: the user
Tags: models, meshy, spending

## The user's words
> rescale proved to be not worth it.

## Context
The kits model list marked existing models that fit only after scaling (a corner at x0.92) as fits.

## Decision
- When existing models are checked against a wish, a match that needs scaling is marked new, not a fit.
- A retexture-only fit stays a fit but needs the user's yes (it costs credits).
- Model lists mark each row ready, retexture fit or new, and order batches ready first, then retexture, then new, with a
  credit estimate.

## Why
Scaled models looked wrong in place (proportions, texel density) more often than they saved work.

## Consequences
Refines [0058](0058-reuse-existing-models-first.md). Spending still needs the user's yes ([0026](0026-model-spend-needs-users-yes.md)).

## Sources
The coordinator's notes, 2026-11-12.
