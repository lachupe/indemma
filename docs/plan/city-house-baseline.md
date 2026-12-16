# City house kit, stage 0 baseline

Stage 0 of the [implementation brief](city-house-implementation.md) for [FEAT.633](../tasks/backlog/features/FEAT.633.md), 2026-12-16.
It records what the game draws today around the Prancing Pony, before any kit code touches the map, so a second builder can repeat it.

## Revision and conditions

| Field | Value |
|---|---|
| Map and code | main at `effca8cb59` (branch base); the reused pictures were taken at `f7329d5d08`, its ancestor, after FIX.1172 and MAPEDIT.1450 landed |
| World data | the store's baked world of that main (`data/world/`), no local bake |
| Renderer | Forward+, Vulkan, the test machine's GPU, off screen (cage), 1280 x 800 |
| Light | `#hour 13`, default season and weather, third-person off, doors as baked |
| Camera | `orbit:BEARING:PITCH:DISTANCE` views of `tools/verify_capture.sh` (bearing in degrees, 0 looks north; pitch in radians) |
| Timing | the 13-view batch took 265 s wall (meta.txt); one Godot, one capture at a time |

Pictures stay in storage, never in the repository: `<storage>/topics/feat-633/baseline/`.

- `pony-1172/`: the 13 views of `<storage>/topics/pony-1172/shots`, copied with their `capture-script.txt` and `meta.txt` (square front, four
  front angles, overview, the five rooms, stable yard).
