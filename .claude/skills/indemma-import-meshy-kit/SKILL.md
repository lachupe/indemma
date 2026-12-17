---
name: indemma-import-meshy-kit
disable-model-invocation: true
description: >-
  Import a Meshy "kit" (many props generated as one GLB, e.g. a CC0 community kit of fences, crates, wells, signposts,
  rocks) into Indemma as separate props and give them to prop kinds. Use when the user drops such a GLB (usually in
  manual_downloads/ beside the main checkout: `tools/store_paths.py downloads`) and asks to split it, import it, or
  use its items as props.
---

# Import a Meshy kit

Runs: a fresh Sonnet worker; the culture and kinds decided in the session ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Request row: a kit item that fills a row of docs/model-requests.md sets it `installed` (or `pack-covered` when an existing item meets it); items no row asked for need none.

Follow docs/current/assets-and-models.md, "Meshy kits"; in short (the Meshy store is outside git, beside the main checkout: `tools/store_paths.py
meshy` prints it on this machine; never write a machine's path into a catalogue; docs/current/assets-and-models.md, "Where the files live"):

1. Work in a worktree branch (AGENTS.md "Integrate"). Copy the kit to `"$(tools/store_paths.py meshy)"/kits/<kit>/kit.glb`. A model maker's worktree is a library checkout: run `tools/store.sh pull --local --library` first, so every library file is there (ADR 0196); a new model the game uses goes into the release set too (`tools/asset_census.py check --add-missing`).
2. `tools/meshy_kit/split.py <kit.glb> <scratch>/split <stem>`; read `index.json` (sizes, triangles).
3. Ask the user before `tools/meshy_kit/preview.sh <scratch>/split` (it renders, off-screen); look at the numbered
   pictures (crop and zoom them with PIL rather than rendering again). Add `--merge`/`--drop` where items came apart
   or stuck together, and split again.
4. Write `data/props/meshy_kits/<kit>.json`: every item's `name` (after the place or kit slot it was made for, as the
   request row names it: `Rivendell_Roof_Gable_End`, so the file still says its target once it is installed), `piece`, `what` (mark guesses), the `assign`
   of kinds in `data/props/rules.json` it should draw (look at the kinds first: `place`, `footprint`, `length`, the
   current pieces and appearances), its `culture`, the `provenance` entry, and `"source_file": {"path": "kits/<kit>/kit.glb", "name": "kit.glb"}`
   (relative to the store); then `tools/meshy_kit/stamp_sources.py data/props/meshy_kits/<kit>.json` adds its md5,
   time and bytes. Ask the user which culture the kit is
   when it is not plain.
5. `(source tools/machine.sh && nice -n "$NICE" tools/assets.py install data/props/meshy_kits/<kit>.json)` (install.py, then the release set, ADR 0197): the
   niceness is this machine's `NICE` (`tools/machine.sh --show`), never a fixed number.
6. Headless tests: architecture_smoke, terrain_facts_smoke, wall_kits_smoke, props_smoke (`tests/run_all.sh
   ...`; the map is map.conf's), plus any test that names a replaced piece.
7. `tools/store.sh push` sends the kit (in the store checkout, `indemma-store` beside the main checkout) to the
   shared store and rewrites `data/store.json` (docs/setup.md, "The shared store").
8. Commit on the branch (assets with `.import` files and `data/store.json`, by name; never `git add -A`) with a
   `Changelog:` trailer directly above Co-Authored-By (never edit CHANGELOG.md), then hand over "PLEASE LAND branch @ SHA"
   (skill indemma-gate-and-hand-over).

**Textures (FEAT.148, PERF.47):** every picture a model brings imports VRAM-compressed with mipmaps, a normal map as a normal map, BC7 where `tools/texture_imports.py` names it (banners, foliage cards); lossless only under `assets/ui/` and a listed 2D folder, never a picture drawn in 3D (an orphan `<Model>_Image_N` beside a `.glb` counts as one): one a `.glb` or `.gltf` names (extracted or by uri), or one a material or shader in the 3D code loads; the few lossless exceptions are `KEPT_LOSSLESS`, each with its reason. After the import run `python3 tools/texture_imports.py check` (`fix` repairs the `.import` files); `tools/store.sh push` refuses a pack that breaks it.
