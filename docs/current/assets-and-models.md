---
status: current
checked: 2026-12-21
---
# Assets and models

Where Indemma's art comes from and how it reaches the game: the third-party packs and their provenance, the store
packs kept outside git, the semantic kits room code asks, model sizes, bodies and weapons, and the pipelines that
make new models (Meshy, Tripo, the picture library, Meshy kits) with the things database that records them.

## File map

| Path | Role |
|---|---|
| `data/asset-provenance.json` | Every third-party or generated pack: source, licence, what was imported, file hashes |
| `data/store.json`, `tools/store.sh`, `tools/store_check.py` | The store's record and the one command that keeps a machine in step with it |
| `tools/store_paths.py` | Where the store, its job folders, downloads and the map are on this machine; the path records |
| `tools/worktree_setup.sh` | Readies a worktree: import cache, `store.sh pull --local` (the town pack included), native libraries |
| `tools/install-town-pack.sh` | The town pack's new downloads into the store's emaceart pack |
| `src/runtime/rooms/cave_kit.gd`, `src/shared/rooms/nature_kit.gd`, `src/runtime/rooms/town_kit.gd` | Semantic pieces: room code asks for a wall or a conifer, never a file |
| `tools/found_gd/rooms/wall_kit_rule.gd` | Wall kits: who built a room's walls and which kit's pieces stand in |
| `data/props/imported_pieces.json` | Pieces installed from Meshy kits, read beside `NatureKit.PIECES` |
| `src/runtime/data/creature_catalogue.gd`, `data/creature_catalogue.json` | Name words → archetype → models found under `assets/creatures` |
| `src/runtime/bodies/body_model.gd`, `src/runtime/render/model_textures.gd` | A body loaded, sized and dressed; the low-texture variant |
| `src/runtime/features/notable_mobs.gd`, `data/mobs/notables.json` | Hand-curated looks of named NPCs and keepers |
| `data/mobs/made_for.json`, `src/runtime/data/made_for.gd`, `tools/made_for.py` | Which model was made for which mob or notable: drawn for it before anything else (ADR 0254) |
| `data/mobs/mobs.json`, `src/runtime/session/mob_database.gd` | The mob database; the client's own parts, the hand's look (and model, for a mob nothing binds) among them |
| `src/runtime/bodies/weapon_props.gd`, `src/runtime/data/weapon_kinds.gd`, `data/weapons.json` | Weapons, shields and held things in a figure's hands |
| `tools/meshy/meshy.py`, `prompt.py`, `family.json`, `zones.json` | Meshy's API; prompt making; the house style's one source |
| `tools/meshy/cut_sheet.py`, `texture_variants.py`, `character_tiers.py` | Pieces cut from a kit-sheet picture; texture tiers; character bodies' 1K/2K/4K tiers (FEAT.102) |
| `tools/meshy/shared_plaster.py` | A plain wall panel given the plaster of its kit's windowed panel (UVs of the large faces and the picture only) |
| `tools/meshy_kit/split.py`, `install.py`, `stamp_sources.py`, `drop_floaters.py`, `preview.sh` | A Meshy kit split, installed, its sources stamped, strays dropped, previewed |
| `tools/meshy_kit/picture_normals.py` | A normal map read from a model's own picture, for a source that has none; the catalogue asks for it with `picture_normals` |
| `data/props/meshy_kits/*.json` | Kit catalogues: what each split item is and which prop kinds draw it |
| `tools/tripo/tripo.py` | Tripo3D's API: pictures (`image`, `views`), models, rigs |
| `tools/images/img.py`, `tools/images/bulk_images.py`, `data/images/library.json` | The picture library; pictures in bulk from Codex or the ChatGPT app; the committed index |
| `tools/things.py`, `tools/thingsdb/core.py`, `data/things/<family>/*.json` | The things database |
| `docs/model-requests.md` | The one request file for every wanted model (place, ticket and session, importance, status, prompt, triangle class) |
| `tools/blender/*.py` | Headless Blender steps: `meshy_finish.py`, `fit_box.py`, `normalise_weapon.py`, rig and clip makers |
| `skills/models/indemma-import-meshy-kit/SKILL.md` | The agent's checklist for importing a kit |

## Catalogues

Every list that names a model, a piece, a picture or a kind of room, and what it answers. The proposal to give each question one
source and a failing check: [asset management review](../tasks/review/asset-management-2026-11-28.md) (2026-11-28, waiting on the
user). Until then, where two lists disagree, the baked world (`data/world/edges.json.gz` `models`, `mouth_seats.json`) is what
the player sees.

Project skills for working with them (`skills/models/`, linked at `.claude/skills/` and for Codex at `.agents/skills/`): `request-model` (the request list), `picture-batches`, `create-models`, `fix-models`, `tripo-bodies`, `rig-and-animate`, `manage-assets`, `place-assets`, `import-meshy-kit`; where a new file goes: `where-files-go`.

