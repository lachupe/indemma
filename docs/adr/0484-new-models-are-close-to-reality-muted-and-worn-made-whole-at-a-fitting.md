# 0484 — New models are close to reality, muted and worn, made whole at a fitting triangle count, by Meshy t2.5 or Tripo
Status: accepted
Date: 2026-12-21 (merge; the decisions date from 2026-10-06 to 2026-12-21)   Decided by: the user
Tags: models, art, meshy, tripo, performance, figures, special-places, spending   Tickets: FEAT.314, FEAT.624
Replaces: 0077, 0078, 0088, 0112, 0326, 0454

## Evidence
- 2026-10-06: "I'd prefer to use tripo for non humanoid models, if they turn are good." "All the biped creatures should probably not be on the list. Except for supermobs."
- 2026-11-19: "Aren't the trees a bit too lowpoly?" "only 4k? Some structural elements are complex".
- 2026-11-24: "The same approach should probably be applied to most pieces we generate for the open world."
- 2026-12-21: "Not photorealistic, muted, not really fantasy. But close to reality." Asked whether it is the rule for new models: "Yes, I guess we at least try to stick to that style."

## Decision
**The look**
1. New picture and model prompts ask for art close to reality: natural proportions, believable materials, muted and worn; not a photograph, not cartoonish, not high fantasy, never low-poly, faceted, flat-shaded (0077) or like a Kenney or Quaternius kit. The player models are the yardstick for models, houses, ground, water and light. (from 0454)
2. The shared wording is `tools/meshy/family.json` `looks`. The building rules (solid parts, matte, nothing thin) and the light versions that ask for very light low-poly stand. Models made before stay unless the user asks. (from 0077, 0454)

**Triangles**

3. Caps are proposed per batch by complexity, not a flat 4k or 8k. The desolation batch: ruined wall modules 8k; broken field wall, fallen fence, charred beams, debris heap, burned trunk 6k; collapsed barn, burned house shell 12k. Trees 10k goal, 12k cap. Architectural pieces get fitting counts. (from 0078)
4. Never cut, decimate or remesh a model; one far over its cap is generated again. (from 0078)
5. Walls that repeat along sides are measured with the probes after installing. (from 0078)

**Large places**

6. A large generated place is planned as separate parts, each its own model and full texture, with straight kit walls where they fit, still placed as one icon. The part the player stands in front of, usually the gate, gets the most quality. Try one part first and compare sharpness before spending on the rest. Small props and compact buildings can stay one model ("probably", "most"). (from 0088)

**Which maker**

7. Meshy models keep the house settings: meshy-t2.5 with meshy-n1 paint. Meshy 7.5 is not used for props or places. A later Meshy model gets the same blind test before any switch. (from 0326)
8. Tripo P1 makes beasts and monsters (quadrupeds, spiders, serpents, the kraken kind) and is preferred for non-humanoid pieces (door leaves, wall-kit pieces, props) when its results are good; fall back to Meshy where a result is poor. (from 0112)
9. Any beast, bird, fish, insect or snake that must move is made on Tripo only (`tools/tripo/tripo.py`: image to 3D, the free rig check, then rig and animate), never first on Meshy. Plants and still props may stay on Meshy. (from 0112)
10. Every super mob, bipeds among them, gets a Tripo body plus its own signature clips, bound through its `mobs.json` pin's `clips`. Ordinary bipeds (trolls, giants, Olog-hai) are not Tripo work. Non-biped clips are made in Blender. (from 0112)
11. Pictures of creatures are prompted from MUME's own words, never from film designs. (from 0112)

## Why
One yardstick keeps models from different sources together. (0454) Distant levels are made automatically, so near triangles cost less. (0078) One texture over a whole large place smears. (0088) A Meshy body of a moving animal is a wasted generation. (0112)

## Consequences
Spending and reuse: ADR 0485. The model bound to a mob: 0254. Look references: 0075.

## Replaces
| ADR | Carried | Dropped, and why |
|---|---|---|
| 0077 | 2 (family.json, earlier models stay) | "Stylised, richly detailed hand-painted game art": 0454. |
| 0078 | 3, 4, 5 | Nothing. |
| 0088 | 6 | Nothing. |
| 0112 | 8 to 11 | Nothing. |
| 0326 | 7 | The measurements: in the archived record. |
| 0454 | 1, 2 | Nothing; its note that 0012 and 0373 stand still holds. |
