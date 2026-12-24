---
id: "FEAT.676"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
verification: {"judgement": "kit_folders_allowlist lowered, asset_census 0 problems, and replaced ground dressing/props/weapons confirmed in-game"}
topic_plan: "self"
fast_check: "tests/test_kit_folders_forbid.py"
deep_check: "props_smoke, containers_smoke, weapons_smoke, side_draw_smoke"
implementers: ["agy-ea3b"]
---

# FEAT.676 — Retire remaining Kenney and Quaternius models: runtime ground dressing, weapons fallbacks, dead NatureKit pruning, and replacement list
## Goal and scope

Request: the user, 2026-12-19: "If you want to keep burning this down next, the biggest non-building code wins left are runtime ground dressing (swapping Kenney/Quaternius rocks/tufts/bushes to our own m1121_*/lcplants_* models) and pruning any other dead NatureKit.PIECES entries that Step B made unused. This sounds like a good idea. Can we have a clear ticket with models to replace list?"
Outcome: complete the remaining non-building Kenney and Quaternius retirements under FEAT.399 / FEAT.659, starting with Step B2 (wiring existing installed own models for runtime ground dressing, weapons class fallbacks, and remaining wireable props/containers, plus pruning dead `NatureKit.PIECES` entries and ratcheting `tests/kit_folders_allowlist.json` down), and maintain one authoritative list of every remaining Kenney/Quaternius model still shipped in `data/release/*.txt`.
Depends on: FEAT.399 (Step B landed in `feat/399-wire-own-props-1219` @ `402fbde7c6`, queued in `bake1219-1300`).
Constraints: ADR 0208 (`tests/test_kit_folders_forbid.py` ratchet only shrinks); ADR 0161 (new models requested through `indemma-request-model`, reuse existing models first); FEAT.399 house-kit split (worked-stone walls, `gate` arch, `gate-door.glb` and miniature buildings wait for FEAT.633); Quaternius UAL1/UAL2 animation libraries stay as clip donors.

Fact and owner: `kit_folders_allowlist` (`tests/test_kit_folders_forbid.py`), `prop.rules` (`data/props/rules.json`), `NatureKit.PIECES` (`src/shared/rooms/nature_kit.gd`), `data/weapons.json`.

## Models to replace (measured 2026-12-19 after FEAT.399 Step B)

Baseline after Step B (`feat/399-wire-own-props-1219` @ `402fbde7c6`): `tests/kit_folders_allowlist.json` holds **199 lines across 47 files** (`src/shared/rooms/nature_kit.gd` = 94).

### 1. Wire now — existing own models already installed (Step B2, code/data only)

1. **Runtime ground dressing** (`src/shared/rooms/nature_kit.gd`, `src/runtime/rooms/face_dressing.gd`, `room_bands.gd`, `band_growth.gd`, `dressed_mouth.gd`, `bank_mouth.gd`, `room_ways_builder.gd`, `src/runtime/ground/palette.gd`, `src/shared/rooms/terrain_placing.gd`):
   - **Rocks, boulders, outcrops, slabs, cobbles, scree** (`naturekit/rock_*`, `naturekit/stone_*`, `survival/rock-*`, `castle/rocks-*`, `forest/stones`, `megakit-rocks/Rock_Medium_1..3`, `megakit-rocks/Pebble_Round_1..5`, `Pebble_Square_1..6`) -> own `m1121_rock_*`, `m1121_stones`, `m1121_rock_slab`, `single_boulder_*`, `rustic_stones_heap_*`.
   - **Grass tufts, reeds, flowering bushes** (`naturekit/grass`, `grass_large`, `grass_leafsLarge`, `plant_flatTall`, `plant_flatShort`, `megakit-bushes/Bush_Common_Flowers`) -> own `rustic_*` / `towers_*` grass tufts, `lcplants_reed_clump_*`, `meshy-rustic` bushes.
