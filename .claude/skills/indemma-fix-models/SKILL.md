---
name: indemma-fix-models
disable-model-invocation: true
description: >-
  The only edits allowed on a generated (Meshy or Tripo) model and how to make and check them: base plate, stray
  floaters, leftover parts, standing a house, recolour or repaint, off-screen review. Use before touching a GLB's
  geometry or texture, when asked to "clean", "fix", "shrink", "decimate", "resize", "reduce" or "cut" a model, or
  when a model is over its triangle cap.
---

# Fix models

Runs: a fresh Sonnet worker for a named fix; the look judged in the session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Request row: the model's row in docs/model-requests.md keeps its status; add what was fixed and when to its status cell (a redo of a `rejected` row goes back through indemma-create-models).

Rule: docs/current/model-process.md step 4 (the user, 2026-11-11 and 2026-11-19). **Never decimate, remesh, cut down or lower a model's quality.** Over a quarter past its class's cap means generate again (indemma-create-models), not reduce; `tools/meshy_kit/install.py` refuses a model above 1.25 x its cap. Every tool below writes a new file and refuses to write over its input; keep the uncut source in `keep/meshy` (never delete anything in `keep/`). Blender (skill indemma-blender sets `$BLENDER` from machine.conf): `"$BLENDER" -b --factory-startup -P tools/blender/<tool>.py -- --input IN --output OUT ...`.

Allowed, each named by the user:
1. Base plate Meshy baked under a model: `tools/blender/drop_plate.py` (drops only the plate's faces; anything lying on the slab goes with it, look after; `--plane` only after a look).
2. Stray parts hanging in the air: `tools/meshy_kit/drop_floaters.py` (its header has the flags).
3. A whole model's own faces where a separate part now stands over them (a melted gate under a new gatehouse): `tools/blender/cut_box.py`, with a before/after render.
4. A house stood for the game (FEAT.271): `tools/blender/house_normalise.py` (turn, scale to `--long`, foot at 0; `--clean smoke|turf_back`); nothing decimated.
5. Texture only: `tools/meshy/recolour_glb_texture.py` (acid moss to muted green), `tools/blender/recolour_texture.py` (cloth variants), `tools/meshy/meshy.py retexture JOB --mesh FILE --image-id KIT_PICTURE` (paid, about 10 credits, the user's word first) to match a kit's stone tone.
6. Finishing on install: `tools/blender/meshy_finish.py` (texture size, shading, Meshy's clips dropped, armature scale; never decimates) with the flags of the thing's class in `tools/meshy/family.json` (the tool's bare defaults are the house finish, smooth at 1024 px; flat faces only with `--no-smooth`, a smaller texture only with a smaller `--texture`); texture tiers `tools/meshy/texture_variants.py` and `character_tiers.py` copy images only.
7. A weapon: `tools/blender/normalise_weapon.py` (hand-prop convention).
Anything else (a new cut, stretch or reshape: `stretch_band.py`, `reproportion.py`, `widen_opening.py`, `cut_opening.py`) is the user's call per model: ask, naming the model and showing what changes.

Check: `tools/blender/render_views.py --input OUT --output STEM --views front,quarter,back,top` (off screen) beside the same views of the input; say the triangle counts before and after. Then install (indemma-place-assets).

**Textures (FEAT.148, PERF.47):** every picture a model brings imports VRAM-compressed with mipmaps, a normal map as a normal map, BC7 where `tools/texture_imports.py` names it (banners, foliage cards); lossless only under `assets/ui/` and a listed 2D folder, never a picture drawn in 3D (an orphan `<Model>_Image_N` beside a `.glb` counts as one): one a `.glb` or `.gltf` names (extracted or by uri), or one a material or shader in the 3D code loads; the few lossless exceptions are `KEPT_LOSSLESS`, each with its reason. After the import run `python3 tools/texture_imports.py check` (`fix` repairs the `.import` files); `tools/store.sh push` refuses a pack that breaks it.
