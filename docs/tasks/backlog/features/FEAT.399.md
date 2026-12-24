---
id: "FEAT.399"
kind: "feature"
status: "open"
priority: "P1"
area: "feature"
renamed_from: []
owner: "unassigned"
---

# FEAT.399 — Retire the Kenney and Quaternius kits: replace what the game still draws, delete the dead files
## Goal and scope

The user, 2026-11-28: "They do NOT look good in current game style ... We can likely retire the kits." Retire the Kenney and
Quaternius kits: give every piece the game still draws a model of our own (or the cave shell), then delete the kit folders.
The look rule (decisions, 2026-11-19: stylised, richly detailed, hand-painted, never Kenney or low-poly) applies to every
replacement; new models go through skill indemma-request-model (one row per thing, this ticket as the ticket).

### Measured use, 2026-11-28 (static, on 13e03a462; package s1128k was running, so no Godot census)
Method: decoded `data/world/side_pieces.bin` (818,291 records) against `cave_shell.bin` with the rule of
`SidePieces.shell_wall()`/`shell_gap()`; counted placed props in `data/overlays/props.json.gz` (30,556 props in 30,004 rooms) per
kind and resolved each kind's pool in `data/props/rules.json` to `NatureKit.PIECES`; grepped every model stem in src/, bake/,
tools/; replayed `CreatureCatalogue.pool_of`/`best_made`. `imported_pieces.json` points into no kit folder. Scratch (not kept):
the Orga reshape session's scratchpad `kits/`.

Already replaced (the earlier provenance-based list was wrong on these): trees (our Meshy trees at every tree choice since PERF.35;
Kenney trees only a fallback), bushes, side pieces (rock, stone, rubble, scree, thicket, log, fence, wall, ruin: `m1121_*`),
ferns, stumps, logs, mushrooms, flowers, palisades and fences, every animal and person archetype (Tripo/Meshy win every pool),
and the cave walls of the 3,846 shell rooms.

Still drawn, to replace (counts are baked records or placed props):
1. Worked-stone walls (dungeonkit): 25,188 records still drawn (3,452 in the world frame; local frames: Moria 2,009,
   Dungeons of Tharbad 1,325, Fornost 1,187, Weathertop 1,134, Catacombs 655, Old Castle 642, Tharbad 564), about 2,208 rooms the
   shell does not own; plus the door arch `gate` (329), the shared door leaf `gate-door.glb` (`CaveKit.LEAF_FILE`, every door),
   colonnade pillars, corners and floor rubble (room-built). Our Meshy wall kits (`assets/wallkits`) are the candidates.
2. Cave rooms outside the shell: cavekit 6,296 records still drawn (140 gates, 289 rock mouths), 730 tunnel/cavern rooms; moving
   them into the shell retires these.
3. Cave-mouth rock arch `gate-rock`: 610 records and the `archway` prop (891 props, 769 rooms).
4. Room-dressing rocks and grass at runtime (`terrain_dressing`, `ROCK_POOLS`, `UNDERGROWTH`): Kenney rocks, stones, outcrops,
   cobbles, slabs, tufts, reeds and the Quaternius Rock_Medium/pebbles, in about 20,000 open-sky rooms; no count (runtime);
   confirm with a Godot census.
5. About 25 props whose rule names a single Kenney piece: tent (84), bedroll (89), crate (163), bucket (50), planks/lumber (170),
   canoe (60), cart with the Quaternius horse (36), stall (44), target (26), fountain (97), anvil/hammer (86), pickaxe (57),
   stone pile, timbering, grindstone (9), windmill (2), watermill (8), flag (3), pennant (2), portcullis (8), ford stones (12),
   menhir/standing stones (133), ladder (162), reeds/lilies/springs (533). Our own tents, carts, fountains and crates exist and
   are not wired yet.
6. Pools where a kit piece is one pick among ours: chest (312, Quaternius Chest_Closed; FEAT.397 removes it), column (294),
   sarcophagus (65), altar (60), pottery (49), banners (116 with thrones), ruins (397), rubble (850), stone blocks (191).
7. Containers the game lists (`container_view.gd`): Quaternius chest open/closed, padlock, bag, backpack; Kenney barrel, crate,
   urn, coffin, cart.