2. **Remaining wireable props & containers** (coordinated with Model Generator session message `1e40fa8af60b`, notes `<storage>/readings/kenney-quaternius-replacements-1219.md`):
   - `pickaxe` (`survival/tool-pickaxe.glb`) -> `single_pickaxe_stone` / dwarven pickaxe.
   - `timbering` (`dungeon/wood-support.glb`) -> `trw_timber_supports`.
   - `Chest_Closed` (`quaternius-items/Chest_Closed.fbx` in `container_view.gd` and `nature_kit.gd` `chest`) -> `meshy-chests-1128` `Chest_Wooden`.
   - `tree_broadleaf` fallback (`naturekit/tree_oak.glb` and remaining `tree_*` fallbacks in `nature_kit.gd` / `far_tree.gd`) -> installed Meshy tree models.
3. **Weapons class fallbacks** (`data/weapons.json`, 7 Quaternius models + 6 `.tres` materials in `data/release/weapons.txt`):
   - `Sword.glb` -> `Steel_Longsword` / `Backsword`
   - `Sword_big.glb` -> `Curl_Guard_Greatsword`
   - `Dagger.glb` -> `Steel_Dagger`
   - `Axe_Double.glb` -> `Runed_Double_Axe`
   - `Hammer_Double.glb` -> `Spiked_Warhammer` / `Heavy_Warhammer`
   - `Bow_Wooden.glb` -> `Recurve_Bow`
   - `Axe_small.glb` -> waits on new hand-axe model (Step C below).
4. **Dead `NatureKit.PIECES` entries to prune immediately** (0 references in `src/`, `data/`, `bake/` after Step B — 15 entries today, plus any freed by items 1–3 above):
   - `outcrop_small` (`castle/rocks-small.glb`)
   - `outcrop_e` (`naturekit/rock_tallE.glb`)
   - `rocks_low` (`forest/rocks-low.glb`)
   - `pebble_i` (`megakit-rocks/Pebble_Square_4.gltf`)
   - `pebble_k` (`megakit-rocks/Pebble_Square_6.gltf`)
   - `shield_round` (`dungeon/shield-round.glb`)
   - `banner_long` (`castle/flag-banner-long.glb`)
   - `stone_pile` (`survival/resource-stone-large.glb`)
   - `bridge_wood` (`naturekit/bridge_wood.glb`)
   - `bridge_stone` (`naturekit/bridge_stone.glb`)
   - `gravestone_round` (`graveyard/gravestone-round.glb`)
   - `gravestone_cross` (`graveyard/gravestone-cross.glb`)
   - `gravestone_wide` (`graveyard/gravestone-wide.glb`)
   - `iron_fence` (`graveyard/iron-fence.glb`)
   - `crypt_door` (`graveyard/crypt-door.glb`)

### 2. New models needed (Step C — owned by Model Generator session)

- **Props (`data/props/rules.json`)**: `bedroll` (`survival/bedroll.glb`), `bucket` (`survival/bucket.glb`), `corn` (crops), `fountain_basin` (Ulmo memorial, `fantasytown/fountain-round-detail.glb`), `horse_still` (`quaternius/animals/Horse.gltf`), `lily_large` / `lily_small` (`naturekit/lily_*.glb`), `waterwheel` (`fantasytown/watermill.glb`), `windmill_sails` (`fantasytown/windmill.glb`), mannish tent.
- **Containers (`src/runtime/features/container_view.gd`, `data/release/props.txt`)**: `Chest_Open.fbx`, `Padlock.fbx`, `Bag.fbx`, `Backpack.fbx`.
- **Ships (`src/runtime/rooms/ship_model.gd`, `data/release/props.txt`)**: `Ship_Large.gltf`, `Ship_Small.gltf` (White Ship / fishing boat).
- **Weapons (`data/weapons.json`)**: `Axe_small.glb` (hand axe), scimitar.
- **Architecture piece**: `quaternius-village/Round_Window.glb` (`src/runtime/rooms/smial.gd`).
- **Creatures & humanoid bodies (`data/release/creatures.txt`, tracked in FEAT.661 / FEAT.662)**:
  - Animals/enemies (5): `Eagle.fbx`, `Horse.gltf`, `Horse_White.gltf`, `Husky.gltf`, `Spider.glb`.
  - Humanoids (5): `Farmer.glb`, `Medieval_Woman.gltf`, `Traveller_Female.glb`, `Traveller_Male.glb`, `Witch.glb`.
