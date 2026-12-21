# 0454 — New art stays close to reality: muted and worn, with the player models as the yardstick
Status: superseded by 0484
Date: 2026-12-21   Decided by: the user
Tags: models, art, meshy, rendering   Tickets: FEAT.624

## Evidence
The user, 2026-12-21, on the player and tree models: "Not photorealistic, muted, not really fantasy. But close to reality."
Asked whether this becomes the rule for new models, with existing ones left as they are: "Yes, I guess we at least try to
stick to that style."

## Context
ADR 0077 records "stylised, richly detailed hand-painted, not photoreal". The user's quoted words there ask only to drop
the low-poly look. The player models came out closer to reality, and the user likes them.

## Decision
New picture and model prompts ask for art close to reality: natural proportions, believable materials, muted and worn; not a
photograph, not cartoonish, not high fantasy, never low-poly, faceted or like a Kenney or Quaternius kit. The player models
are the yardstick for models, houses, ground, water and light. Models made before stay unless the user asks.

## Why
It describes what the user already likes, and one yardstick keeps models from different sources together.

## Consequences
Revises the style wording of [0077](0077-detailed-hand-painted-models.md); its ban on low-poly stands, and so do the light
versions that ask for very light low-poly. [0012](../0012-muted-tolkien-art.md) and the painted atlas at far zoom
([0373](../0373-a-living-hand-painted-atlas-changes-artistic-treatment-with-viewing-di.md)) stand. Building rules for models
(solid parts, matte, nothing thin) stand. The shared wording is `tools/meshy/family.json` `looks`.

## Sources
FEAT.624 "The look in the user's words (2026-12-21)".
