# 0112 — Tripo makes beasts, super mobs and every animal that must move; ordinary bipeds stay off it
Status: superseded by 0484
Date: 2026-10-06; moving animals 2026-10-09   Decided by: the user
Tags: models, tripo, spending, figures

## The user's words
> I'd prefer to use tripo for non humanoid models, if they turn are good.
> we need tripo for complicated models
> All the biped creatures should probably not be on the list. Except for supermobs. These should likely get extra treatment and extra animations

## Context
Tripo3D and Meshy were compared on a warg, the kraken and a ranger, and on walls and props: Tripo P1 came out cleaner and
its API rigs non-bipeds, which Meshy's rig cannot. On 2026-10-09, 18 Meshy animals (rabbit, fish, slug ...) were made
without a skeleton and would have had to be generated again on Tripo.

## Decision
- Tripo P1 for beasts and monsters (quadrupeds, spiders, serpents, the kraken kind), and preferred for non-humanoid pieces
  (door leaves, wall-kit pieces, props) when its results are good; fall back to Meshy where a Tripo result is poor.
- Every super mob, bipeds among them (the Balrog), gets a Tripo body plus its own signature clips, bound through its
  `mobs.json` pin's `clips`. Ordinary biped creatures (trolls, giants, Olog-hai) are not Tripo work.
- Any beast, bird, fish, insect or snake that must move is made on Tripo only (`tools/tripo/tripo.py`: image to 3D, the free
  rig check, then rig and animate), never first on Meshy. Plants and still props may stay on Meshy.
- Non-biped clips are made in Blender; Tripo's own presets proved unreliable.
- Pictures are prompted from MUME's own words, never from film designs.

## Why
Cleaner bodies and rigging for non-bipeds; a Meshy body of a moving animal is a wasted generation.

## Consequences
Every Tripo spend waits for the user's yes on the list and its price ([0026](0026-model-spend-needs-users-yes.md)).

## Sources
The coordinator's notes, 2026-10-06 and 2026-10-09; tools/tripo/tripo.py.