- `shots/`: one more batch for the targets those 13 do not show, from `views.txt` in that folder: Old East Road, Hill Road twice
  (Game Room's west face and the free northwest corner with the burrow), Cobble Street at the stable, Bree-hill looking down on the roofs,
  an overhead of the inn and the Tharbad control.

Repeat: `tools/verify_capture.sh <storage>/topics/feat-633/baseline/views.txt OUT` on the same main, and the same for the 13 views from
`pony-1172/capture-script.txt` (strip the `#view ` prefix).

## Facts that end a check

- **The miniature transition cannot be captured any more.** FIX.1172 removed the Pony's inn model and miniature space (hand line
  `space:the-prancing-pony` in `data/overlays/layout_hand.json`, the user 2026-12-16: "remove the model, remove the miniature, place rooms in
  the actual bree. They all fit."). The five rooms now stand in Bree's own frame at town scale. The brief's "outside, inside, outside of the
  original miniature before conversion" has no subject on main; it is not a gap of this baseline.
- **FIX.1174 (a miniature's inner walls seen from the street) is not reproduced here.** Its fix waits for a bake on its own branch; the
  retained miniature for that check belongs to FIX.1174, and the Pony is no miniature any more.

## Targets

Cells are MMapper `x y z` (east, north, storey). Every target is in Bree's frame at scale 1 unless the row says otherwise.

| Target | Rooms | Role today | Footprint | Scale path | Known conflicts | Pictures |
|---|---|---|---|---|---|---|
| Square and sign | 117078 | open street, lamp and fountain | 1 cell, 244 -110 | town scale, no dial | the board must hang on the lamp, not the facade | `pony-1172/front*.png`, `warmup.png` |
| The Pony | 117079 front room, 117080 foyer, 117610 lounge, 117611 common room, 117612 game room | playable house, five roofed rooms in Bree's frame (no space, no model) | front row 242..244 -109 (48 units), rear pair 243..244 -108 (32 units); northwest cell 242 -108 is not the inn | town scale; walls by the room side kit (`wall_look` timber, `closed` stone) under MapRoof | rear partition 117611/117080 carries no exit; east wall of 117079 meets the stable with no exit; street paving reads as floor in several rooms in the cutaway (overview) | `pony-1172/overview.png`, `common-*.png`, `r1176*.png`, `r117080.png`, `shots/pony-overhead.png` |
| Stable | 117613 | roofed room, own building east of the front room | 245 -109 | town scale | touches the inn at 117079's east side; one long roof seems to run over both in `front.png` (ADR 0334 grouping to inspect before a split) | `pony-1172/yard-117613.png`, `front-east.png`, `shots/cobble-stable.png` |
| Cobble Street | 117081 | street, stable approach | 245 -110 | town scale | stable apron to stay clear | `shots/cobble-stable.png` |
| Old East Road | 117088 | street, lounge frontage | 243 -110 | town scale | none recorded | `shots/old-east-road.png` |
| Hill Road | 117663, 117664 | street west of the inn, climb north | 241 -109, 241 -108 | town scale | Game Room's west face; free corner 242 -108 holds A Hillside Burrow 117692, an instance entrance since MAPEDIT.1397 | `shots/hill-road-*.png` |
| Bree-hill | 117672 | hill north of the inn | 242 -107 | town scale | chimney outlets to be read from here later | `shots/bree-hill-roofs.png` |
| Control town | Tharbad 11527 (Old Tower Street) and its inn entrance 11533 | unaffected town | — | as baked | must not change with any kit step | `shots/tharbad-control.png` |

Ways among the Pony's rooms (baked `exits`, all plain passages, no DOOR flag): 117078 north to 117079; 117079 north to 117080 and west to
117610; 117610 north to 117611 and west to 117612. 117613 opens south to 117081 and north to 117614.

## Inventory

- **Mesh bounds.** No inn mesh is drawn any more. The retired source GLB measured 32 x 14 x 18 (prancing-pony-art.md); the mannish kit
  pieces measure as in [the kit proposal](city-house-kit.md#measurements-and-joints). The block lab reads the storey (4.15) and rise (4.2) from
  `data/folk_sizes.json` and the cell (16) and storey step (4.6) from `bake/shared/grid.py`.
- **Room groups.** The found layer still carries `space:the-prancing-pony` (S-7 house rule) with the five rooms; the hand line above takes it
  out of the drawing. The stable is no member.
- **Wall owners.** Each side has one owner by `side.stretch_owner` (`bake/side_pieces/side_stretches.py:plan`) and `side.wall_owner`;
  TownFacades was deleted (FIX.793, ADR 0402). No kit code owns a wall yet.
- **Visibility.** The rooms' roof is MapRoof's (`roof.numbers`); entering cuts the roof away, as `overview.png` shows.
- **Scale classes.** None of the targets is a structure icon or miniature; DialFollow does not touch them.

## Reference pass

One short pass, structure only; Bree's own words and the accepted design decide. No picture was copied; links only. The structural points
are general timber-frame practice, not quotes of the linked records: both refused automated reading on 2026-12-16 (HTTP 403), so their
content is unverified here and must be read in a browser before anything is taken from them.

| Type | Structural point for the kit | Source and rights |
|---|---|---|
| Narrow street shop with a projecting upper floor | A jettied upper storey rests on the floor joists cantilevered past the lower wall, carried at the corners by a dragon beam and brackets; bays follow the joists, so upper windows line up with lower posts | [Historic England, Abbot's House record](https://historicengland.org.uk/listing/heritage-gateway/results/record/2f000900-da89-446c-af1a-55ae6fb05a9d/MSA4985); the brief's example, Historic England's terms apply, nothing copied |
| Long inn with a rear wing | The street range carries the main ridge along the street; a rear wing at right angles meets it in a valley; the entrance and a carriage way break the eaves line | [Historic England, Nos 3-7 West Street, Harrow](https://historicengland.org.uk/research/results/reports/7101/Nos3-7WESTSTREETHARROW-ON-THE-HILLLONDONBOROUGHOFHARROWANOTEONTHEARCHITECTURALINTERESTOFTHEBUILDING); the brief's example, Historic England's terms apply, nothing copied |
| Working stable | A tall open frame: wide lintel over the cart door, a loft floor on beams, deep eaves; the centre stays clear | analogy only; Bree's stable words (bree-art.md) decide |
| Low cottage | One storey, eaves low over the door, gable ends, chimney at a gable or the ridge | analogy only |

Drainage: every valley must have an outlet at an eave; a rear wing's valley drains to the side away from the street.

## Next

Stage 1 (block library) and the first part of stage 2 (one adjustable wall) are in `tools/house_lab/`; their results are in FEAT.633's
handoff blocks.
