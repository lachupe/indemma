# The feature catalogue: what the words call for, for the bake and a dressing drawer

Status 2026-10-20: **data only**. `tools/feature_catalogue.py` writes `data/world/features.json.gz`; nothing reads it yet.
The height bake, `tools/planes_faces*.py` and the client's drawing code are unchanged. How the sources were measured:
features-sample-2026-10-20.md (deleted 2026-10-30, git history) (the hand checks) and
[sides-pilot-2026-10-20.md](sides-pilot-2026-10-20.md) (the sides reader, and which rooms to read).

## Why

The user wants the land enriched with the "abnormal" terrain the rooms describe: clefts, sheer walls, cliffs, overhangs,
spires, ruined walls, door kinds, secrets, vegetation, more in the mountains than on the plains. Order decided
2026-10-20: (1) the height bake moves to the planes-and-faces solver; (2) in parallel, this catalogue; (3) land-shaping
features in the bake; (4) a client dressing drawer (like SideKindBands, SeaCliffs, Waterfalls).

## The pipeline

```
tools/reading_targets.py --out data/world/reading_targets.json        # which rooms to read, and why
tools/reading_targets.py --reasons=regex,reading_hint --unread --keys-out=K.txt   # or --areas=<zone> to reread a zone
tools/room_reading.py prepare --sides --area=all --keys-file=K.txt --out-dir=RUN   # sd-2 batches
  (readers: the Workflow runner tools/room_reading_workflow.js with `room_reading.py runner-args RUN`)
tools/room_reading.py check RUN/out ; tools/room_reading.py store --out-dir=data/world/readings RUN/out
tools/feature_catalogue.py --out data/world/features.json.gz          # the catalogue, about 12 s, deterministic
tools/sides_study.py --keys=... --before=... --targets=...            # how a run held up (optional)
```

Importance groups (A1 most important .. C), the split and the batches of the first phase: [reading-groups-2026-10-20.md](reading-groups-2026-10-20.md).

### Two steps (the user, 2026-10-20)

1. **Step one**: read the pool (`reading_targets.py --pool [--min-score N] --keys-out=K1`), store it.
2. **Step two**: a step-one reading that finds something that would change the map (a sheer cliff, chasm, gorge,
   ledge or scree at the room's edge where the bake draws no cliff or steep side; a cleft, ledge, overhang, spire, arch
   or cave mouth) makes its neighbours worth reading too, to firm the finding up: the rooms its exits reach and the rooms
   in the cells round it on its level. Rebuild the targets after storing step one; the reason `near_finding` lists them:
   `reading_targets.py --out data/world/reading_targets.json --reasons near_finding --unread --keys-out=K2`, read, store.
   It is not repeated further by default: step two's own findings feed the next run's step two.
   After the pilot (240 rooms): 53 findings, 320 rooms for step two (55 of them with no other reason).

## Where an entry comes from, strongest first

| source | what | trust |
|---|---|---|
| hand | readings.json `side_kinds` cliffs (MAPEDIT), `data/world/features_hand.json` adds and suppressions | sure |
| exit | the map's flags: CLIMB a face, FALL a drop, HIDDEN door a secret exit, DOOR a door (look from the reading) | sure |
| sides | the sides reading sd-2: one careful reader a room; sides here (sheer cliff, chasm, gorge, ledge, scree) with their sense, and features here or next | sure |
| reading | the stored room readings rr-6: blocked, relief, height, hazard, vegetation, built, place, exit rows and props; their view rows mark what is far | sure when two sources agree, else candidate; **doubted** when the sides reader read the room and does not back it |
| zone | the grid: a cave mouth where open land meets a cave room whose words speak of a cave or opening; a pass between two mountain rooms | candidate |
| description | the regex over the room's sentences: **only confirms** an entry of the same kind; alone it goes to the room's `unconfirmed` list, a reason to read | not an entry |

Measured (2026-10-20): the sides reader 35 of 36 rows right; readings backed by it 84% (sure) and 74% (candidate);
the regex alone 71%; hand checks of single-source reading entries 15% wrong after the rebuild (22.5% before). Exit
flags and zone mouths cannot be checked against the words (the words are silent there).

## The layer

`{"schema": 1, "counts": {...}, "rooms": {overlay key: {"id", "name", "terrain", "area", "features": [entry...],
"unconfirmed": [hit...]}}}`, gzipped, one room a line (so `zcat | diff` works), 1.0 MB.