| Question | Catalogue | Written by |
|---|---|---|
| Kinds of special rooms: how each is recognised and drawn, its models, tickets | [room-kinds.md](room-kinds.md), counts from `tools/room_kinds_census.py` | hand, the session that adds a rule |
| Which models are wanted, their state | [docs/model-requests.md](../model-requests.md) (the one place a model wish becomes a row) | hand |
| Which installed model is drawn where, and which nowhere | the asset list: `tools/asset_list.py unused`, `piece NAME`, `room ID` (`<storage>/asset-list/latest.json.gz`) | generated by `tools/land.sh` after each release bake (ADR 0161) |
| One thing's history: brief, prompt, pictures, Meshy jobs, installed model | `data/things/<family>/<slug>.json` (`tools/things.py`) | the model maker |
| What was ever generated, what each one shows, its state (used, installed, kept, earlier take, rejected, deleted, picture only, unrecorded) | `tools/assets.py made [WORDS] [--state S] [--tool T] [--sheet OUT.jpg] [--json]`, worked out (ADR 0540) | the tool |
| Every model file the game draws and what draws it (a table that only lists models is no use) | `tools/assets.py used [WORDS] [--list] [--json]` | the tool |
| Is there already a model of X | `tools/assets.py find WORDS [--sheet OUT.jpg]` | the tool |
| Installed pieces: piece key -> glb, size, kit | `data/props/imported_pieces.json`, `data/props/meshy_kits/<kit>.json` | `tools/meshy_kit/install.py` |
| Which model stands in a room (hand) | `data/overlays/layout_hand.json` (`model`), `data/overlays/gems_hand.json` (special objects), `tools/place_by_hand/house_waves.json` (house pads) | hand, through specs |
| Which model a rule picks | `data/props/rules.json`, `data/props/registry.json`; code tables (`bake/planes/building_fronts.py`, `bake/planes/mouth_choice.py`, `NatureKit.PIECES`) | hand |
| Entrance and door models | `data/props/mouth_frames.json`, `free_mouths.json`, `hobbit_holes.json`, `data/door_models.json` | hand |
| Model looks and families for prompts | `tools/meshy/family.json` | hand |
| Pictures | `data/images/library.json` (`tools/images/img.py`) | the tool |
| Creatures and mobs | `data/creature_catalogue.json`, `data/mobs/zone_models.json`, `data/mobs/notables.json` | hand |
| Licences and sources | `data/asset-provenance.json` | install, hand |
| Store packs | `data/store.json` (`tools/store.sh check`) | `tools/store.sh push` |
| Raw Meshy and Tripo jobs (about 780 folders; reuse these first, never delete) | `keep/meshy/`, `keep/tripo/` beside the checkout | the model maker |
| Which model names resolve to nothing (report only) | `tools/asset_names.py`: hand layers, rules and room-kinds names against pieces and things; no ceilings yet | the tool |
| Why a hand-chosen model or an entrance does not appear (2026-11-28 evidence) | `<storage>/blocks-1128/MAPEDIT229-fable.md`, `ENTRANCES-why.md` | the coordinator |

## A model on a room's own floor

A `socket: floor` row of `data/overlays/gems_hand.json` stands one model on one room's floor, at `at` [east, north]
units from the room's middle, in any room of the map, a cave's or an instance's at any depth: the game stands it in that
room's frame, so no height is the bake's. `bake/sockets/socket_bed.py` `floor_row()` writes it into `sockets.floor` of
`surface.json`, or faults it with the room: R7 it names exactly one room, `on`, on the map, and it names a piece with a
gem block, or no piece and a size; R2 the model lies inside its room's cell; R5 each compass way out of the room meets a
door of the model or keeps its line clear of it (a hidden way needs neither). A model wholly to one side of the room's
middle is met on its near face: a door facing back along the way counts there. `is_way` says the model is itself the
room's way up or down, so the game draws only the way's arrow.

A row with `over`, a list of rooms, may reach out of its cell: R2 then asks that every cell it reaches is one of those
rooms'. In its own room and in those, the crowd's places and the player's spot keep clear of the model's footprint, at
any height: the piece's `gem.solid` boxes, else its size. A keeper's own spot is not tested. Only its own room draws it,
and walks still cross it.

A model that also reaches cells where the map has no room, such as an arch over a chasm, names each of them in `past`, a
list of [east, north] steps from its own room's cell: `"past": [[0, 1], [0, -1]]`. It goes only with `over`. R2 refuses
a reached cell that neither list names, a `past` cell that holds a room of the same storey or that the model does not
reach, and a model with `past` that does not reach its own room's cell. A cell is one step of the map's own grid, 16
units, whatever size or place the layout gives the rooms: look at the laid rooms as well.

A row with `floor_of`, a list of rooms, says the model is the whole floor of each of them: a stair's landing, a crossing
of stone. The game lays no floor of its own there, strews nothing and makes up no furniture; only props the hand stands
remain. Name a room only where the model covers all a body may walk on; nothing measures that. In a room that is a bridge
it replaces the props, while the bed far under the crossing (water, lava, a dark drop) stays, so take the old bridge's
reading out in the same change. A room whose floor the cave's rock draws or whose ground the land draws stops the
bake. A model that fails its fit is not drawn and its rooms keep their floors.

## Where the files live