8. Entrance miniatures (`portal_icon.gd`, `map_roof`, `town_model`): Kenney castle towers (round and the dark hexagonal one: the
   user, 2026-11-28: "Hexagonal tower is ugly"), hut and roof pieces; `hay_bale` in `town_kit.gd`.
9. Weapons: 7 Quaternius models are the only class model for slash, pierce, dagger, axe and missile weapons beyond the 12 named
   Meshy weapons (`data/weapons.json`); Kenney sword, spear and round shield (28) as props.
10. Five pinned notables (`notables.json`): Husky, Horse_White, Horse (also the wagon), Eagle (mother and great eagle),
    Spider (great spider).
11. Ships: Quaternius pirate-kit `Ship_Large`, `Ship_Small` (`ship_model.gd`: the white ships at the Grey Havens and Avallone,
    the fishing boat, the sunken ship). The user: the pack looks cartoonish.
12. Weather: 4 Kenney particle pictures (rain, snow, two bolts).
13. Item icons: 57 of 107 Quaternius icons referenced (35 by the HUD); our generated item pictures may cover them.
14. Animations: Quaternius UAL1/UAL2 drive every humanoid body. Keep unless the user says otherwise; it is the animation
    library, not a look.

Dead now (delete in one step, about 190 MB): `nature/quaternius-megakit` (68 models, 48 MB), `creatures_stock/quaternius-universal`
(33 MB), 70 of 72 pirate-kit models (21 MB), 5 UAL variants (UAL1/2_Standard, _RM, Mannequin_F; 31 MB), 15 unpinned Quaternius
creatures (50 MB), 31 cavekit and 13 dungeonkit files (7 MB), about 40 small nature files.

## Step A: dead files (measured 2026-12-01 on 1b5f2bb42)

Nothing deleted yet. Method: `tools/asset_census.py` (FEAT.440) over the whole library (the store's manifests; this
checkout is a release checkout), with `assets/cavekit`, `assets/dungeonkit` and `assets/weather` (git, not a store pack)
added as candidate folders; the asset list of release 962e5104b (2026-12-01; `drawn`/`may`/`named`, which carries
`side_pieces.bin` and the props overlay) as the prop resolver; then every candidate's stem grepped by hand, whole word
and as a quoted string, in src/, bake/, tools/, tests/, scenes/ and data/ (rules, catalogues, props, creature pools,
notables, weapons, icons, animations). Kit folders: every `data/asset-provenance.json` row by Kenney or Quaternius.
Scratch (re-makeable): `<storage>/feat399/` (census, `stepA_dead.json`, `stepA_table.py`).

