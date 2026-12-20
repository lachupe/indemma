---
name: indemma-place-assets
disable-model-invocation: true
description: >-
  Install an existing or new model and make a room, place or entrance draw it (catalogue install, wall kit, gem or
  part, hand spec, entrance model) and get it landed. Use for "place this model", "why is the hand model not drawn", a
  hand spec (place_by_hand), gems_hand.json, a wall kit or curtain, a way-in or entrance model, or any model that is
  installed but stands in no room.
---

# Place assets

Runs: a fresh Sonnet worker for a briefed placement; Opus for an entrance or a mechanism fault ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Owners this touches (ADR 0212, `tools/facts.py who`): `wayin.model` (bake/planes/entrance_fronts.py; the game picks nothing), `hand.valid` (GemSchema; its Python mirror in bake/inputs/hand_layers.py is held by tests/test_gems.py), `building.size` (open: FIX.797). A new placement rule is a new fact: its row first.

Request row: the piece's row in docs/model-requests.md goes `placed` once a rule or hand line names it, in the same branch; the coordinator sets `landed` after the user saw the look. A row with a ticket is placed in that ticket's room (a hand row naming the ticket); the ticket's `Waits on model` line is closed and it moves to `handed-over` via `tools/task_index.py handover ID` with the branch.

Process: docs/current/model-process.md steps 6 to 8; hand commands: docs/manual/map-edits.md; the cataloguing of a Meshy kit: the skill `indemma-import-meshy-kit` (follow it, do not repeat it).

1. Work in a worktree branch (`tools/worktree_setup.sh` first). Sessions only code and push; the coordinator lands and runs every bake: hand over "PLEASE LAND branch @ SHA" (push, then check origin's SHA equals it). No `preview_bake.sh`; a trial look comes from the coordinator's package.
2. Install: `(source tools/machine.sh && nice -n "$NICE" tools/assets.py install CATALOGUE.json)` (install.py, then the release set, ADR 0197); every row names its `target` (a kind, front, kit, hand line, or `none` with a reason), a provenance row and a store push (`tools/store.sh push`). A kit: `import-meshy-kit`.
3. Find the way it is placed today before adding a second: rule defaults (`data/props/rules.json`, code picks `bake/planes/building_fronts.py` HOUSE_PICKS, `bake/planes/mouth_choice.py`), then hand layers (`data/overlays/layout_hand.json` `model`, `gems_hand.json`, `tools/place_by_hand/house_waves.json`). Four spellings exist and none is authoritative (review); say which one your row uses.
4. Wall and tower runs of a place: a kit named in the hand row's `curtain` (`bake/sockets/curtain_walls.py`: grey-castle, numenorean-ashlar; model-process.md "Big places: build from parts"). Reuse a kit and its `buildings` before ordering models.
5. A special object or part: a `data/overlays/gems_hand.json` row (ADR 0088 parts; room-kinds.md part D); door leaves cut with `python3 tools/gem_leaves.py ROW_ID`, `tools/gem_spec.py check` at install.
6. A hand room, space or model by spec: copy a close `tools/place_by_hand/*.json`, then `tools/place_by_hand.py check`, `apply --dry-run`, `apply` (map-edits.md). Put "Undo: drop this line" in every `evidence`.
7. A spec `spaces` line edits only the keys it names and appends evidence (FIX.681, on main); `"replace": true` rewrites the whole record. An outdoor room is raised or lowered by land or `elevation`, never a storey (ADR 0018); since ADR 0203 outdoor up/down rooms that are truly stacked may sit on a storey, but hand specs do not rely on it until FEAT.445.
8. Entrances (a way in): five stages each seat a way-in model and the game falls back silently (a box house, a small closed rock); why and what to change: docs/current/room-kinds.md "Entrances: why placing a way in is hard". Until the one hand record exists, give each way in an explicit hand record naming model and side, read both rooms' words and the door name, and check it in the post-bake pictures (the coordinator's). The door side is the room's side, not the model's door point.
9. Generators and specs read ways IN, not ways out reversed (`tools/world_caves_spec.py` had that bug); check the direction on a room whose ways differ each way.
10. A hand model is judged on the whole room (sides, floor, look), not only the line it names. No kit walls on open land; houses are models on flat sockets (ADRs 0105, 0134).
11. Check: `tools/quick_gate.sh` once (plain, no `--auto`), then `tools/handover_check.sh`. Docs-only branches need no gate. Captures only as CAPTURES in `tools/machine.sh --show` allows. Before a hand-over of several branches, `tools/merge_survival.py`.
12. Update the catalogues you touched (indemma-manage-assets): the request row to placed, room-kinds.md, an ADR if the user decided something. Commit as lachupe@gmail.com with a `Changelog:` trailer directly above Co-Authored-By; never edit CHANGELOG.md.

**Textures (FEAT.148, PERF.47):** every picture a model brings imports VRAM-compressed with mipmaps, a normal map as a normal map, BC7 where `tools/texture_imports.py` names it (banners, foliage cards); lossless only under `assets/ui/` and a listed 2D folder, never a picture drawn in 3D (an orphan `<Model>_Image_N` beside a `.glb` counts as one): one a `.glb` or `.gltf` names (extracted or by uri), or one a material or shader in the 3D code loads; the few lossless exceptions are `KEPT_LOSSLESS`, each with its reason. After the import run `python3 tools/texture_imports.py check` (`fix` repairs the `.import` files); `tools/store.sh push` refuses a pack that breaks it.
