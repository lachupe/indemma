# Pictures for Tripo: what works (study of 2026-10-27)

Asked by the user before the first mob picture batch (beasts-1): "Have you performed a study on how to optimize
pictures and consequently prompts for the tripo3d generation? hints, advices, tricks?" Two parts: Tripo's documents and
others' advice on the web, and our own 58 Tripo jobs. Evidence, not policy; `tools/images/model_frames.py` carries what
was taken from it.

## What Tripo and others say

Tripo's help pages answer WebFetch with 403; what they say came through search summaries. Developers' docs and a few
third-party guides were read whole. Little was found about creatures specifically.

| Advice | Source | How sure |
|---|---|---|
| Best single view: front for characters, front three-quarter otherwise; "orthographic 3/4 front view" as a prompt cue | tripo3d.ai/help "image prompt guide" and "multi-view input" | documented (summaries) |
| T-pose for rigging (A-pose suits cloth); Tripo's own image module has a T-pose template | tripo3d.ai/help "better image-to-3D results", blog quick start | documented |
| Quadrupeds: legs clearly apart, a neutral stance, no tangled outline, state the number of limbs and the stance | tripo3d.ai/blog "AI rigging capability boundaries" | community |
| Plain white or light grey background, soft even light; hard shadows are baked into the texture | Tripo prompt guide, quick start | documented |
| The subject fills about 70-85% of the picture; 1024 px or more | tripo3d.ai/help "check the image-to-3D input quality" | documented (summaries) |
| Rig type is chosen, not read from the model: biped, quadruped, hexapod, octopod, avian, serpentine, aquatic; rig v2.5 for non-humanoids, v3.0 for humanoids | developers.tripo3d.com/en/docs/animations-rig | documented |
| Multi-view: front required, left, back, right optional, at least two; any order; same subject, pose, light, background, style and scale; not strictly orthographic; front plus back three-quarter is the most reliable pair | developers.tripo3d.com multiview docs; ai-game.dev/blog/tripo-ai-3d-models-from-reference-images | documented |
| Make the other views from the front picture with an image tool, as "the exact same creature" | ai-game.dev, Tripo multi-view help | documented |
| Check the outline and facing in the preview before paying for texture or rig; fix a texture by retexturing, not regenerating | ai-game.dev | documented |
| Thin parts, loose fur, wings, props in hands come out poorly | (general image-to-3D advice) | inferred |

Not found: whether a pure side view beats a three-quarter view for beasts; poses for birds, spiders and snakes; whether
Tripo removes a background itself; fur, mane and feather quality; how much multi-view helps.

## What our own jobs show

58 jobs in `keep/tripo/<JOB>/` (`image.png`, `tasks.jsonl`), nearly all P1-20260311 on 1024x1024 pictures; the player
bodies in `data/players/body-plan.json` and FEAT.110.

1. **The pose decides the rig type.** rigcheck types the pose drawn: a bat with legs down and wings half spread was
   refused ("others", bat-p1b); the same bat seen from above, wings fully spread, rigged as avian (bat-p2). Crow, duck,
   swan and songbird likewise: spread wings rig as avian with flight; perched, folded wings rig but give no flight (A.17).
   A seated upright squirrel was typed biped (squirrel-p1b). Every beast standing on four legs (warg, lion, bear, boar,
   lynx, pig, sheep) was typed quadruped.
2. **Square canvases worked for every body kind**, flat and long ones too (lizard filling 0.30 of the height, snake,
   fish). The tall 1024x1536 canvas is what shortened the player bodies' arms (span 0.75-0.93, FEAT.110).
3. **Fill 0.5-0.98 gave good models**; no failure was from a small subject.
4. **Backgrounds**: transparent and plain light grey both worked; a dark plain one did too (the elf).
5. **Hands come out as drawn**: closed fists stay fists with no finger bones (the ranger); open hands for v3.0's
   finger rig (the elf, the player bodies).
6. **Faces**: below about 800 faces P1 leaves holes in small props (the crate at 500); creatures used 300-8000.
7. **The auto-rig's own defects** (weights across legs, unnamed bones, unreliable preset clips, no wing or jaw bones on
   the dragon) are fixed in Blender (`tools/blender/tripo_*`), not by the picture.

Not known without rendering the models: which have fused legs, wrong leg counts or baked shadows.

## Taken into the frames

- Every frame on a square 1024x1024 canvas; the subject fills most of it with a margin.
- Beasts and many-legged creatures seen from the front three-quarters, slightly from above, with little perspective;
  the number of legs said in words.
- Flying creatures (birds of the air, bats) seen from above with the wings fully spread, for an avian rig with
  flight; ground birds standing, wings folded.
- Each frame names the rig type to choose in Tripo; bipeds that need fingers get rig v3.0 and open hands.
- Multi-view: views as the same camera height and distance, not strict elevations; a back three-quarter view offered.
- The picture check notes a figure filling less than 60% of the picture's longer side.

## From pictures to installed bodies (2026-10-28)

1. `tools/images/bulk_images.py export --frame model --ids ... --name BATCH`; the user runs `prompts.md` in ChatGPT and
   saves the pictures in `inbox/`; `import BATCH`, look at each picture, `verdict BATCH N ok|redraw WHY`.
2. The user uploads the pictures to Tripo Studio in bulk and downloads each model as the FBX with its rig, one by one,
   under whatever name Tripo gives. Tripo's batch export drops the rig (orcs-trolls-1).
3. `tools/images/tripo_sort.py collect BATCH` (the machine with the downloads) gathers the zips into
   `keep/tripo-studio/BATCH/_inbox/`; copy that folder to arch; `tripo_sort.py look BATCH` there renders one tile per
   model (the zips sharing a texture id are one model) beside the batch's pictures; match them by eye and
   `tripo_sort.py file BATCH ZIP SLUG` each rigged zip.
4. `tools/images/tripo_install.py body BATCH SLUG NAME` (arch) for each, then `pin NAME MOB ...`; then the import,
   provenance, the store push and `data/store.json` on the branch.
5. One body for several mobs, told apart cheaply (2026-10-28): `body ... NAME2 --recolour 70:170=215` makes a variant
   with the cloth's hues moved (tools/blender/recolour_texture.py; cloth of its own colour, not brown on brown), and
   `pin NAME MOB --tint #8090a0 --girth 1.1 --size 0.9 --wear hat` gives a pin its own tint, girth, size and
   accessories (CreatureCatalogue.with_choice()).
6. Other proportions on the same rig (tools/blender/reproportion.py, 2026-10-28): `body ... --proportions snaga` for a
   new download, `variant assets/creatures/tripo/X_Tripo.glb NAME --proportions cub` for an installed body (a beast
   keeps its own clips, their root keys scaled with the legs). Presets: snaga (stooped, long-armed, bow-legged),
   uruk (tall, broad), brute (troll: small head, huge hands, short legs), olog (taller, upright), child, cub (big
   head, short body and legs; pin it with --size). Look at each result: armour and cloth stretch with the bones.

A brief's `model_subject` names a body drawn for many mobs in the prompt ("ordinary townsman" for the mob "man passes
by"). The frames ask every picture for hands in proportion and a clean sheet (people-1, the user).