Reasons: **U** unreferenced (no path, stem, piece name or format string reaches it from game code, reached data, the baked
world or a reached model's own references, and the hand grep finds nothing); **D** only a dead model's dependency (its
`.bin` or texture); **T** named only by the developer lineup `tools/bush_lineup.gd`; **L** listed-only: reached only by the
creature catalogue's folder scan (F7 Mob panel, creature gallery), no archetype pick, notable or pin; **G** a folder with
`.gdignore`, never imported by Godot (only `tools/animlab/lab_models.gd`, `tools/animation_inventory.gd` list it). Every
dead model's or picture's `.import` goes with it and is counted below; a folder's licence goes only with the whole folder.

**Totals: 776 files, 138.2 MB** (506 models, buffers, textures and materials, 263 `.import` sidecars, 7 licences, readmes and `.gdignore`).
In the release set today: the 8 L creatures with the Puglin textures (`data/release/creatures.txt`) and the 50 icons (`items.txt`); cavekit and
dungeonkit ship with git. Nothing dead in `assets/weather`, `nature/castle`, `nature/dungeon`, `nature/fantasytown`,
`nature/forest`, `nature/graveyard`, `nature/megakit-rocks`, `props/quaternius-items`, `props/quaternius-village`.

| Folder | Dead files | MB | Of the folder |
|---|---|---|---|
| `assets/nature/quaternius-megakit` (whole) | 158 | 49.79 | 158 files, 49.79 MB |
| `assets/creatures_stock/quaternius-universal` (whole) | 81 | 33.77 | 81, 33.77 |
| `assets/creatures/quaternius` | 25 | 22.02 | 63, 66.10 |
| `assets/props/quaternius-pirate-kit` | 280 | 20.95 | 290, 22.52 |
| `assets/cavekit` | 60 | 5.97 | 83, 6.31 |
| `assets/nature/megakit-bushes` | 22 | 2.81 | 30, 3.55 |
| `assets/animations/quaternius` | 2 | 1.44 | 6, 43.54 |
| `assets/dungeonkit` | 22 | 0.71 | 45, 1.38 |
| `assets/items/icons` | 100 | 0.57 | 215, 1.22 |
| `assets/nature/survival` | 10 | 0.09 | 63, 0.59 |
| `assets/nature/naturekit` | 12 | 0.04 | 155, 0.91 |
| `assets/weapons/quaternius` | 4 | 0.00 | 21, 0.37 |

The files (with `.import` where they have one):
- `nature/quaternius-megakit/` whole, G: 68 `.gltf` + 68 `.bin` + 20 textures, `License_Standard.txt`, `.gdignore`. Its
  used pieces were copied to `megakit-rocks/` and `megakit-bushes/`; nothing names this folder.
- `creatures_stock/quaternius-universal/` whole, G: 34 `.gltf` + 34 `.bin` + 9 textures (bodies and outfits), README,
  two licences, a readme. No body or outfit is a mob's.
- `creatures/quaternius/`, L: `animals-vol2/Cat.fbx`, `enemies/Frog.fbx`, `enemies/Rat.glb`, `enemies/Wasp.fbx`,
  `farm/Pig.glb`, `farm/Sheep.fbx` (with `farm/License.txt`: farm empties), `people/King.gltf`, `bestiary/Puglin.glb`
  (and D its four textures `Puglin_T_Puglin_{BaseColor_1,Emissive,Normal,ORM}.png`; the bestiary folder empties).
- `props/quaternius-pirate-kit/`, U (each `<name>.gltf` with D `<name>_Atlas_Pirate.png`), 70 models: Characters_{Anne,
  Captain_Barbarossa, Henry, Mako, Shark, Sharky, Skeleton, Skeleton_Headless, Tentacle}, Enemy_Tentacle,
  Environment_{Cliff1, Cliff2, Cliff3, Cliff4, Dock, Dock_Broken, Dock_Pole, House1, House2, House3, LargeBones,
  PalmTree_1, PalmTree_2, PalmTree_3, Rock_1, Rock_2, Rock_3, Rock_4, Rock_5, Sawmill, Skulls}, Prop_{Anchor, Barrel,
  Bomb, Bottle_1, Bottle_2, Bucket, Bucket_Fishes, Cannon, CannonBall, Chest_Closed, Chest_Gold, Coins, Fish_Mackerel,
  Fish_Tuna, GoldBag, Skull}, UI_{ChickenLeg, Gem_Blue, Gem_Green, Gem_Pink, Gold, Paper, Red_Dash, Red_X, Rocks, Swords,
  Wheat, Wood}, Weapon_{Axe, AxeRifle, Cutlass, Dagger, DoubleAxe, DoubleShotgun, Lute, Pistol, Rifle, Sword_1,
  Sword_2}. Kept: `Ship_Large`, `Ship_Small`, their textures and `Atlas_Pirate.png` (`ship_model.gd`).
- `cavekit/`, U, 30: corridor, corridor-corner, corridor-end, corridor-intersection, corridor-junction,
  corridor-transition, corridor-wide, corridor-wide-corner, corridor-wide-end, corridor-wide-intersection,
  corridor-wide-junction, gate-metal-bars, ladder (a `CaveKit.PIECES` entry no caller asks for), room-corner, room-large,
  room-large-variation, room-small, room-small-variation, room-wide, room-wide-variation, stairs, stairs-wide,
  template-corner, template-floor, template-floor-big, template-floor-detail-a, template-floor-layer,
  template-floor-layer-hole, template-wall-stairs, template-wall-top (`.glb` each).
- `dungeonkit/`, U, 11: gate-door-window, gate-metal-bars, stairs-wide, template-corner, template-floor,
  template-floor-big, template-floor-detail-a, template-floor-layer, template-floor-layer-hole, template-wall-stairs,
  template-wall-top (`.glb` each).
- `nature/megakit-bushes/`: T `Bush_Common`, `Fern_1`, `Plant_1`, `Plant_1_Big`, `Plant_7`, `Plant_7_Big` (`.gltf`, with
  D their `.bin`), D `Leaves.png`, `Leaves_TwistedTree_C.png`. Kept: `Bush_Common_Flowers` (NatureKit `bush_flowering`).
- `animations/quaternius/`, U: `Mannequin_F.glb` (a body, not a clip library).
- `items/icons/`, U, 50: Arrow_Golden, Axe_Double, Axe_Double_Golden, Axe_Small_Golden, Book2_Open, Book3_Closed,
  Book3_Open, Book4_Closed, Book4_Open, Bow_Golden, Chest_Ingots, Coin_Skull, Coin_Star, Crown2, Crystal1_Damaged,
  Crystal2_Damaged, Crystal3_Damaged, Crystal5_Damaged, Dagger_Golden, Dart_Golden, Gold_Ingots, Hammer_Double_Golden,
  Heart_Broken, Heart_Half, Key3, Key4, Mineral, Necklace2, Necklace3, Potion1_Empty, Potion2_Empty, Potion3_Empty,
  Potion4_Empty, Potion5_Empty, Potion6_Empty, Potion6_Filled, Potion7_Empty, Potion7_Filled, Potion8_Empty,
  Potion8_Filled, Potion9_Empty, Potion9_Filled, Potion10_Filled, Potion11_Empty, Potion11_Filled, Ring5, Ring7,
  Snowflake2, Snowflake3, Sword_Big_Golden (`.png` each).
- `nature/survival/`, U: grass-large, tree-autumn, tree-log, tree-log-small, tree-tall (`.glb`).
- `nature/naturekit/`, T: plant_bush, plant_bushDetailed, plant_bushLarge, plant_bushSmall, plant_bushTriangle; U:
  stump_round (`.glb`).
- `weapons/quaternius/`, U: DarkSteel.tres, DarkWood.tres, LightSteel.tres, LightWood.tres (no `.import`).

Kept: the UAL animations (item 14): `animations/quaternius/UAL1.glb`, `UAL2.glb` (`retargeted_body.gd`).

Used, not dead (the old list called them dead):
- `dungeonkit/stairs.glb`: `src/runtime/rooms/portal_icon.gd` `build_stair()` asks `CaveKit.mesh("stairs", "worked")`
  (the stair entrance miniature). The census misses it (a plain stem); a replacement is needed before it goes (item 8).
- `creatures/quaternius/animals/{Bull, Cow, Deer, Donkey, Fox, Stag, Wolf}.gltf` (about 22.6 MB): not drawn, but the
  clip donors of `tools/blender/tripo_quadruped_retarget.py --source` (skill indemma-rig-and-animate) and
  `tools/blender/smob_mithnaur_clips.py` (Bull, Stag, Wolf); `tests/combat_smoke.gd` loads `Wolf.gltf` by path and
  `tests/animation_smoke.gd` the Wolf (and Rat, skipped when absent). Tool inputs, like UAL; out of the release later,
  not out of the library, unless the user says otherwise.

Against the old "Dead now" (about 190 MB): now 138.2 MB. Same: the megakit (68 models), the universal bodies, 70 of 72
pirate models. Gone already: UAL1/2_Standard and _RM are no longer in the library (the animations pack holds UAL1, UAL2,
Mannequin_F), so only Mannequin_F is left of "5 UAL variants". Changed: of the 15 unpinned Quaternius creatures, the 7
animals are clip donors (above) and 8 bodies stay dead; cavekit 30 not 31, dungeonkit 11 not 13 (`stairs.glb` is used;
the old scratch was not kept, so the other difference is unnamed). New: 50 Quaternius icons and 4 weapon materials.
The "about 40 small nature files" are 25 now (13 models, 2 textures, their `.bin`). Deleting also touches:
`tools/bush_lineup.gd` (its Kenney and megakit rows), `tools/animlab/lab_models.gd` (`PIRATE_KIT`, the
`creatures_stock` root), the `data/release/` lines of the L creatures and the icons, and the provenance rows of the
emptied folders (megakit, universal bodies and outfits, farm animals, the bestiary).

## Step A done (2026-12-01, branch feat/retire-kits-399b)

The user, 2026-12-01, on the seven animals: "Ok, can you strip it down to just this piece? Well, may be that 7 animals kit
might be useful for animations", then "GO ahead". Recorded as ADR 0208.

- Deleted: the 776 files of "Step A: dead files" (138.16 MB): cavekit 60 files 5.97 MB and dungeonkit 22 files 0.71 MB
  (git); the rest from the store packs: quaternius-megakit 158 / 49.79 MB, creatures_stock quaternius-universal 81 / 33.77,
  creatures/quaternius 25 / 22.02, pirate kit 280 / 20.95, megakit-bushes 22 / 2.81, animations/quaternius 2 / 1.44,
  items/icons 100 / 0.57, survival 10 / 0.09, naturekit 12 / 0.04, weapons/quaternius 4 / 0.00. Their release lines
  (19 creatures, 50 icons) and provenance rows (farm, bestiary, universal bodies and outfits marked removed; the megakit
  row now imports its copies `assets/nature/megakit-*`; notes on the others) went with them; `CaveKit.PIECES` lost "ladder".
- keep/: nothing needed copying. The paid, closed Bestiary (Puglin.glb and its four textures) is byte-identical in
  `keep/asset-library/packs/quaternius/Bestiary - Dungeon Monsters Kit[Standard]/` (zip in `keep/asset-library/downloads/`);
  Mannequin_F.glb (the UAL "Pro" row) in `keep/quaternius/ual2-source/Female Mannequin/Unreal-Godot/`; the CC0 packs
  (megakit, universal bodies and outfits, pirate kit, farm, Easy Enemy, RPG items) in `keep/asset-library/packs/`.
- The donors: the retarget reads the source's skeleton, clips AND skinned mesh (`weight_centroids`: the skin weights pick
  the torso, neck and tail map; `mesh_points`: the lowest vertex gives the hip height), so the mesh stays. They had no
  textures; stripped = flat materials dropped and the base64 glTF packed as a binary GLB, the buffer byte for byte:
  22.65 MB (7 .gltf + .import) to 13.90 MB, at `assets/animations/quaternius-animals/<Name>.glb` with `.gdignore` and
  License.txt (animations pack, out of the release, out of the creature catalogue's folder scan). Both Blender tools and
  the rig skill point there; `tools/animation_inventory.gd` reads a `.gdignore` folder with GLTFDocument.
  Check: Tripo grey wolf (keep/tripo-studio/beasts-1) through `fbx_to_glb.py` and `tripo_quadruped_retarget.py --height
  0.9`, once from the old Wolf.gltf and once from the stripped Wolf.glb: the two output GLBs are byte-identical (12 clips
  Attack..Walk, the same frame ranges and keys; the reports differ only in the paths).
- Tests that named deleted or moved files now use kept bodies (the coordinator's decision for the rat, applied alike):
  animation_smoke's rat → the Easy Enemy spider (its clips bind by suffix, attack and death included); the wolf
  (animation, combat, weapons, zone models, figure pool, creatures smoke) → the Quaternius husky (same rig and 12 clips);
  the King (floor and skin binding checks) → the Modular Men Farmer (same 62 joints and clips); the sheep (sizing) →
  the eagle; weapons_smoke's library-rig body (the Puglin) is gone with nothing left on that rig; the animation lab no
  longer lists the pirate kit or creatures_stock. Tools: bush_lineup.gd (the Kenney "before" set and the dead MegaKit and
  missing "usn" rows), lab_models.gd, weapon_lineup.gd; creature_catalogue's Puglin look.
- The forbidding test: `tests/test_kit_folders_forbid.py` with `tests/kit_folders_allowlist.json` (50 files, 225 lines
  now; a file off the list or over its count fails; `--lower` writes lower counts, never higher).
- Checks: `tools/asset_census.py check` 0 problems; `bake/stale.py`: fresh (no bake: nothing deleted was loaded).
  `tools/store.sh check` is clean only after the Coordinator pushes the packs (the push was refused to the worker):
  `tools/store.sh push --only=animations,creatures,creatures_stock,items,nature,props,weapons` from this worktree (a
  library checkout), then commit `data/store.json` on this branch.
- Left: `creatures_stock` is a pack of one `.gdignore` (drop the pack later); `data/animations/inventory.json` and
  `skeletons.json` still list the deleted bodies' clips until `tools/animation_inventory.gd` runs again;
  `data/things/mob/*.json` keep `input.now` history naming the deleted bodies (records, not uses).

## Steps

A. Delete the dead files (with their provenance rows), and a test that forbids new references into the kit folders outside an
   allow list that only shrinks (principle 1, ratchet down). No bake for files nothing loads; check the bake's stale view.
B. Wire our own existing models where they exist (tents, carts, fountains, crates, coffins, altars, urns, pots, columns,
   banners): rules only, one package.
C. Request rows for the rest, by what the player sees most: worked-stone walls and the door leaf, room-dressing rocks and grass,
   the cave-mouth arch, the camp/town props, miniature towers and roofs, weapons, notables, ships, weather, icons.
D. Move the 730 non-shell cave rooms into the shell (FEAT.212 waves) instead of modelling cave walls.
E. When a folder has no reference left, delete it and its provenance.

## Acceptance

- No model from a Kenney or Quaternius folder is drawn (UAL animation excepted unless the user decides otherwise).
- The kit folders are gone; the forbidding test holds at 0.

## Validation

The counts above rerun on the final bake (side pieces, props, references, creature pools) plus a Godot census of room dressing;
quick_gate per branch; pictures per replaced kind.

## Decisions and evidence

- The user, 2026-11-28: "They do NOT look good in current game style"; "We can likely retire the kits"; "Hexagonal tower is ugly".
- Look rule 2026-11-19; reuse first (keep/meshy); request-model for every new model (ADR 0161).

## Order against the house kit (2026-12-17)

The user, 2026-12-17: "Possibly, align with the house kit topic? May be some of the tickets only make sense afterwards?"
Split by that: props and other non-building pieces (room dressing, nature pieces, weapons' materials) may go on now,
in parallel. The worked-stone walls, the door arch `gate` and the shared door leaf (item 1) wait for the house kit
(FEAT.633: walls and rings stage 10, dwarven stage 12), which replaces them.

## Handoff / resume

Updated: 2026-12-01
Commit: feat/retire-kits-399b
Implemented: step A (deletion, donors as clip sources, forbidding test; ADR 0208)
Validation: asset census check clean; retarget byte-identical; quick gate
Next action: Coordinator pushes the seven packs and commits data/store.json, then lands; then step B
Blockers / unverified: room-dressing counts need a Godot census; weapons' share per class not measured
- 2026-12-01 correction (landing gate, weapons_smoke): weapons/quaternius DarkSteel.tres, DarkWood.tres, LightSteel.tres
  and LightWood.tres are NOT dead: the kept Quaternius weapon models name them as external materials
  (`use_external/path` in Sword, Sword_big, Dagger, Axe_Double, Axe_small, Bow_Wooden, Hammer_Double .glb.import), a
  reference step A's search missed (it read res:// paths in code and data, not in .import subresources). Restored from
  the store's history (f15e2214^) and put on data/release/weapons.txt beside Steel.tres and White.tres, which were
  already there. Deleted therefore 772 files. Every other deleted path was checked for a res:// reference in the
  tree's .import, .gd, .tscn, .tres, .json, .cfg and .gdshader files: none left.

## Unstaged 2026-12-02 (FIX.791)

It sat at stage `shots` with no evidence a tool wrote (no `landed:` from a `Fixes:` trailer, no test proof, no pictures on record), so it went back to the pool (tools/unstage_sweeps.py).

- the stage note was: landed 2026-12-01; next: tools/verify_tickets.py capture --stage=shots, a verifier's verdicts, apply
- the branch field was: feat/retire-kits-399b
- staged by the old landing rule (an id in a commit message): a first candidate for the fingerprint check against the bake of its filing day (FIX.791 step 4)

## Performance and looks, the user 2026-12-24

The user, 2026-12-24: 'When replacing such models, keep performance in mind. We need LODs, we need looks'. Every replacement records triangles near and far, instances and draw calls before and after, and has working distance levels.

## Count of 2026-12-24

storage/topics/untextured-models-1224/census.md, last section first. Side trees and leaf crowns are textured models already. Dungeonkit walls no longer among the 45 most common stored wall pieces; cavekit about 39,000 stored, drawn share not measured again (6,296 on 2026-11-28).

## Note 2026-12-24

Cave walls: the user, 2026-12-24: 'Align with house kit session, this would be its next topic after all the cities'. Read as: House kit takes the old cavekit walls after its cities; first step is to count what is visible. Graphics does not start on it.

## Note 2026-12-24

House kit confirmed (board 49105e53f15c, 2026-12-24): the cave walls are its topic after the cities, not started; first step a count of what is visible, with distance levels and frame cost.