| field | meaning |
|---|---|
| `kind` | cleft, cliff, drop, ledge, pass (land); overhang, arch, spire, outcrop, boulder_field, boulder, scree, cave_mouth, ruined_wall, standing_stones, door, secret_exit, thicket, lone_tree (dressing) |
| `layer` | `land`: shapes the height field (the bake). `dressing`: a mesh on the land (the drawer) |
| `side` / `way` | north .. northwest, here, up, down; up or down for a wall, a drop, a climbed face |
| `size` / `size_why` | `{h, w, d}` in units (0.3 a foot): numbers with a dimension word, "the height of a horse", else size words scaling the kind's default |
| `shape` | up to six words (sheer, jagged, granite, mossy...), a door's look and material |
| `source`, `also`, `trust`, `basis`, `confidence`, `quote` | where it comes from, who agrees, how far to trust it |
| `seed` | stable per room, kind and side, for every random choice of a consumer |
| optional | `needs_face`, `rims`, `axis`, `climb`/`fall`, `door_flags`, `into`, `prop_drawn` (readings_props draws it already), `side_fact`, `side_basis`, `count`, `near` |

Counts 2026-10-20: 15,825 entries in 12,203 rooms (5,952 land, 9,873 dressing of which 5,525 doors and secret exits);
trust: 10,353 sure, 5,396 candidate, 76 doubted; 4,559 unconfirmed regex hits. Sure entries other than doors per room:
MOUNTAINS 0.52, HILLS 0.34, BRUSH 0.33, FIELD and ROAD 0.16, FOREST 0.12.

## How the bake would use it (step 3)

- Take `layer: land` entries with `trust: sure`; candidates only where the room is not yet read (and mark them in the
  bake's report); never `doubted`.
- **cliff / drop** on a compass side: as a side fact (planes_faces `SIDE_FACTS`), with the same rules (no face across a
  walked exit, at most a storey toward a room below on a walked side). `side_fact` marks those the side facts take
  already; take one of the two, not both.
- **cleft**: a cut with both rims (`rims`, else the two sides across the walked axis), depth `size.d`, width `size.w`;
  the room's own stand area stays flat on its plane.
- **ledge**: a small plane at the room's height against the higher side. **pass**: lower the land along `axis`, keep
  both `rims` high.

## How a client drawer would use it (step 4)

- Read the layer at map load through `MapOverlay`/`Grid` (generated data, no parsing in the client); build per room
  on first sight (Discovery hides an unentered room's features too).
- **Never on a stand area or a walk**: outside the room's stand disc and off every walked exit's corridor (the props'
  and bands' keep-outs). `side` places it beyond that side's edge; `here` in the room's free ring.
- **Stable per room**: count, offset, rotation and model variant from `seed`; a hand `add` replaces it.
- **Density by terrain class**: the words say what, the class how many (boulders 3-7 in the mountains, 2-4 in hills,
  1-3 in fields; scree only on slopes; thickets never on a road). `prop_drawn` and the sides SeaCliffs, Waterfalls and
  the side bands draw are skipped. `needs_face` kinds wait for the bake's face; they never float.
- `sure` entries are drawn; `candidate` dressing may be drawn too (a wrong boulder costs little); `doubted` never.

Built 2026-10-20 (branch terrain/dressing-drawer): `src/runtime/rooms/feature_dressing.gd` (FeatureDressing) through
`MapOverlay.features()` (`src/runtime/rooms/feature_layer.gd`), called from `TerrainDressing.build_details()` and laid through the terrain's own
keep-outs (`lay_groups()`) as `Feature_*` batches; the room keeps what each entry drew under meta `feature_dressing` (kind, side,
seed, trust, source, quote, pieces). On as shipped since 2026-10-21 (the user); off with Game > Settings > Graphics > Land features, or `MUME3D_FEATURE_DRESSING=0` for a run.
Models are the existing ones (NatureKit rock pools, the Meshy stone-towers spires, the mossy wall fragments, `menhir`, the cave kit's
`cave_overhang` and `arch`, NatureKit bushes and trees); no kind needed a new model, so nothing went on the Meshy list. Face kinds
(overhang, arch, cave mouth) are drawn only against a side `GroundEdges.cliff_sides()` gives a face, untested on a pinned room.
Pinned by `tests/feature_dressing_smoke.gd` (112045, 20819, 16514, 13501, 4951, 10015; 8502 skipped). Not yet seen on screen.

## Not done

- Nothing consumes the layer yet (steps 3 and 4).
- 240 rooms have the sides reading; ~12,050 rooms with a reason and ~13,900 without are unread (cost in the pilot note).
- sd-3 idea: turn `self.around` "on all three sides" into side rows; stalagmites are not spires.
- No smoke test pins the layer.
