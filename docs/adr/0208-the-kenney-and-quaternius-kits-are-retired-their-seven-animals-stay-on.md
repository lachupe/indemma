# 0208 — The Kenney and Quaternius kits are retired; their seven animals stay only as clip sources
Status: accepted
Date: 2026-12-01   Decided by: the user (via the coordinator)
Tags: models, kits, animation, assets   Tickets: FEAT.399

## The user's words
> They do NOT look good in current game style ... We can likely retire the kits.

(2026-11-28.) Asked on 2026-12-01 about the seven Quaternius animals that are not drawn but give the Tripo quadrupeds
their clips:

> Ok, can you strip it down to just this piece? Well, may be that 7 animals kit might be useful for animations

and then "GO ahead".

## Context
FEAT.399 step A measured 776 files (138.2 MB) of the Kenney and Quaternius kits that nothing loads. The Quaternius Bull,
Cow, Deer, Donkey, Fox, Stag and Wolf are not drawn, but `tools/blender/tripo_quadruped_retarget.py` and
`smob_mithnaur_clips.py` retarget their clips onto Tripo bodies.

## Decision
- No new reference into a Kenney or Quaternius kit folder: `tests/test_kit_folders_forbid.py` holds every file that reads
  one to `tests/kit_folders_allowlist.json`, a list that only shrinks (ratchet to 0 as FEAT.399's later steps replace
  the drawn pieces). UAL1/UAL2 (the animation library) stay unless the user says otherwise.
- The dead files are deleted from the library with their release lines; paid or closed sources keep their copy in keep/.
- The seven animals are animation sources, not bodies: `assets/animations/quaternius-animals/<Name>.glb` (a `.gdignore`
  folder, library only, never in the release), holding what the retarget reads: the skeleton, every clip and the skinned
  mesh (its weights choose the bone map, its lowest point the hip height); no materials. Tests that need a Quaternius
  animal body use the husky.

## Why
The kits do not fit the game's look (decisions 2026-11-19: stylised, richly detailed, hand-painted, never Kenney or
low-poly); the animals' clips are still useful for the Tripo quadrupeds.

## Consequences
FEAT.399 steps B to E replace what the game still draws and lower the allow list. A retarget runs in a library checkout.

## Sources
FEAT.399 ("Step A: dead files", step A done); tools/blender/tripo_quadruped_retarget.py; tests/test_kit_folders_forbid.py.