- **In git**: `assets/cavekit` (Kenney's Modular Cave Kit, GLB only), `assets/dungeonkit` (worked stone, the same
  pieces and sizes), `assets/ui`, `assets/weather` (Kenney Particle Pack sprites), `assets/doors`,
  `assets/elven_floors`, `assets/boot`, `assets/figures` (skins painted for one figure).
- **Store packs**: `assets/items`, `assets/animations`, `assets/creatures`,
  `assets/creatures_stock`, `assets/murals`, `assets/nature`, `assets/props`, `assets/texture_variants`,
  `assets/town`, `assets/wallkits`, `assets/weapons`, and the world pack in `data/world` (`store_check.PACKS`).
  Gitignored; each folder moves to the store whole with its `.import` and `.uid` files. `data/store.json` "packs"
  names the version a commit uses; `tools/store.sh pull` puts it in place, `push` sends a changed pack and rewrites
  `data/store.json`, which is then committed. Nothing of a pack is `git add`ed.
- **Installed by script**: the EmacEArt town pack (`assets/emaceart`, licence forbids redistribution).
- **Paid job folders and pictures**: not in git and not in the store: where each lives is the [catalogue index](#catalogues) (raw Meshy and Tripo jobs, pictures), and `tools/store_paths.py meshy|tripo|images` prints the folder on this machine.

Every place assets live, and the library / release split (ADR 0193): [asset stores](asset-stores.md). The store, the packs, worktrees and the installers step by step: [setup.md](../setup.md), "Packs kept out of git",
"The shared store" and "The packs". A tool that rewrites a pack file in a worktree writes a new file and renames it
over the old one: worktree files of 64 KB and more are hard links to the main checkout's.

### Path records

Data in git never names a machine. A file in a store is named by a record (`tools/store_paths.py`):
`{"path": <relative to the store>, "name", "md5", "time", "bytes"}`, the last three written by
`tools/meshy_kit/stamp_sources.py` where the file is, absent (never empty) elsewhere. `store_paths.PATH_KEYS` lists
the keys read as paths. Overrides: `MESHY_STORE`, `IMAGES_STORE`, `TRIPO_STORE`, `MANUAL_DOWNLOADS`, `MUME_STORAGE`,
`MUME_STORE_REPO`; the paid stores resolve under `keep/` beside the checkouts (2026-10-29), not the store checkout (the [catalogue index](#catalogues) names each). `store_paths.py downloads` is where the user drops raw downloads.

## Provenance

`data/asset-provenance.json` (`schema` 1) holds one row per pack in `packs`: `id`, `name`, `author`, `url`,
`license`, `attribution_required`, `imported` (the folder), `imported_formats`, `added`, `notes`, and for generated
or installed packs `files` (each file with size and sha256 of the committed or packed file). `_staged` names
downloads not yet vendored. A pack gains a row before anything of it is committed or packed;
`tools/meshy_kit/install.py` writes the rows of a kit under the catalogue's `provenance` id. Kenney packs are CC0;
OpenMoji is CC BY-SA 4.0 (share-alike, attribution); Quaternius packs CC0; the rows say each pack's terms.

## Semantic kits

Room code never names a model file. It asks a kit for a semantic piece and the kit decides which mesh answers, so
replacing a pack is a change in one place:
- `CaveKit` (`src/runtime/rooms/cave_kit.gd`): walls, corners, gates from `assets/cavekit` and `assets/dungeonkit`; a room's
  `masonry` picks the family. Pieces are open-topped and tinted towards the room's ground colour.
- `NatureKit` (`src/shared/rooms/nature_kit.gd`): `PIECES` maps a name (`tree_conifer`, `boulder`, `stump`) to pack, file
  and native width and height; `ROOT` is `res://assets/nature/<pack>/<file>.glb`. Each pack keeps its own folder
  because each ships its own colour map. `entry_of()` reads `data/props/imported_pieces.json` beside `PIECES`
  (`PIECES` wins a clash). The rustic bushes, tussocks, large tufts and thickets are drawn in code with three levels
  (`FieldFoliage`); `reduced` entries and Barrier detail Light start at the middle one (FEAT.113). They change at
  `NatureMeshes.BUSH_PIXELS` or `BUSH_PIXELS_FROM_MIDDLE`, by the same `lod_keys()` as authored levels (FIX.1500).
  That holds where the batch tells Godot how much its plants are enlarged (`DrawReach.levels()`, `far()`): a room's own plants, its
  barriers and sides, the forest between rooms, and single props. The ground cover, the bands along the ways, the marks and the
  surround's tufts do not, and change far too early on every preset (FIX.1502).
- **Plants with authored levels** (a row's `lod`, the levels from near to far): install them with
  `python3 tools/plant_levels.py FULL.glb LEVEL1.glb LEVEL2.glb --to=assets/props/<kit>/<Name>`, never by copying the files.
  A tree's levels are made with the call in its kit row (`lod_made_with`), which takes `--input FULL.glb --output-stem STEM` besides.
  The game draws all levels with the full model's materials, so the tool puts a far card's picture on the full model's sheet,
  gives each level the full model's material names and moves the two sides of a card apart (FIX.1395). A level takes over when the
  plant, at its model's size, is `NatureMeshes.LEVEL_PIXELS` on the screen, measured on its height, or on its longest side
  where it lies flat (`NatureMeshes.level_size()`), on every preset: `lod_keys()` counts in the preset's
  own level-of-detail threshold (`DrawReach.lod_pixels()`, 6 px on Minimum and Laptop, 1 px on the others). That holds inside the
  room window; in the ring outside it `DrawReach.far_bias()` lets a level in earlier (4 times the size on Laptop, twice on Balanced). An instance scaled down
  counts at its model's size, so a tree at a third of it changes at a third of that height. With Trees on Light a piece with all its
  level files is drawn from its middle level on (then `PIXELS_FROM_MIDDLE`), a tree fitted to the height of its stand-in in
  `model_set.light_of`, which the baked places are made for (`NatureMeshes.light_from_own_levels()`, FEAT.728). A piece without
  levels, or with a level file missing, is its stand-in; a shrub has none and stays its full model then. Ask
  `NatureMeshes.drawn_radius_of()` how wide a piece is drawn. The game adds nothing behind the authored levels, so the last one
  must be light (at most 300 triangles) and show the whole plant, gaps included: many small single-sheet cards, each drawn from
  the leaves it stands for and facing as they do, as for the four Tevy shrubs (FIX.1413). A few big crossed cards show dark
  lines where they meet and a spike when seen edge-on. Look at them as the game builds them:
  `tools/bush_lineup.gd --levels=PIECE,...`, never at the raw files.
  `tools/blender/tree_levels.py` makes the levels of a tree whose crown is separate leaf plates (the broad oak, FEAT.321) from
  the tree's own plates, wood and sheet; `tools/blender/tree_reduced_levels.py` those of a tree whose wood is more than a
  straight trunk (conifers, willow, yew, dead trees). Keep the last level at 300 triangles or fewer (`tests/far_levels_smoke.gd`).
  A level whose solid parts are one-sided is refused: the game leaves out the back faces of every material but a cut-out one.
- A plant whose row in `data/props/imported_pieces.json` has `drawn` stands that high in metres wherever a prop rule or the
  ground cover draws it (`NatureKit.drawn_height()`), whatever the rule's `height` and `widest` say.
- A cover kind in `data/render/piece_kinds.json` states `kind_budgets`, how many model budgets it holds whatever models it
  lists, and `reduced` where its models start at their first lighter level in the cover.
- `TownKit` (`src/runtime/rooms/town_kit.gd`): the town pack's pieces where it is installed, dressed stone where not.
- `WallKitRule` (`tools/found_gd/rooms/wall_kit_rule.gd`): `KITS` under `assets/wallkits/<dir>/` (dwarven, dwarven_defiled,
  elven, elven_house, hewn, low_walls, mannish, numenorean, orcish, timber), each standing in for one `CaveRule` family and
  falling back to it piece by piece; `kit_for()` picks from the room's culture and state. Kit pieces are Meshy or
  Tripo models fitted onto the dungeon kit's boxes (`tools/blender/fit_box.py`, per axis); a kit may hang its own
  door leaf (`own_leaf`, `bake/room_rules/wall_kits.py` `leaf_of()`).

## Model sizes

One unit is one metre: a cell is 16 across (`Grid.SIZE`) and a Man stands 1.7 (`EntityView.HEIGHT`). Archetype
heights are in `data/creature_catalogue.json` (man 1.7, elf 1.8, dwarf 1.25, hobbit 1.1, orc 1.55, troll 2.6). What a
model's raw size means:
1. Wall-kit pieces are used at their raw size; the first mesh is taken and node transforms ignored, and each face is
   squashed to half its depth (`CaveKit.FACE_DEPTH` 0.5). So a piece is fitted to its kit box before install.
2. Props are fitted uniformly to the height or width their kind sets in `data/props/rules.json`, divided by the
   native size in `NatureKit.PIECES` or `imported_pieces.json`; the GLB's raw size only sets its proportions, and
   the entry must match the GLB.
3. Bodies are fitted to their height (`BodyModel.build_model()`, measured from the mesh, feet put on the floor);
   a weapon's length is a share of its bearer's height (`WeaponKinds`, `data/weapons.json` `lengths`).
4. A miniature scales its whole room, people included, so every model is authored for scale 1.

## Bodies and creatures

`CreatureCatalogue` maps a MUME name to an archetype by its words (`names`, then `weak_names`; a hyphenated word
whole, then by parts) and pools every model under `assets/creatures` whose file or folder words match the
archetype's `models` words (`exclude` drops some); a name picks one of the pool by hash, so a creature always looks
the same, and models named by a word of the creature's own name win ("a white horse" gets Horse_White). Where no race
or beast word is in the name, the mob database's `race` decides, if it is one of `player_races` other than Men
("Thurn" is a dwarf). With no
model, a declared `stand_in` is drawn, else the neutral townsfolk, else (`fallback: false`) its silhouette. Every
archetype and the townsfolk name a `silhouette` of the closed list `Silhouettes.SHAPES`
(`src/runtime/bodies/silhouettes.gd`, made in code at first use, no files; model path `silhouette:<shape>`): a beast's
fallback and every figure's stand-in while its body loads (PERF.3). World pieces' loading stand-ins are `StandIns.SHAPES`,
each model file's shape and box in `data/render/model_stand_ins.json` (written by `tools/model_stand_ins.gd`). The house scenes under `src/runtime/houses` are model files too. A house with a model of its own is never drawn as a smial, whether the model is still loading or cannot be had. `LOOK_KEYS` (`body_tint`, `clips`, `rise`, `turn`,
`girth`) belong to one model. Bodies that ship no clips borrow the Universal Animation Library's
(`assets/animations`) through `RetargetedBody`, which knows Meshy's and Tripo's auto-rig bone names.

An archetype's `whole_names` match the entire name only, in any case, before any word is looked at. Only the entries
`unseen` and `unseen_beast` use them: MUME names a creature the player cannot see "Someone" (a person) or "Something" (a
beast or a mount), and sends nothing else that tells who it is (MAPEDIT.1316). "Someone" is the Inky Shade body as a
grey hooded figure, "Something" the Huge Wolfkin body as a grey beast, each at one height and with nothing in its hands.
Both are solid, not see-through (the user, 2026-12-24: "the grey figure should not be transparent. It should simbolize
unknown exact attacker, and that it might be anyone"). `UnseenLook` (`src/runtime/bodies/unseen_look.gd`) puts the
finish's skin from `assets/figures/` on the body's own material, with a faint light of its own so it stays pale in
shadow; it fades, tints and casts its shadow as any body does. Paint a skin again with
`python3 tools/images/unseen_skin.py BODY.glb PICTURE OUT.png` if a body changes. A remembered "Something" or "Someone"
is never drawn as a map mob (`RoomMobs.entries_of()`). A body given to an unseen
or unnamed creature is chosen again when its real name comes (`RoomOccupantsBodies.note_unnamed()`); a creature already
known keeps its body when it goes out of sight.

A body for one creature is named so its words match no archetype (`<Name>_Meshy.glb`, `<Name>_Tripo.glb`), then
bound to the mobs it was made for in `data/mobs/made_for.json` (`tools/images/tripo_install.py pin`, `tools/made_for.py
bind`; ADR 0254: the game draws it for every bound mob before any hand model, notable, name match or pool; a missing
file gives the generic body with a warning). The mob's look stays in `data/mobs/mobs.json`: `"model": {"archetype",
"clips"?, "height"?, "body_tint"?, "at", "by": "hand"}`, with a `"model": "res://..."` only for a mob nothing binds. The
client writes `seen`, `examined` and `model`; `tools/import_mobs.py` writes the imported sources (`mobs.yml`, the
wiki, MumeDB through `tools/merge_mumedb.py`) and keeps the client's parts (`MobDatabase`). With no pin the
catalogue's match is worked out afresh each time. The player's character bodies are
`EntityView.MODELS` under `assets/creatures/meshy/`.

`ModelTextures.resolve()` swaps a model for its low-texture variant (`data/meshy_texture_variants.json`, built by
`tools/meshy/texture_variants.py`) for Minimum and Low model detail.
See [texture streaming](../renderer-choice.md#model-texture-detail-2026-12-27) for GPU detail and preset limits. The catalogues keep the canonical path.

Character bodies have their own tiers (FEAT.102): Graphics > Character textures, Low 1024 px (the canonical body),
Medium 2048 (the default), High 4096. `data/character_texture_tiers.json` names each tiered body, its class (`player`:
every tier; `big`: a big or important mob, Medium at most) and its copies under `assets/texture_variants/characters/`,
written by `tools/meshy/character_tiers.py install` from the 4K master (kept in `keep/`, finished at full size with
the body's own `meshy_finish.py` flags); only the images differ, and their pictures import VRAM-compressed with
mipmaps. Ordinary mobs keep 1024 px whatever the setting; a body under `players/` never drops to the 256 px Low of
Model textures; Compatibility (the web) always draws Low. A change applies at the next start (the rig pools keep their
bodies). `tools/character_tiers_probe.gd` prints each tier's disk and video memory.

### Notables

`src/runtime/features/notable_mobs.gd`, a map feature, reads `data/mobs/notables.json` (150 entries): each with `names`,
`local_names` with `rooms`, or room `lines`; a `title` for the nameplate; `role` (notable, shopkeeper, guildmaster,
innkeeper, or none); `archetype`, `models`, `height`, `accessories`, `body_tint`, `verified` and `evidence`. Only NPCs are
matched; names compare as words (article dropped, accents folded). A hand's choice in the mob panel wins, then the
notable table, then the catalogue. Keepers stand on their room's role spot (`docs/current/props-and-figures.md`).

## Weapons

`WeaponProps` hangs a weapon from the right hand (a bow from the left), a shield on the left forearm and a held thing
in the left hand, each on a `BoneAttachment3D` placed once from the body at rest, measuring the hand rather than
trusting the rig. A two-hander hangs from the right hand; the left closes on the grip through baked `Grip_*` clips
(`RetargetedBody.grip_clip()`) and `GripReach`. The model is the first that exists of: the name's own
(`data/weapons.json` `models`, keyed by `WeaponKinds.clean()`), the kind's from `kits` (picked by the name's hash),
or a stand-in built from primitives. `named_only` rows wait for a name; one with `"side": "evil"` is carried by evil
bearers (`EVIL_ONE_IN`). Convention for a model (`tools/blender/normalise_weapon.py`): origin at the grip, +Y to
the tip, +X the edge, 1.0 long; a shield centred, face +Z, 1.0 across. An item's own model is recorded in
`data/items/items.json` `model` (`{path, made_with, from, at}`, `ItemDatabase`).

## Making models

Who requests, makes, places and keeps track of models: [model process](model-process.md). This section is the tools.

Every paid step is confirmed with the user first: the tools never ask. `--dry` prints a request without sending it.

### Meshy

`tools/meshy/meshy.py STEP JOB ...`: `balance`, `image` (a picture, 3 credits), `image3d` (from a library picture
`--image-id` or a file), `multi3d`, `text3d --body` (from `prompt.py`; mesh and paint in one task), `retexture` (the job's image3d mesh painted again from a picture, Meshy N1 by default, 10; the FEAT.178 trial of 2026-11-05 kept Meshy 7 paint as the default), `remesh` (a downloaded model
before rigging), `rig` (bipeds on the v1 `meshyrig` skeleton, or `--quadruped`), `outline` (free: the shape by height, run before rigging). JOB is a
folder of the Meshy store holding `image.png`, `model.glb`, `rigged.glb` and `tasks.jsonl`, one line per task.
The key is `MESHY_API_KEY` or the meshy MCP entry in `~/.claude.json`, never printed.
It speaks Meshy's API v2 (v1 stops 2027-03-15): every textured task names its paint model (`texture_model`; unchosen,
meshy-7, what v1 used), and a field v2 refuses stops the tool before it sends anything.

`tools/meshy/prompt.py THING.json` makes the picture prompt and the model prompt (at most 600 characters) for one
thing in one family, sending nothing. `tools/meshy/family.json` is the one source of the house style: per class the
view, look, negative, polycount and Blender finish; per culture makers, materials, colours and motifs; the ages; the
keyword table for guessing a culture; light words, which leave the prompts as `effects` for the shaders. Zone
paintings come from MMapper's assets (`MUME_AREA_IMAGES`). The route is picture first, then image-to-3D.

After a download, `tools/blender/meshy_finish.py` applies Meshy's 0.01 armature scale (never decimating: a model keeps its triangles) and
caps textures, with the flags of the class's `finish` in `family.json`: bodies, creatures and buildings `--smooth
--texture 1024` (the user, 2026-10-22: never the old flat, 256 px Standout 7 look; the tool's bare defaults are smooth at 1024 px, flat only with `--no-smooth`); `tools/blender/render_views.py` renders stills to judge a model off screen;
`tools/meshy_kit/drop_floaters.py` drops parts hanging apart from the rest. A body then goes to
`assets/creatures/meshy/`, a weapon to `assets/weapons/meshy/`, with a provenance row and
`./run.sh --headless --import`.

### Meshy kits

A kit is many props generated as one GLB (often a CC0 community download). The steps (the skill
`import-meshy-kit`):
1. Copy it to `<meshy store>/kits/<kit>/kit.glb`.
2. `tools/meshy_kit/split.py KIT.glb OUT STEM [--merge 23+24] [--drop 36]` splits it by connected parts, numbers the
   items back to front, left to right (stable across re-splits), gives each its own atlas at the kit's texel
   density, puts the origin at the bottom centre, writes `index.json`, and stops if an item's colours drift from
   the kit's. `preview.sh` puts the kit back together for a look (off screen, on request).
3. Write the catalogue `data/props/meshy_kits/<kit>.json`: `kit`, `culture`, `source_file`, `split`, `dest`,
   `piece_prefix`, `texture`, `provenance`, `items` (each `name`, `piece`, `what`, `target` (required, see 4), optionally `culture`, `class`,
   `metallic`, `hangs`, `way`, `entrance`, `footprint_of`, `height`, `lift`, `angle`, `tree`, `fire`, `skip`, its
   own `source_file`), and `assign` (prop kind → pieces). Then `stamp_sources.py` records the source files.
4. `tools/meshy_kit/install.py CATALOGUE [--only 17,21] [--no-blender] [--no-import]`: first checks that every item
   names where it is used, else it stops and lists those that do not. `target` is a rules.json kind (`kind` or
   `kind:appearance`, or {"kind", "appearance", "culture": [...], "state": [...]} to tag the model's entry in the piece's
   `any` list), `{"front": note}` (bake/planes/building_fronts.py), `{"kit": note}` (tools/found_gd/rooms/wall_kit_rule.gd), `{"hand":
   note, "rooms": [...]}` (data/overlays/layout_hand.json) or `{"none": reason}` (kept for a named later use); an item in
   `assign` is a kind target already. Front, kit and hand print a checklist for the integrating session; the tool edits none
   of those files. Then it splits again, finishes each item in Blender with its triangles kept (a model over 1.25 x the cap of
   its `class`, prop 4,000, building 8,000, compound 15,000, is refused: generate it again), writes it under `assets/props/<dest>/`, registers it in
   `data/props/imported_pieces.json` (path, width, depth, height, and the item's extra keys), rewrites only the
   assigned kinds' blocks in `data/props/rules.json`, imports in Godot and records the files in
   `data/asset-provenance.json`. A source that is missing or not the stamped file stops it; `--no-blender` registers
   the installed models again without any source.
5. `tools/store.sh push` sends the changed `props` pack; commit `data/store.json`, the catalogue and the data files.

What a piece's `any`, `hang`, `way` and `entrance` do in a room is in `docs/current/props-and-figures.md`.
`tools/meshy/cut_sheet.py` and `tools/blender/split_sheet.py` cut a kit-sheet picture into one picture per piece,
because image-to-3D of a whole sheet fuses it into one scene.

### Tripo

**Pictures from Tripo** (the user, 2026-12-24: "Offer other sessions to render images"): every session may draw a picture it needs.

- `tripo.py image JOB --prompt "..." --image-id things/prop/NAME` draws one with GPT Image 2.5, 10 credits, 2048 px, about 40 seconds;
  `--model seedream_v5` costs 5. `--ref FILE` or `--ref-id ID` (repeatable) edits a picture or keeps its look, `--transparent`
  leaves out the background, `--dry` shows the request for free.
- `tripo.py views JOB --from-id ID` draws front, left, back and right of a finished picture for `multi3d`, 10 credits, 1024 px.
- Each picture is filed in the picture library with its prompt; commit `data/images/library.json`.
- Budget: the API account has its own credits, apart from Tripo Studio's (`tripo.py balance`, free). Up to 10 pictures for one task
  need no question; more, or a picture above 10 credits (`--dear`), needs the user's yes. Models, rigs and textures from these credits always do.
- One picture is drawn at a time for the whole account; the tool waits its turn.
- The key lies on the laptop only. A session elsewhere sends the prompts to the session "TripoAI creature bodies batch" on the board
  (`tools/status.py say --request`): the exact prompt, the picture's library name, reference pictures by library name, views or not.
- Look first whether we have it: `tools/assets.py find WORDS`. Codex pictures cost nothing and stay first for large batches.

`tools/tripo/tripo.py STEP JOB ...`: `balance`, `image`, `views`, `image3d` (`--image-id`, a file, or `--from-meshy MESHYJOB`),
`text3d`, `multi3d`, `texture`, `rigcheck` (free), `rig [--type quadruped] [--spec tripo|mixamo|unreal|unity|vrm|actorcore]`
(bipeds and beasts; a biped gets rig v3.0-20260909 with finger bones unless `--version` says otherwise),
`animate --anim preset:...`, `task`. The job folder is in the Tripo store, as Meshy's. The key is `TRIPO_API_KEY`
or `~/.config/tripo/api_key`. Tripo models face +X (`meshy_finish.py --turn -90`). Its beasts get their clips from
`tools/blender/tripo_quadruped_retarget.py`, `tripo_tentacle_clips.py`, `tripo_spider_clips.py` and the `smob_*`
scripts; a biped with spec `mixamo` takes the library's clips (`RetargetedBody.MIXAMO_BONES`). Models live in
`assets/creatures/tripo/` and `assets/props/tripo/`, under provenance `tripo-trial-2026-10-06`.

### The picture library

Every picture a model is made from is kept with how it was made (`tools/images/img.py`): `ID.png` beside `ID.json`
in the images store, ID `culture/kind/name`. `list`, `show`, `path`, `move`, `styles` and `index` are free; `new`,
`vary` and `edit` spend Meshy credits (3 to 12 by model); `import FILE ID --provider codex` takes a picture made
by hand (a `FILE.txt` beside it is its prompt). A record holds `provider`, `model`, `how`, `prompt`, `settings`,
`style`, `from`, `task`, `credits`, `subject`, `verdict` and `used_by` (each 3D step made from it: `meshy.py` and
`tripo.py` note it, and file a picture given by file under `unsorted/` first). `index` writes the store's
`CATALOG.html` and the committed `data/images/library.json`, merged so another machine's records are kept.
`--style` puts the house look of a `family.json` class (and culture) before the prompt.

`tools/images/bulk_images.py export` writes a batch of numbered prompts (`bulk/NAME/prompts.md`) for briefed things
without a picture; the local Codex CLI renders it into the batch's `inbox/` (skill indemma-picture-batches step 5; the ChatGPT app is the fallback);
`import NAME` matches them by name or order, files them under `things/<family>/<slug>` and adds them to each thing's
`pictures`. Saved files move to `done/`, never deleted.

For a picture a 3D model is made from (Tripo Studio, `tripo.py image3d`), `export --frame model --ids ...` draws each
mob by `tools/images/model_frames.py`: a neutral stance by body kind (quadruped three-quarter side view, many-legged
from above, bird, flying bird, serpent, biped T-pose on a square canvas with full-length arms and empty hands), a plain
flat background and even light, the brief's look with its model and pose words taken out, and MUME's own description.
`--views front,left,back` draws a complex creature from several sides for Tripo's multi-view, each later view the very
same creature. `import` measures each picture: refused when it touches an edge, stands on a busy background or a
biped's span is under 0.92 of its height; noted when small, several figures, or views differing in scale. `review NAME`
writes the batch's `review.md`, the questions no measure answers (the number of legs, natural proportions, the right
creature), and `verdict NAME N ok|redraw WHY` records the answer; a picture goes to Tripo once its verdict is ok.

### The things database

One file per thing the project makes a model or picture for: `data/things/<family>/<slug>.json`, families `mob`,
`item`, `prop`, `building`, `module`, `character`, `creature` (`tools/thingsdb/core.py`; sorted keys, so storing
twice changes nothing). Fields: `id`, `aliases`, `subject` (`{db, key}` into `mobs.json`, `items.json` or
`item_stats.json`), and the history lists `briefs` (`tools/model_writeup.py`), `prompts`, `pictures`, `jobs`,
`models`; the state `active`, `decision` (`not-needed`, `pack-covered`, `placeholder`: drawn by a procedural stand-in
until a model replaces it, listed by `tools/things.py placeholders`) and `status` (wanted, briefed, pictured,
modelled, accepted, installed, rejected, deleted, or the decision), derived and checked. A model's row also says what it shows:
`shows` (plain words), `names` (what somebody would search), `source` (its job under `keep/`), `picture`, `judged_by`, `take_of` (the better
take) and `verdict`; a deleted model keeps `was` and `deleted` in place of `source` (ADR 0540). `tools/things.py shown FILE.jsonl` and the
installers write them, `tools/assets.py` finds by them; what uses a model is worked out, never written. One owner per fact: pictures are img.py's,
licences and installed files `asset-provenance.json`'s, the model the game draws `mobs.json`/`items.json`'s.
`tools/things.py status | show ID | check | stale | shown`.

## Rules

1. Room code asks a kit for a semantic piece and never names a model file (`CaveKit`, `NatureKit`, `TownKit`).
2. Each pack keeps its own folder and colour map (`NatureKit.ROOT`).
3. A pack has a provenance row before it is committed or packed; packs that may not be redistributed are installed
   by script, never committed (`data/asset-provenance.json`, `.gitignore`, `tools/store.sh gitignore`).
4. No data file or tool names a machine's folder; a store file is named by a relative record
   (`tests/test_store_paths.py`, `store_paths.PATH_KEYS`).
5. A pack file in a worktree is replaced by renaming a new file over it, never written in place (`tools/store_check.py`).
6. A NatureKit or imported piece's native size matches its GLB (`NatureKit.PIECES`, `install.py` measures it).
7. A body named for one creature matches no archetype's `models` words, or it joins that pool (`CreatureCatalogue`).
8. Paid generation steps run only after the user confirms the cost (`meshy.py`, `tripo.py`, `img.py`).
9. The Quaternius Pirate Kit is "so cartoonish, be careful using it" (the user, 2026-10-04): only where nothing better
   exists and as little as needed (a hull and masts for the White Ship, plain docks), muted; its characters, skulls,
   treasure and bright props stay out. If it still reads as a cartoon, request a better model instead.
10. Freyja's area paintings (MMapper's area images) are the style reference for zone looks and model pictures; credit
    her where they are used (`freyja-mume-area-paintings` in the provenance).

## How to verify

| Test | What | Tier |
|---|---|---|
| `tests/test_store_paths.py`, `tests/test_store_check.py` | No machine paths in data; the store's check, pull and push | python_unittests |
| `tests/test_image_library.py`, `tests/test_bulk_images.py`, `tests/test_things.py`, `tests/test_import_mobs.py` | The picture library, bulk pictures, things records, the mob import | python_unittests |
| `python3 tools/meshy/test_prompt.py` | `prompt.py` and `family.json`, nothing sent | by hand |
| `creatures_smoke`, `mobs_smoke`, `weapons_smoke`, `weapon_assets_smoke`, `figure_pool_smoke`, `skin_binding_smoke`, `demo_studio_smoke` | Catalogue, mob data, weapons and their files, bodies | fast |
| `wall_kits_smoke`, `door_leaf_kits_smoke`, `way_kit_smoke`, `loose_stone_smoke`, `meshy_looks_smoke` | Wall kits, door leaves, way models, loose stone pieces, kit looks on prop kinds | fast |
| `animation_smoke`, `notables_smoke`, `body_scale_smoke`, `props_smoke` | Clips and retargets, notables, body heights, props | map |

Run them with `tests/run_all.sh NAME ...` (`docs/current/testing-and-tools.md`). After installing assets, import
once: `./run.sh --headless --import`.

## History

`git show docs-archive-d6:docs/<old>.md` for meshy, meshy-kits, meshy_moria, meshy-generation-list, tripo,
tripo-generation-list, images, model-sizes, models-pipeline, model-fit-audit, packs-wanted, weapons, things,
notables, mob-data, and `git show docs-archive-d6:docs/guide/development.md`.
