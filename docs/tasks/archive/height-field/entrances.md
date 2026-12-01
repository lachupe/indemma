# Entrances: a space's every way in (2026-10-17, branch height/entrances)

The user, of the Zaugurz Outpost (review 14): "So we need to allow instances to have multiple exits? why is this a problem? Needs a
solution for sure." Worktree `.claude/worktrees/entrances`, from `origin/height/step4` 0c4f40aa4, merged with step4 934ce7982 (surface2's
fins, HS.22, RV.3-5) and then b3d4dd35d (surface3: keep_statements, HS.9 3.0) before the final release bake. Files: `~/mume/storage/height-field/entrances/` (bake logs and inputs `bake/`,
captures `cap0/` before and `cap1/` after, test logs `tests/`, the grid `height_fine.bin`).

## Why it went wrong at 8604
- MAPEDIT.58 moved the Outpost's anchor to High Ledge 8604 east in spaces.json. But **pandora.json is laid over spaces.json**, and its
  glacier-caves area wrote the anchor back to the crack (place.anchor K1, 8594 north). So the client and the bake both had the crack as
  the main entrance. The mouth east of 8604 was only a rule side door, and the bake knew nothing of it.
- The bake's input had one way in per space: the anchor, the rooms, the footprint. The side-door cells (MapLayout._side_cells) and the
  plain ways were not known to it.
- surface_bake's portal rule cut any compass exit to a room off the grid, plain cracks included, and it sampled the land across at one point.

