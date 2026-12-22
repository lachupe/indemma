---
name: indemma-manage-assets
disable-model-invocation: true
description: >-
  Keep Indemma's asset catalogues true: which models exist, are wanted, are placed where, and which are drawn nowhere.
  Use when a model, piece, wall kit, rule or hand key is added, changed, reserved, retired or renamed (after skill indemma-request-model's reuse search); when asked "what is unplaced", "why does this model not show", "is X in the release", "what does the release
  hold", "keep X for Y", "the gate says a used file is not in the release set", or to audit or update room-kinds.md,
  model-requests.md, the release set (data/release/), the asset list, things records or the catalogue index.
---

# Manage assets

Runs: this session for lookups; an Opus subsession for a catalogue update ([agent workflow, "Fresh agents and models"](../../../docs/agent-workflow.md#fresh-agents-and-models)).

Request row: docs/model-requests.md is the one wish list; each model skill moves its row at its step (indemma-request-model lists the order); check a status against the code before trusting it.

The index of every list and who writes it: docs/current/assets-and-models.md, "Catalogues". Facts are spread over several files and their statuses drift (review: docs/tasks/review/asset-management-2026-11-28.md); where two disagree, the baked world (`data/world/edges.json.gz` `models`, `mouth_seats.json`) is what the player sees.

1. Work in a worktree branch. A text-only branch (`*.md`, docs, catalogues of prose) lands without a gate (ADR 0057); any change to `tools/`, `tests/` or `data/` (e.g. `tools/asset_names.py`) takes the hand-over gate ([indemma-gate-and-hand-over](../../landing/indemma-gate-and-hand-over/SKILL.md)). Neither needs a bake of yours. The coordinator lands and bakes; hand over as "PLEASE LAND branch @ SHA". No `preview_bake.sh`.
2. Find before you ask for a model (the user's rule: reuse `keep/meshy` first): `python3 tools/assets.py find WORDS`
   (installed pieces through `tools/asset_find.py`, `--culture`, `--deep`, `--sheet`; the library's files, released or
   not, with reservations; thing records; request rows; `keep/meshy` jobs). Deeper: `python3 tools/things.py show ID`,
   `data/props/meshy_kits/*.json`, `docs/current/room-kinds.md` part C.
3. Which kind of room draws what, and what is open: docs/current/room-kinds.md. When a rule, model or hand key for a kind is added or retired, update its row (part B, C or D) in the same branch; `tools/room_kinds_census.py` gives the name counts.
4. Wishes: docs/model-requests.md is the one place a wish becomes a row; set the status the process names (model-process.md "The steps and statuses"). A status is not "placed" until a rule or hand line names the piece.
5. Use counts: the asset list, generated after each release bake by `tools/land.sh` (never by hand, ADR 0161): `python3 tools/asset_list.py unused` (built, not used, by kit), `piece NAME` (its rooms and placers), `room ID` (what a room draws). `drawn` is certain, `may` one of several the game picks by hash; `named` is placed by code no bake output records. To list a tree that has not been released, `tools/asset_list.py build --world=DIR --out=DIR` (pure Python, seconds). `tools/model_usage.gd` (Godot, about 25 minutes) stays for the exact per-mesh count only when a question needs it.
6. Records: `tools/things.py check`; `tools/store.sh check` for packs; `tools/meshy_kit/stamp_sources.py` for kit sources.
7. Names: a hand row or rule names the piece key; check that a name you add resolves to a key in `imported_pieces.json` (`python3 tools/asset_names.py` reports every name that resolves to nothing; report-only until the user decides on ceilings).
8. "Installed but placed by nothing" (room-kinds.md C.2 tally; 14-day rule in model-process.md): place it (indemma-place-assets), mark it superseded, or reject it; ask the user before retiring anything. Retiring never touches the raw source in `keep/`.
9. Never delete anything in `keep/`; `keep/meshy` is the paid, unremakeable source. Never write a machine path into a catalogue (`tools/store_paths.py`, AGENTS.md principle 7).
10. Do not add a second list, a count ceiling for undrawn pieces or a check on map state (AGENTS.md principle 2). New findings become tickets (`tools/task_index.py`).
11. A user decision on how assets are built or judged gets an ADR on `ledger` at once, never on the branch (ADR 0400; AGENTS.md "Start" step 3).

## The release and the library (FEAT.440, ADR 0196, ADR 0197)

The library is the store's packs (everything installed); the release set `data/release/<pack>.txt` is what a release
holds, per FILE (one used model of a third-party kit ships with its textures, `.import` and licence, not the kit). The
user's own generated models stay released even before anything draws them; third-party leftovers, developer data and
the area music are library only (the user, 2026-11-30). Where things live: docs/current/asset-stores.md.

The commands (which checkout, into the release, the closure check, reserve, retire, what the release holds):
docs/manual/store-and-machine.md "The library and the release set". Commit `data/release/` on the same branch as the change
that uses it; ask the user before retiring anything, one list at a time.

## Textures

(FEAT.148, PERF.47) Every picture a model brings imports VRAM-compressed with mipmaps, a normal map as a normal map, BC7 where `tools/texture_imports.py` names it (banners, foliage cards); lossless only under `assets/ui/` and a listed 2D folder, never a picture drawn in 3D (an orphan `<Model>_Image_N` beside a `.glb` counts as one): one a `.glb` or `.gltf` names (extracted or by uri), or one a material or shader in the 3D code loads; the few lossless exceptions are `KEPT_LOSSLESS`, each with its reason. After the import run `python3 tools/texture_imports.py check` (`fix` repairs the `.import` files); `tools/store.sh push` refuses a pack that breaks it.