- **Weather & HUD icons**:
  - 4 Kenney weather particle textures (`src/runtime/render/weather_view.gd`: rain, snow, two bolts).
  - Quaternius item icons (`src/runtime/data/item_classifier.gd`, `data/items/categories.json`, `src/runtime/hud/character_effects.gd`, `src/runtime/bodies/ground_items_view.gd`).

### 3. Held for House kit (Goal 9 / FEAT.633)

- `assets/dungeonkit` and `assets/cavekit`: worked-stone walls, `gate` arch, shared `gate-door.glb` leaf, `cave_overhang` (`gate-overhang.glb`), non-shell cave rooms, `data/props/bridges.json`, `data/props/wall_kits.json`.
- Miniature buildings in `src/runtime/rooms/portal_icon.gd` and `town_model.gd`: `castle/tower-*`, `castle/tower-hexagon-*`, `fantasytown/wall-wood*` / huts / roofs.

### 4. Kept by design

- `assets/animations/quaternius/UAL1.glb` and `UAL2.glb` (`data/release/animations.txt`, humanoid clip donors, not a visual look).

## Acceptance

- Every item in Section 1 (Step B2: runtime ground dressing, wireable props/containers, weapons class fallbacks, dead `NatureKit.PIECES` entries) is swapped to installed own models or deleted, and `tests/kit_folders_allowlist.json` is ratcheted down accordingly.
- `python3 tools/asset_census.py check` reports 0 problems and `tests/test_kit_folders_forbid.py` passes with lower allowlist counts.
- Any newly unreferenced kit files in `data/release/*.txt` are removed in step with Step E / FEAT.399.
- Visual verification pictures confirm outdoor ground dressing (rocks, tufts, reeds, bushes) and replaced props/weapons look right in-game.

## Validation

- Fast Python checks: `tests/test_kit_folders_forbid.py`, `tests/test_asset_census.py`, `tests/test_asset_list.py`, `tests/test_props_bake.py`.
- Godot smokes: `props_smoke`, `containers_smoke`, `weapons_smoke`, `meshy_looks_smoke`, `side_draw_smoke`, `architecture_smoke`.
- Visual verification after the package bake on outdoor dressing and replaced prop/weapon rooms.

## Decisions and evidence

- User request 2026-12-19: prioritize runtime ground dressing (`m1121_*` / `lcplants_*`) and pruning dead `NatureKit.PIECES` entries with a clear models-to-replace list.
- Coordinated split with Model Generator session (`1e40fa8af60b`, 2026-12-19): this ticket / Step B2 wires existing own models; Model Generator session creates the Step C new models (`<storage>/readings/kenney-quaternius-replacements-1219.md`).

## Handoff / resume

Updated: 2026-12-20 03:35 CET (agy-ea3b, clean handover)
Commit: Section 1 (Step B2) landed on `origin/main` in `d00fcdb9de` (`bake1219night-r3`, branch `feat/676-retire-ground-dressing-weapons-1219` @ `8af80aad9d`; worktree removed)
Implemented: Section 1 (Step B2) — replaced 44 runtime ground-dressing models + `pickaxe`, `timbering`, `Chest_Closed` via `data/props/rules.json:model_set.replaced` and `container_view.gd`, replaced 6 of 7 Quaternius weapons class fallbacks in `data/weapons.json`, pruned 73 legacy `NatureKit.PIECES` entries, and ratcheted `tests/kit_folders_allowlist.json` down 199 -> 128 (-71 lines).
Validation: `quick_gate.sh --landing` PASSED (8/8 Godot smokes + 500/500 Python modules) + `bake1219night-r3` release bake & landing gate PASSED; `asset_census.py check` 20604 files 0 problems; report `060f99b865e6`.
Next action: Section 2 (Step C new models, coordinated with Model Generator session) and Section 3 (House kit, Goal 9), plus post-bake visual verification of outdoor ground dressing and replaced props/weapons.
Blockers / unverified: awaits post-bake visual verification and Step C new models.

## Performance and looks, the user 2026-12-24

The user, 2026-12-24: 'When replacing such models, keep performance in mind. We need LODs, we need looks'. Every replacement records triangles near and far, instances and draw calls before and after, and has working distance levels.