## Data shape (Opus adviser: migrate, keep the main entrance implicit, drop `hidden`)
- spaces.json, per space: `entrances`: [{room, side (compass, or up/down for a plain way), to?, display? (`portal` | `plain`; unsaid:
  portal where an icon or a model is given, else plain), icon?, model?, size?, front?, sink? (a portal's), footprint? ({at, size} as the
  space's), evidence?}]. OverlaySchema.valid_entrances().
- `anchor` stays the main entrance; an entrance that repeats it is refused. `outsides` is refused with a message naming `entrances`; the 3
  shipped outsides (Forlond's town, the Great Gates, the fort's gate) are migrated. The layout still reads `outsides` from an old overlay.
- A hand `plain` entrance stops the rule's side door there (a natural way keeps no model). A hand `portal` entrance is drawn with its
  icon, or the space's icon where it gives none.
- Derived (FEAT.83 step 1a): the space's Portals, `MapLayout.portals_of(space)` (SpaceEntries.list_portals()), the front first: {key, room, dir, to, look, icon, model,
  front, by (anchor | hand | rule | way | plain), at, size, storey, facing, cell, inside, evidence}. Until 2026-10-22 `entrances_of()`.
- Bake input (`found bake-input`): spaces[id].entrances = [{room, dir, to, display, icon, by, cells}]. A portal's cells are the cells its
  model takes (the main one's: the space's footprint; a side door's: its cell across). This is the "doors" list the surface2 adviser asked for.
- pandora_place.py: `place.entered` (an anchor or check id): the way written as the space's anchor where it is not the way the area is
  placed from. glacier-caves: anchor K1 (placement, the rooms keep their places), entered K5 (8604 east).

## Counts (adra.xml, 948 spaces of the bake)
- From adra.xml exits across the space boundary: **234 spaces have more than one (room, direction) way in from the world** (103 portals,
  131 miniatures).
- Their ways in: 103 portal mains, 130 miniature mains, 38 portal side doors (35 by the rule, 3 by hand), 1 hand plain (the crack),
  80 ways up/down, 295 other plain crossings.
- **Spaces with ways in that are not drawn (plain): 215** (84 portals, 131 miniatures; a miniature's crossings are walked rooms of the frame).
- In the world, per entrances_smoke: 327 portals, 122 with several ways in; 314 mains, 38 side doors, 66 plain, 82 up/down.
- No portal models were invented for plain ways.

## The bake
- world_bake.spaces_of() reads the entrances, surface_entrances() hands them to surface_bake (inputs without them keep the old rule).
- surface_bake: a side is a portal side only when a portal entrance is there. The land across is sampled over the near half of its
  footprint (the 75th percentile, FACE_SAMPLE). The outside room's plate leaves PORTAL_ROOM (2.5) free on that side, and the face stands at
  the side (inside the room by 0-1.2, wandering).
- A cave mouth (FACE_ICONS) facing land that rises over STEEP_CUT gets a hump: a 'max' strip, whole at the side at floor + FACE_TOP (6.5),
  that fades back into the land over FACE_DEEP (11). It never levels or lowers the land ("a portal cave's footprint should not level the land
  above it"). It also gets a small 'min' door opening at the floor behind the side (DOOR_HALF 2.6, DOOR_DEEP 4). The coarse land is not
  levelled in the side door's cell (the surface2 adviser: that made a square shelf).
- **Cuts: portal 23 -> 28** (side 2344 -> 2343). Before, the 23 were any compass exit off the grid, plain cracks included. Now there are 327
  portal sides and 570 plain sides known; 28 portal cuts; 29 cave faces raised. 8604 east: floor 133.12, land across 136.91 -> a face.
- First release (on 934ce7982, grid bd385d67, `bake/`): found run after it gave 2 placed stairwell seats moved by the land
  (cave:mume:14171614, enclosed:mume:16061021): accepted.
- **Final release** (on b3d4dd35d, started from surface3's height_fine_release3.bin 75b6a89b, `bake2/`): found run (story off) 0 entries
  -> bake-input -> settle_input + arrow_census (story off, 341 arrows) -> bake 271 s exit 0 -> `--verify` ok (rect parity 0 of 21220;
  the hand's statements: 14 held, 0 short) -> sea_mask.py -> found run 0 entries -> status fresh. Cuts: side 2345, portal 28, 29 faces.
- height_fine.bin sha256 **3379416e04a845bd2fbd0b6ee52b02b654226a2edec1074ed211158d184ca791**, copy
  `~/mume/storage/height-field/entrances/height_fine.bin`.

- **Re-bake on step4 a611ab197** (R6's paint stage merged; `bake3/`, same order, from grid 75b6a89b): 227 s, exit 0; `--verify` ok
  (paint.bin and paint_classes.bin written and their sha256 match; 14 statements held); `--check` ok; sea_mask.py; found run 0 entries,
  status fresh. The grid is the same, sha 3379416e; cuts the same (portal 28, 29 faces). entrances_smoke and architecture_smoke pass.

## The client
- LocalSpaceRoot.seat_on_door_floor(): a cave, gate or door at its anchor's side whose footprint's land stands over the anchor's floor is
  set into the face at the floor. Before, it stood on the raised land, with its hole over the face. configure_side_door() does the same for
  side doors. ModelFooting still gives a foot of rock where the land falls away.
- Each portal entrance is drawn by its root (configure() for the main one, configure_side_door() for the others), seated by ModelFooting,
  facing the room it is entered from.
- The editor panel lists a space's ways in, and on a room, the spaces it is another way into.

## The two places
- **8604 east**: the cave mouth now stands at the ledge's floor, set into a rising face, with rock flanks and the brow over it
  (cap1/z8604e.png; before: cap0/z8604e.png, a rock heap on a slope). The crack (8594 north) is a plain way with no model (cap1/z8594n.png).
- **8107 north**: unchanged and still right: the cave-door model in the notch (cap0/cap1 g8107n.png). The Inner Caves (cave:mume:3585901)
  already have 8107 north as their anchor; in the new form that is their main entrance (entrances_of: 8107 north portal, then 8176 down as
  a way). **Not done: making it an entrance of Goblin-town's own space** (patch:mume:15758418). The map has no exit between the Inner Caves
  and Goblin-town proper. An entrance's `to` must be a room of the space, so that would mean moving 17 rooms. The adviser agreed: out of
  scope without the user's word.

## Tests
- tests/entrances_smoke.gd (new): Zaugurz's main entrance 8604 east and the plain crack, no model at 8594; Goblin-town's back door;
  Forlond's town as a hand entrance. Every listed entrance has a model or is an exit of its room. No portal model floats over
  GroundHeight.at. The door-under-land check is a ratchet at 24 (the 5 x 5 front sample is rough on big footprints; review2's 4 buried
  portals are in it).
- On the final data (tests2/): pass entrances, havens_block, portal_icons, mapedit_block, local_spaces, great_gates, world_surface.
  Fail as before this branch: rules_build (the 4 buried portals, review2's), editor_smoke (main's known), pandora_areas (goblin-slopes,
  moria, surface: the same failures in the render suite's run; glacier-caves failed there and passes here). tools/quick_gate.sh was cut off
  by the time limit (it queued 46 dependent tests serially), so the gate is these direct runs.
- Captures after the final bake: cap2/ (z8604e, z8604o, z8594n, g8107n, g8107o).

## Left
- The face is cut only where the land already rises. Over a hollow, the mouth keeps its foot of rock.
- A hand entrance's `footprint` is read and listed, but the model still stands in the cell across. Only its cells would differ.
- height/surface3 bakes after this branch.
