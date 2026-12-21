# 0088 — Large open-world models are built from separate parts; the part the player faces gets the most quality
Status: superseded by 0484
Date: 2026-11-24   Decided by: the user
Tags: models, special-places, meshy

## The user's words
> The same approach should probably be applied to most pieces we generate for the open world.

On Fornost by parts: "Lets try it this way".

## Context
The Old Castle of the Lone-lands as one 95 m Meshy model (19,614 triangles, one 2048 px texture) came back with bent walls,
melted detail and smeared stone; a 50k single model would not fix the texture.

## Decision
A large generated place is planned as separate parts (each its own model and full texture, plus straight kit walls where
they fit), still placed as one icon. The part the player stands in front of, usually the gate, gets the most quality.
Try one part first and compare sharpness before spending on the rest. Small props and compact buildings can stay one model
("probably", "most").

## Why
One texture over a whole large place smears.

## Sources
The coordinator's notes, 2026-11-24.
