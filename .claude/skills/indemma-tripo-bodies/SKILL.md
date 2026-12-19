---
name: indemma-tripo-bodies
disable-model-invocation: true
description: >-
  Take a batch of Tripo Studio downloads (rigged FBX zips under whatever names Tripo gives) into Indemma as creature
  bodies and pin them on mobs; also Tripo API jobs (tripo.py). Use for "import the Tripo batch", "sort the Tripo
  downloads", "install a Tripo body", pin a model on a mob, a body variant (recolour, proportions), character texture
  tiers.
---

# Tripo bodies

Runs: a fresh Sonnet worker for the mechanical intake; the matching by eye in the session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Request row: each body's row in docs/model-requests.md (indemma-request-model): `modelled` after the review says good, `installed` after the import, `rejected` with the reason.

How-to: docs/references/tripo-pictures-2026-10-27.md, "From pictures to installed bodies"; tools and flags: docs/current/assets-and-models.md, "Tripo" and "Bodies and creatures"; every command's header in `tools/images/tripo_sort.py` and `tools/images/tripo_install.py`.

1. Pictures first (indemma-picture-batches; player and humanoid bodies: indemma-body-pictures, four views with five open fingers): only checked pictures go to Tripo. The user uploads them to Tripo Studio in bulk and downloads each model as the FBX with its rig, one by one (the batch export drops the rig). A model maker's worktree is a library checkout: run `tools/store.sh pull --local --library` first, so every library file is there (ADR 0196); a new model the game uses goes into the release set too (`tools/asset_census.py check --add-missing`).
2. Nothing trusts a file name ("orc+warrior+3d+model (2).zip"). On the machine with the downloads: `python3 tools/images/tripo_sort.py collect BATCH [--from DIR]` gathers the zips into `keep/tripo-studio/BATCH/_inbox/`; copy that to the test machine, where `keep/` lives.
3. On the test machine: `tripo_sort.py look BATCH` renders one tile per model (zips sharing a texture id are one model) beside the batch's pictures. Match by eye (colour guesses were mostly wrong), then `tripo_sort.py file BATCH ZIP SLUG` for each rigged zip. Nothing is deleted.
4. Install: `python3 tools/images/tripo_install.py body BATCH SLUG --mob KEY [--mob KEY ...] [--notable KEY] [--said "the user's words"] [--pack ID] [--request mob:THING] [--class big|player]` (FBX to GLB by `tools/blender/fbx_to_glb.py`, finished at 4K by `tools/blender/meshy_finish.py`, texture tiers by `tools/meshy/character_tiers.py`; refused without a rig). The keys are the ones the batch block names (its "Creature:" line), never guessed. It names the file after the first key (`Swarm_Of_Blow_Flies_Tripo.glb`; `tools/made_for.py name KEY` prints it) and writes the made-for binding at once (data/mobs/made_for.json, ADR 0254), so the model is drawn for exactly those mobs. Why: names like Blow_Fly or Sable_Steed lost what the model was made for (2026-12-05). A pool word in the name (data/creature_catalogue.json `models`) is fused with the word before it (grey wolf -> Greywolf), or the body would turn up on unbound mobs; `--pool` only for a body meant for that pool. Words the block names as a group ("and other swarms") are not bound: ask the user.
5. Looks and more mobs: `tripo_install.py pin NAME MOB ... [--tint HEX] [--girth G] [--size S | --height M] [--wear KIND]` binds MOB to the model (made_for.json) and writes its looks in `data/mobs/mobs.json`.
6. One body for several mobs: `body ... NAME2 --recolour 70:170=215` (cloth hues moved), `--proportions snaga|uruk|brute|olog|child|cub` (tools/blender/reproportion.py, same rig), or `variant SOURCE.glb NAME ...` for an installed body. Look at each: armour and cloth stretch with the bones.
7. Rig problems, beasts and clips: rig-and-animate.
8. After a batch: `./run.sh --headless --import`, the `data/asset-provenance.json` rows, `tools/store.sh push --only=creatures,texture_variants`, and `data/store.json` on the branch; hand over "PLEASE LAND branch @ SHA".
9. **Tripo Studio MCP** (the user installed it 2026-12-19; tools `mcp__tripo__*`, user scope, the Studio subscription's credit pool; a session started before the install does not see them: start a new one). One body, in this order, each call with its own stable `idempotency_key` (on an unclear outcome recover by that key, never resubmit):
   1. Upload each picture: `tripo_create_image_upload_grant` (content_type, exact size_bytes) then an HTTP PUT of the file with the returned headers (curl); keep the returned `object_key`. No URLs, no local paths.
   2. `tripo_multiview_to_model` front/left/right/back = the object keys; `family=smart_mesh`, `model_version` Nexus-v2.0-20260801, `quad=true`, `face_limit` about 12000, `symmetry=true`, `texture=true`, `texture_quality=detailed` (4K), `delight=true`. Wait with `tripo_get_model_task` / `_progress`; the model id is in `task.model_ids`.
   3. `tripo_rig_model` `topology=biped`, `spec=mixamo` (no finger switch: count the finger bones of the download, rule 2 of the intake).
   4. `tripo_export_model` `format=fbx`, `texture_packaging=zip`, `fbx_preset=blender`, `texture_size=4096`; then `tripo_get_model_export` with `task.export_id` gives a short-lived download URL. Save the zip named with the body's code into the downloads folder, then steps 2-4 above.
   No tool reads the balance or prices a call: say the expected cost first, write every task id, setting and cost seen in the batch's notes, and keep to one or two bodies at a time (plan concurrency slots are limited).
10. Tripo API instead of Studio (`tools/tripo/tripo.py balance|image3d|text3d|multi3d|texture|rigcheck|rig|animate`): paid, so the price and the user's word first; `rigcheck` and `balance` are free. Key: `TRIPO_API_KEY` or `~/.config/tripo/api_key`; never print it. Tripo models face +X (`meshy_finish.py --turn -90`).

**Textures (FEAT.148, PERF.47):** every picture a model brings imports VRAM-compressed with mipmaps, a normal map as a normal map, BC7 where `tools/texture_imports.py` names it (banners, foliage cards); lossless only under `assets/ui/` and a listed 2D folder, never a picture drawn in 3D (an orphan `<Model>_Image_N` beside a `.glb` counts as one): one a `.glb` or `.gltf` names (extracted or by uri), or one a material or shader in the 3D code loads; the few lossless exceptions are `KEPT_LOSSLESS`, each with its reason. After the import run `python3 tools/texture_imports.py check` (`fix` repairs the `.import` files); `tools/store.sh push` refuses a pack that breaks it.
