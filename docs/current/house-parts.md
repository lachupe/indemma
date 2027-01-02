---
status: current
checked: 2026-12-22
---
# Houses: who draws them, and the parts they are made of

FEAT.633. The user, 2026-12-21, on the systems that draw a house: "This is actually quite scary". One system is the
goal: the plan and the placement are generated, the visible parts are authored meshes on one set of sockets.

## Who draws a house

`python3 tools/house_drawers.py` reads the baked world and counts every drawer by places and rooms.
The old building systems are the exception (ADR 0616): walls hung side by side by the side kit, the older lids, hobbit hills and houses built in
code. They draw only the rooms in `data/house_kit/old_kit_exceptions.json`, which `python3 tools/old_kit.py --write` makes from the baked world; `python3 tools/old_kit.py --root DIR` names the
rooms of a world laid without a bake that would stand bare (`DIR/data/world`, with the shell's `shell_record.json` in it), and must name none before a bake;
it takes rooms off and never adds one. `tests/test_old_kit_list.py` fails on a room drawn old that is not listed and on a listed room that
is no longer drawn old. In the game `src/runtime/houses/old_kit.gd` refuses a room that is not listed: an error, and nothing old is drawn.
**Whoever adds a building gives it a plan or a whole model**; the list takes no new building. A building with a model outside and rooms inside is two places, one for each view.

| Drawer | Code | Draws | Replaced by |
|---|---|---|---|
| `kit_crown` | `house_kit_crown.gd` build | storeys and roof of a planned building | stays: the target |
| `kit_portal`, `kit_street`, `standing` | the same, `sentry_box.gd` | one house in the land, a city in small, sealed street houses, the sentry | the kit's plans and parts |
| `kit_crown` | the same crown over wall-kit rooms (`house_kit_roofs.gd` plain_lid) | one lid over the rooms of one storey of a building; the walls stay the rooms' own | stays |
| `roof_older` | `map_roof.gd` lids over wall-kit rooms | the roof of any other building | a plan and the parts below |
| `hobbit_hill`, `icon_hobbit` | `smial.gd`, `smial_model.gd` | a hobbit home in place, or at its way in | the generated hill with an authored `arch_front` |
| `icon_code` | `portal_icon.gd` build_house, build_hut, build_cabin, `town_model.gd` | a place seen from outside that has no model | the place's own plan, or a sealed design |
| `legend_home` | `legend_house.gd` | a named player's home by its street; a home with a row of its own in the outer files draws that plan first (`outer/rock_homes.json`: stone step, jambs and lintel on the rock wall of a hall, around the door leaf the way draws, no roof; a row flagged `legend` is drawn only for a record with `legend_house`, so a home that stays a door gets the plain door; counted as `kit_portal`); else in a town with a `towns` look its solo stored plot house, its hidden door open once known; a legend garden there (fact `house.legend_garden`, one record in the layout's space read by bake and game) takes no plot and stands as walls under the open sky inside and out with no lid, its walls on the closed-side line, its street side left to the side's own fence or hedge; in Rivendell and the Grey Havens its kit house under the planned elven roof (counted as `kit_portal`); elsewhere its roofed kit house | a sealed design |
| `rooms_small` | the rooms themselves, small | a building's rooms in place, without a roof | a plan at the frame's scale |
| `roof_model`, `icon_model`, `row_model` | whole named models | a house, a way in, a row beside the way | nothing until the parts beat the model side by side |
| `roof_stays`, `icon_stays` | as above | orcish and troll places, forts, crypts, tree homes, tents, hives | nothing: not houses |

**Plain lids** (FEAT.896). `python3 tools/house_lab/plain_lids.py` writes `data/house_kit/plain_lids.json`: one roof plan per building of two or more
rooms, the hand's `one_roof` groups included (`where-things-are-decided.md`), thatch, shingle or slate from the rooms' look, a gable of the walls' kind, a
chimney where a room's text names a hearth, and boarded lights over an unknown room. Single rooms listed in `ALONE` wear a lid too; `own_lids.py` shapes the
lids of Maggot's house and of the court and tower by the Circular Temple, `room_roofs.py` the dome of A Stone Hall and the refugees' pavilion.
A lid stops short of rooms standing higher, never passes through a floor above it and is not laid over a tent or canvas. A tower body keeps standing beside a lid. The rooms keep their walls. No lid stands over a room under the sky, a
tower body, a room with a crown, model or elven roof of its own, or in a city another session owns. `HouseKitRoofs.lid_fits` refuses a plan whose rooms are
not all in the building at the drawn size and place it was written for; the older lid stands then. `--check` compares the stored file with the generator and refuses, with a list, a lid the bake does not yet hold as one building.
It is read by the game only, so a change needs no bake; a group the hand has newly joined is one building only after the next bake.

The rows of `kit_portal` stand in `data/house_kit/outer_crowns.json` and in one file per batch under `data/house_kit/outer/`; a place stands in one of them only. `python3 tools/house_lab/outer_homes.py space:NAME ...` builds the named places of `outer/homes.json` and leaves the others as stored; `--world CHECKOUT` reads another checkout's `data/world`; `--check` writes nothing and names the places whose stored row is stale. A front that `no_door` names keeps its door and its leaf, and has a shut state (`shut`) without them. The ratchet needs no line for a batch: rooms that leave an old drawer change nothing in it.
`python3 tools/house_lab/refit_ways.py --lay` lays every stored home again from its stored look, without a baked world, after a change of the rule that lays them.

No eave hangs before a doorway or its casing. A whole house measures its own roof (`cleared()` in `tools/house_lab/door_view.py`). Where the casing would be covered, its eaves are first cut back all round, no further than it needs and by a fifth of their reach at most (0.75 m to 0.60 m); the wall plate of all its rooms then rises with the lining and the roof by what is still missing. The pitch stays. An overhang that a house's own form states (`roof_overhang` in `whole_forms.json`) is never cut: there only the wall rises. An eave is clear when it stands at least 2 mm over the casing (`CLEAR`). A home of authored pieces reckons the same (`eaves_of()` in `tools/house_lab/homes.py`) and draws its straw pieces smaller about the ridge, so the slopes stay where they were. The shared plain houses go by the same rule in all their builders (`built()` in `tools/house_lab/plain_houses.py`, the reach of each hand-built roof in `EAVES` of `rough_houses.py`); the plot they ask for stays that of their uncut eaves, only their height changes. A doorway in a gable, or under a cross gable of its own, changes nothing.

The iron and the ledges of an outside door leaf are `fittings` of the leaf's own row (`tools/house_lab/door_iron.py`): boxes at their distance from the hinge edge, laid into the turning leaf (`HouseKitCrown._mount_fittings()`), on both faces. The wall decides them: short straps and a latch bar on boards, bands across and a ring on logs, a middle rail and a ring on stone, plaster or daub, a board nailed aslant on a ramshackle door, a kick board on a house's second door. The fittings marked `near` are drawn only close by.
Far off, a modelled outside leaf is a box of its opening's size. A round leaf is a disc of sixteen sides in its own mean paint instead (`HouseKitParts.disc()`): its own points say whether it is round, so no list names it, and it turns in the same mesh. The iron straps and the brass knob of a hobbit leaf are surfaces of their own (`trim`, `accent`) in the shared `iron` and `brass` of `materials.json`; they turn with the boards and are not drawn far off.
A kit leaf modelled with no handle gets one from `data/house_kit/leaf_rings.json`: where the plate stands on the leaf and the same ring as rows. `WayLid.hang_ring()` lays it on both faces of the leaf itself, so it turns with the leaf, and keeps it round on a stretched leaf. Only `bree/door-leaf` has such a row; the other leaves are modelled with their own.
The builder of an authored house may choose other fittings for its leaf: `stepped()` lays squared dark straps and plates that step, `rosettes()` a slim bronze rosette with a drop ring over the leaf's modelled pull and the same on its other face. A row may name its `material` and `colour`; without them it is iron.
`data/house_kit/room_leaves.json` holds fittings for one room's house only, where several rooms share the design: the forest shelter (117248) has a weathered cloth tacked under the straps of its moving leaf (`cloth()`). `HouseKitCrown.room_leaf()` adds them to the leaf row as the house is laid. The plank leaf the way draws itself wears the same rows when one stands inside (`hang_fittings()`), on its outer face and under its own straps.

Caves, mines and ships are in no row. The wall kits under the older lids keep their dwarven, elven, Numenorean and orcish meshes. Their
placement moves to the plan. `--json=FILE` writes every place with its rooms, people, building type and frame.

## Inside and outside are two sizes

The user, 2026-12-31: "The sizes of the inside do not match one to one the sizes of the outside. We can use the space". And: "it is about the
concepts of how this is done". For every house, new or redrawn:

- **Outside** a house is as big as its street, its land and the lore allow.
- **Inside** an instance is a space of its own, sized by its use: all furnishings, also those the game adds, a clear place to arrive, a clear walk to
  every way, stair and hatch, the figure in sight of the normal camera, and real wall beside doors and windows. It may be larger than the outside shows.
- They stay one house: the same walls, roof, kind of windows, door and chimney, and the ways join where they should.
- **No fixed ratio and no one size for all.** Words such as "tiny" or "large" place a room among comparable rooms, never below what its use needs.
- An unusual size needs evidence: the words quoted, or a reason. What fails is flagged before a batch is approved.
- Rooms that share one physical space, and buildings of several rooms, are designed as a whole: shared walls, thresholds and stairs line up.

## The parts table

`data/house_kit/parts.json` says which mesh stands where. `HouseKitParts.fill()` is its one reader, for Bree, Fornost, the street
houses and single houses alike. It reads the rows of a plan and answers which rows a mesh replaces. A slot
without a file, a size out of its range, or a bay holding a row the table does not know keeps today's boxes, so nothing disappears.

| Section | A slot is | Placed by |
|---|---|---|
| `bays` | window, door: a set round an opening | the bay's `anchor` row (`<bay>/anchor`). The clear opening is what the plan's lintel and sill leave free |
| `pieces` | beam, post, shutter, door leaf, and any run | one row of the plan, a box or an `anchor`. A side given as 0 keeps the mesh's own size |
| `stacks` | chimney: head, courses stretched to fill the shaft, foot | the shaft's row. The foot stands on the roof at the `chimney_foot` row |
| `families` | per family, and in it per state (`ruined`), the fields of a slot that differ | the plan's `family` and `state` |

`hides` names the plan parts whose `back` (-Z) or `ends` (both X) no eye reaches, and those faces are not poured. It is a claim about every exported plan:
`tests/test_house_framing.py` looks for something solid behind each such face. A sill beam's back, the end of a rail (1 cm proud of the stud it meets) and the back of a
ground window are seen, so they stay.

A piece may name `surfaces` as a bay does; one it does not name takes the row's own material. A piece whose row is an anchor has no box to fall back on, so it
keeps its bold form at the far level too. `lantern` is a point of a piece where a night light burns.

**Inn signs.** `inn_sign` is an iron bracket with a lantern and a board any inn can use. A house asks for it in `bree_looks.json` (`own`, `sign`: room, side,
picture); the picture is a row of `materials.json` with `picture`. The exporter hangs it beside the one door of that side and refuses a side without room
for it. The same board hangs from the post where a room's name, description or contents speak of the inn and of its board (`SignKit.PAINTED`, chosen in
the bake by `bake/props/looks.py`).

A building may own any number of rooms and cells: slots belong to the plan, never to a room.

## The socket contract

| Item | Rule |
|---|---|
| Axes | 1 unit = 1 m. X along the wall, Y up, +Z out of the wall |
| Pivot | the middle of the slot's `made` size. An opening set: the middle of the clear opening, Z = 0 on the wall's face. Chimney parts: on the shaft's axis, Y = 0 at the shaft's top (head), the roof (foot), the middle (course) |
| Size | `made` is the size modelled, `hold` the ends that never stretch, the middle takes the rest. `size` or `clear` is the range accepted. Stretch the middle of plain lengths only, never ornament |
| Bay | 4.0, 2.0 and 1.0 wide. Wall 4.15 high for every family, plus a 0.45 `storey_course`. Family scale from `data/folk_sizes.json` goes to openings and roof rise only |
| Face depth | per family: 0.3 in the kit's own plans, 0.6 elven, 1.0 dwarven, each drawn at its full depth. `CaveKit.FACE_DEPTH` halves today's wall kits and goes when their bays become slots |
| Proud of the wall | beams 0.05 to 0.08, corner posts 0.10, sills and shutters 0.20, eaves 0.80 |
| Floor line | Y = 0 is the floor under a door. Nothing of a door set or leaf reaches below it, and both start on it exactly |
| Openings | clear width and height come from the plan or the way record, never from the mesh |
| Surfaces | at most three materials, named `body`, `trim`, `accent`. `surfaces` maps each to a row of the plan, whose material and paint it takes, or to a fixed material. No pictures in the file |
| UV | UV0 in metres, U along the grain. UV2 is the house shader's |
| Vertex colour | rgb is baked shade and wear, 1 = none, alpha 0 a fine piece the middle level drops. The game writes alpha 0 on authored parts and 1 on boxes, the flag for a shader branch that reads UV0 |
| Mesh | one untransformed node, closed, no edge open, chamfered by 1 to 2.5 cm with weighted normals |
| Triangles | beam 48, shutter 200, post 150, window 900, door frame or leaf 600, chimney part 700. One 16 m room of a house 16,000 |
| Distance | Three levels in the house's own mesh. Near: the parts. Middle, from an error of 2 cm: windows, doors and shutters without their fine pieces (vertex alpha 0 in the file marks them), relief beams as three faces, the rest as the plan's boxes. Far, from 4.5 cm: the plan's boxes, relief beams as one face. A material without fine pieces keeps its whole form at the middle level; a level no smaller than the one before is left out. A miniature never takes a near mesh: its rows are under every slot's size |
| Memory | A crown and a ground frame are only shown: indexed as the files are, with no copy kept on the CPU (`GpuReadback.add_shown`). Leaves and way-in houses keep theirs, their seats read it |
| Loading | A house poured while a part is still read carries the files it waits for (`ModelMeshes.mark`), so `StandInRenew` and the side tiles pour it again |

`tests/test_house_parts.py` measures each file against this table.

## Wide doorways

A way's opening is a fact of the way. It neither shrinks nor grows because its wall gets another family. The kits `dwarven` and `dwarven_ruined` (`data/props/wall_kits.json`)
keep their own `gate`, 1.5 m wide, for halls that were always walled. A way from such a lined hall into bare rock stands in the hall's surround, not in the rock arch, except in Moria (`from_its_wall()` and `lined_in_moria()` in `bake/edges/kit_face.py`). A second piece, `gate_hewn`, stands where the room that owns the wall is cut in living rock, so a hall keeps the
width of its rock doorways when it gets carved walls. A room is cut in rock when its masonry is `hewn`, or when its reading says so and its place is dressed: `tools/readings_places.py`
then writes `dressed` beside `worked`. `dressed` changes no wall, ceiling, pillar or stair, only `cut_in_rock()` in `bake/edges/kit_face.py` reads it.
The kits `elven` and `elven_house` follow the same rule: 1.7 m for walls that were always built, `gate_hewn` for a hall in living rock. Where a kit has an open arch (`gate_open`), the wide piece stands
in for that too, and the way stays an open arch.
`wide_open_ways` in the same file gives the wide arch to every open way without a door as well. It is off.

`assets/house_parts/dwarven/gate-wide.glb` and `gate-wide-ruined.glb` are the wide pieces. They leave 2.8 x 3.4 m clear, no less than the rock arch of a cave. Their joints stand at the
heights of the wall's courses, their top at the wall's 4.15. `tools/blender/dwarven_gates.py` models them and cuts their stone out of the pictures of the kit's own walls.

`assets/house_parts/dwarven/gate-breach.glb` is no gate but a hole a cave-in left (`tools/house_lab/dwarven_breach.py`, no Blender): 4.4 x 4.4 x 1.4, clear 1.5 x 3.05 m on the walking line and about 2 m between its jambs, 596 triangles.
Its two faces differ. -Z shows the broken courses of the built wall, +Z raw rock whose sides run back into the cave's own; a doorway piece stands with -Z to the room whose wall it is in. The kit `dwarven_breach` holds it, and only a hand line `doorway_kits` lays it, never a rule: today the east side of Caved-in Tunnel 119190.

`assets/house_parts/elven/gate-wide.glb` is the elven one: 4.4 x 4.15 x 1.4, a pointed arch 2.8 x 3.6 m clear, one closed surface alike on both faces. `tools/blender/elven_gates.py` models it; the ashlar,
the frieze and the vine round the arch are laid out of the picture of the kit's own `gate-open`.
`gate-wide-leaf.glb` is its leaf, half of the pointed opening, 1.4 x 3.6 x 0.12, both faces carved: the right one of a pair, hinged on its +X edge and mirrored for the left.
`tools/blender/elven_leaves.py` models it from the same curve, so the pair closes the arch without a gap and is never stretched. The kit's own pair, made for 1.7 m, stays in the kit's other gates.
`gate_leaves` in `data/props/wall_kits.json` names the leaf made for one of a kit's gates. It goes before the leaf a door's name asks for, since no other leaf has that opening's form.
Such a leaf may list `finishes`, a colour for each metal it can be made of. The door wears the metal of the first side (a, then b) whose exit reading names a listed one (`data/door_reads.json`, `finish_of()` in `bake/edges/way_sides.py`):
the House of the Mirdain has a bronze and a silver pair of one model. A metal it does not list changes nothing, and no other leaf lists any. A secret door wears its finish like any other door; one without a finish keeps the grey of a secret leaf.
Until it is found, the covered side shows the wall. Where the leaf itself is the cover, it is drawn without its finish.

## Forts and towers of the open land

`data/house_kit/forts.json` holds one entry per place: the room words it is built from (`from`) and its `shapes`, in metres. `"$BLENDER" -b --factory-startup -P tools/blender/fort_outsides.py -- --out assets/house_parts/fort` (`--only FILE` for one) models each shape stone by stone into one GLB,
and a planked door in two hands. `python3 -m tools.house_lab.forts` then places them with their foundation, panes and door in `data/house_kit/outer/forts.json`; `--check` compares. After a new GLB run both, and `made` of its row in `parts.json` is its size.
The elven landmarks (kinds `mindon`, `elostirion`, `black_tower`, `root_stones`) are drawn without Blender by `python3 -m tools.house_lab.elven_landmarks` (`--check` compares); a shape's `props` are whole models stood in its plan.
A key is a space, or a space and one way (`space:the-last-bridge-fortress|5567:east`) where a place has more than one outside. A place with `gem` stands on a gem's bed (`GemStand`), and that gem says `plan` in `data/overlays/gems_hand.json` and has no model or curtain wall of its own.
The stones carry their wear, moss and rust as vertex tones over the scans that `parts.json` names (`fort_*`), and their distance in the tone's alpha: up to 0.5 near only, up to 0.9 also in the middle distance, above that at every distance. The walls behind the facing stones are of the last kind, so a fort keeps its shape and colour far off.
`white-tower`, `isengard-guardtower` and `dark-tower` come from `python3 -m tools.house_lab.watchtowers` instead, which needs no Blender; its `--check` compares the stored files with what it makes. Their middle level keeps every stone of a course but not its back and joint faces, their far level only the front of each stone over a core of one mortar tone; the core behind the stones is closed at every level.
The narrow slate watch and the tower on the Fornost road share an interior planning rule. Each floor has its own entry in
`data/house_kit/watch_rooms.json`, keyed by the stable room key. Set the finish to match the exterior. Place each opening by
its distance along the interior wall from the centre of the room. Keep the outside width of the slit and let the splay widen
toward the room. The indoor span follows the playable floor. Reserve the entrance wall for its gate and flanks. On the slate watch the two exterior
recesses above the gate are blind, leaving six high slits across the other three faces. A face without listed windows
stays solid. The same floor has to look the same from the floor above and from the foot of the stairs.

Generate `tower_bodies.json` with `python3 tools/house_lab/tower_bodies.py` against the matching map and world. Assign only
the solid boundaries the body fills to `held_by` house in `sides_hand.json`. Leave every exit to the way system. The outer
leaf carries the outside room and direction as its `way` so it shares the inner door's state. Verify both faces, then check
the remaining old wall entries against the baked pieces before changing the exceptions list.

A gate is always an opening in a block or a wall, and a hidden way is never drawn or written there.

| Shape | Triangles near, middle, far |
|---|---|
| `old-watchtower` | 4,188, 2,592, 880 |
| `ranger-house` | 10,336, 6,616, 568 |
| `lone-lands-walls`, `-keep`, `-yard` | 55,882, 28,964, 9,080 together |
| `river-fort` | 14,012, 7,324, 2,708 |
| `rohan-watchtower` | 12,684, 6,756, 1,408 |
| `isen-eyot-forts` | 8,388, 2,596, 1,216 |
| `white-tower` | 8,756, 5,726, 2,886 |
| `isengard-guardtower` | 6,456, 4,488, 1,312 |
| `dark-tower` | 16,264, 9,914, 4,842 |

`tools/house_lab/old_stone_parts.py --out assets/house_parts/old_stone` models the stone of the rooms: `wall` 298 triangles, `wall-half` 130, `wall-slit` 568, `wall-broken` 740, `gate` 1,076, `corner` 294, `battlement` 488, `battlement-ruined` 620.
The kits `old_stone` (windows only where a side looks at the open), `old_stone_blind` and `old_stone_ruined` in `data/props/wall_kits.json` name them, and `stand_ins` says which old kits they replace in a place ([bake rule 5.14](../contracts/bake-rules.md)).

The bake levels the land under the plan's own size: `building_fronts.plan_boxes()` reads it from the built file of the forts and towers (`data/house_kit/outer/forts.json`) only, for every plan there with a `door_foot`; the homes of `outer_crowns.json` are not read by it (the bake stands those at their hand's own box). The footing of a plan with a plinth of its own is that plinth, sunk to the lowest land under it plus the game's foot sink (`ModelFooting.lay_foot()`); only what lies under the floor goes deeper, and a course above it keeps its built height. No crag of rock goes under it besides. A plan's new size therefore needs a bake before its foot meets the ground all round.
What a plan holds under its doorstep is its `plinth`, which the footing leaves out: the doorstep stands on the ground and the plinth goes down into the slope. A plan on a gem's bed is sunk by the bed itself and has none.

## The flets and the rampart of Caras Galadhon

`tools/house_lab/lorien_parts.py` builds the parts in `assets/house_parts/lorien/` without Blender (FEAT.751): `python3 -B -m tools.house_lab.lorien_parts --out assets/house_parts/lorien`.
`tools/house_lab/lorien_pillar.py` builds there the pillar of the guard posts in three pieces: a root-footed mallorn trunk 0.72 thick with a silver band, a fluted shaft 2.0 high whose ribs turn one eighth, and a head of upswept boughs.
`tools/house_lab/lorien_shrine.py` builds in the same folder the woodland shrine and its hanging glass, a reed curtain and a narrow ring of boards round a crown flet's trunk; `data/props/aloft_tree.json` says which room stands which.
A body is kept out of each placed part's own box (`stand_clear.gd`), so the open shrine is several parts: each column and each span of its railing stands alone, and its floor apart. A part listed under `passable` is walked through.
The bole and the crown are cut from the installed mallorn, 1.6 times as large; the bole is thicker and rounder up to 26 m. The deck stands beside the bole, one room of 16 m, on arms from it. A step rises 0.18 and turns 4.5 degrees.
The rampart is a stretch of 16 m with its foot on Y = 0 and the outside at +Z: walk at 4.5, crest at 5.62, bed of the fosse at -6.55, water at -6.12. The stretches a to d share the shape of their ends, so any order closes; each has blades of grass and a `-far` form. A shader bends them to the ring (`curved_run.gdshaderinc`).
The stretch `a` carries the gate: its skin is cut before both ends of the passage, as wide as the front (`FRONT_HALF`). `gate-landing` is all the stone (an upright front with cheek walls at each end, the lane, the landing, the bridge), `gate-frame` the timber of the passage, `gate-far` both as plain faces beyond 75 m, `gate-leaf` one leaf of the Great Gates.
Crowns change at 48 m (`mallorn-crown-mid`) and 250 m (`-far`). A tree of the forest is a real tree up to 190 m, then one of eight pictures of the mallorn (`tools/house_lab/lorien_pictures.py`), then a rolling canopy in haze.

`tools/house_lab/lorien_city.py` writes where everything stands: `python3 -B -m tools.house_lab.lorien_city` makes `data/house_kit/lorien_city.json` (land, wall, stream, trees, forest) and `data/house_kit/mallorn_frames.json`.
The second table is the short one: `frames` names each map frame the city is drawn round, where its middle lies, how far down the lawn is and which land it replaces; `flets` gives each room on a platform its bole's corner and its rail, with the room's words that call for one.
In the same table `laid` names the rooms whose floor, walls and rails are parts of the city: the game draws no floor, side or prop of their own and the bake no side piece. `gates` hangs a way's own door in a gate of the city (`WayObject` draws it, open or shut as the door is), `walks` gives the stops of one who walks between two rooms. `clear` lists the ground of the room behind the gate that the lane's inner end takes: no prop, bush or tree stands there. The wall's line, the gate and the bridge follow from the middles of the rooms 21954 and 21955 (`BRIDGE_ROOM`, `GATE_ROOM`): a room's middle lies at its whole coordinate.
`MallornCity` (a child of `InstanceSurround`) draws the city for those frames, `MallornFlet` the deck, arms and rail of a room; `CityBatches` reads the table on a thread. No bake is needed for any of the three.
`tools/house_lab/lorien_rooms.py` builds the single pieces that a room of the city names, in `assets/house_parts/lorien_rooms/` (kit `lorien-rooms-1226`); the hand lines of `data/overlays/readings.json` place them.
`tools/house_lab/lorien_grounds.py` builds the steps, the garden walks, the pavement of the bonfire and the weapon rack in the scanned materials of the city:

| Piece | Where |
|---|---|
| `lorien_harp_statue` | the middle of A Vibrant Clearing 21975: the harp of Rivendell without its herb boxes, on a stepped plinth |
| `lorien_marble_harp` | off the paths of Golden Forest 22011 |
| `lorien_bronze_bells` | Below the Bronze Bells 21970: a tree of its own, since no tree of the forest stands at that room; its bough reaches for the path |
| `lorien_bonfire_stones` | the middle of Clearing 21999, under the fire: a round pavement of worn flags 6 cm high, so one walks over it; the fire is `outpost_campfire_logs`, its flame part of the model |
| `lorien_twin_thrones` | the middle of the Hall of Celeborn 22021: the trunk, the living bough and both thrones are one piece, so the words' own `column` and `throne` are suppressed; its kind is `tree`, whose footprint keeps figures out of the trunk and off the dais |
| `lorien_instrument_screen` | north and west side of the Flet of the Bards 22528; an open flet has no wall to hang them on |
| `lorien_armour_shelf` | south and east edge of the Flet of the Armourers 21983 |
| `lorien_dye_buckets` | the back of the Tailors' Flet 22028, away from the ladder |
| `lorien_garden_knot`, `lorien_garden_fields` | the whole floor of Galadriel's Garden, 21958 and 21965: gravel walks edged in marble in a knot, and trodden walks in winding arms. Clumps of elanor and niphredil stand between them (`tools/house_lab/lorien_flowers.py`, kit `lorien-flowers-1230`: cupped stars, nodding bells, buds and leaves, under 500 triangles a clump), each a hand line of the kind `bush` (`flowers` shifts its model aside); `flower_spots()` finds their places. The words' own `flowers` are suppressed, since they would lie on the paths |
| `lorien_hill_stair`, `lorien_hill_steps` | on the path of 21969 (eight treads) and 21963 (four), only where the `hillside` of `space:lorien` climbs: each tread is level with the ground at its back. Their origin is the front edge of the foot (`foot_at_origin` in `imported_pieces.json`), so a line's `at` names the foot |
| `lorien_mirror_walk` | At the Mirror of Galadriel 21967: a gravel walk edged in marble, from the foot of the bridge 21966 on its line, into a ring around the basin |
| `lorien_weapon_rack` | twice by the table of Peleryn of the Guards 21957 |
| `lorien_round_table` | the Talan of the Council 22019, with eight `m3_elven_chair`; each chair has a line of its own, so each keeps its floor. The table also in 22030 and 22033 |
| `lorien_reading_table` | the Great Library 22020: three tables among four ranks of `forlond_lore_bookcase`, two cases back to back so books show on both faces |
| `lorien_flet_table`, `lorien_flet_bench` | the homes 22029 to 22032, with `m3_elven_chair` |
| `lorien_rope_planks`, `lorien_rope_rail` | A Flet 22031, at its east, south and west way: planks and a rail on either side, each a line of its own, so a figure can stand between the rails. The decks of neighbouring platforms touch, so the bridge lies over the seam |
| `lorien_silver_inlay` | the boards of On a Great Talan 22023 |

A platform's rail opens at each way out. A bridge carries its curve in the deck: no part of the city is an arch, and the gate is post and lintel.

## The houses of Rivendell and the Grey Havens

`tools/blender/rivendell_parts.py` models the Last Homely House in cream stone and pale oak (FEAT.407, ADRs 0174 and 0548). Two pointed arches interlace inside each round-headed window, with a ring and leaf in pale wood. The balustrade stays white where the room text specifies white stone. The `--finish havens` option builds the Grey Havens bays and balustrade in `assets/house_parts/grey_havens/`, with cooler worn stone, silver-grey wood and a wave pattern.

`places` in `data/props/wall_kits.json` says who wears them ([bake rule 5.14](../contracts/bake-rules.md)): in Rivendell `rivendell_house`, whose inside partner `rivendell_panel` is the wood, in Harlond and Forlond `havens_house`, stone on both faces. The pale boards of `havens_timber` are a street's face only: its inside partner `havens_panel` is the white stone, so a room under a roof shows boards only where its own words say wood.
Every bay of a side that looks at the open has a window; a wall between two rooms has none. A room whose own words name another material keeps it, and a home (terrain INDOORS, not a room of a larger building) whose words say it is built of wood is wooden outside too (panels or furniture of wood are not enough). The river path, the northern entrance and the tree houses of Rivendell, the White Ship and the coast beyond it have an empty row and stay as they were.
The closed edge of an open room there gets the kit's balustrade (`rail`) where the room's words name a balcony, balustrade or railing and no other material for it, also on the edge of a town with a low wall, hedge or fence (`side_kits.railed()`). A hand sets one on a single side where the words
name a railing the rule leaves out (iron, oak) or no place row gives one: `side_kinds` `{"kind": "railing", "make": "rivendell_rail"}` (`havens_rail`, or `rivendell_dark_rail` where the words call it dark, or `rivendell_trellis` where they name a carved trellis), under a roof too (`kit_face.crest_of()`). A hand's rail stands past the side's ways too, on a stretch no other room shares, also where the face is the front of a house that ends there (`side_frames.rest_edge()`).
Doorway, leaves, corner post and pillar are the same stone and wood (`gate`, `door-leaf`, `corner`, `pillar-foot`, `pillar-shaft`, `pillar-head`, `tools/blender/rivendell_doors.py`): the pointed arch, the carved band and the pair of leaves of the kit `elven`, with its
opening, its box across the wall and its seats, so no side moves when a kit takes them. Plinth, carved band and cornice of the bays run on over doorway and post. Only the wide doorway of a hall in living rock is still the grey `elven/gate-wide`; no room of either place has one.

A way whose rooms say "a small arch" or "a low archway" stands in `gate_small` (1.8 x 2.4 m, Grey Havens), one whose words say "archway ... carvings" in `gate_carved` (1.7 x 3.3 m, Rivendell), chosen by `door_look.arch_form()` and laid by `kit_face.wanted_pieces()`; both sit in a full wall, never alone: the two ways the user named (`kit_ways` of `tools/place_by_hand/house_exceptions.json`, each with the city's wall kit) lay one in a whole wall of that kit, and any other small or carved arch of the two cities keeps its own wall and gate. `tools/blender/rivendell_arches.py` makes each under 2,000 triangles; their distance levels are the import's own (`generate_lods`), as for every kit part.
The three rows say `even`: a front of smooth plaster is one coat, so its bays, doorway and posts are all drawn in one tone, where rougher kits take one of the `WALL_SHADES` for each piece.
A bay's end tucks in behind its front edge (`TUCK`): neighbours overlap by 2 %, and an end standing square on the front shows through the next bay's face as a hairline.
`pier`, `arch`, `balustrade-post`, `band`, `band-corner` and `eave-strut` are laid by nothing yet: the bake has no fact that says a court's walk is roofed.

## The elven battlement

`python3 -m tools.house_lab.elven_battlement --out assets/house_parts/rivendell` models the parapet of the Elves' stone towers and wall walks: `battlement` and `battlement-ruined`, 4 long, 1.35 high, 0.6 thick, with eight pointed lights, a colonnette between them, curved merlons under a swept coping and a leaf on each. They are closed and carry the stone picture and relief of the Rivendell `band` (`tools/house_lab/stone_skin.py`). `bake/side_pieces/battlements.py` gives it to the elven, Rivendell and Havens kits; Caras Galadhon keeps its own.

## The ruined carved walls

`python3 -m tools.house_lab.edhil_ruins --out assets/house_parts/rivendell` models the Elves' walls of Ost-in-Edhil after the fall, in the stone of the Rivendell houses (`tools/house_lab/stone_skin.py`): `ruin-wall` (cracked, with its arcade and frieze), `ruin-wall-broken` (the top fallen in the middle, both ends whole), `ruin-wall-window`, `ruin-wall-half`, `ruin-gate` (a pointed arch 1.7 wide and 3.6 high) and `ruin-corner`, each in the measures of the Rivendell bays. The three `elven_edhil_*ruined` kits wear them. The words of Ost-in-Edhil speak of granite bricks arranged one on top of another, never of plaster, so every piece is coursed: the engine lays the courses of the intact bay walls over every upright face of the six (`DETAIL_RUIN_ASHLAR`, `side_kit_draw.gd`), niches, gate and corner included. A gate's depth is fitted to the walls beside it (`doorway_fit`), in the game and in `missing_parts_view.py` alike. Their gates hang the Rivendell leaf weathered: `finish` on a kit's leaf entry is written by the bake into the door's row (`finish_of` in `bake/edges/way_sides.py`) and draws the leaf's own picture grey and dulled (`WayLid.finished`), where the intact houses keep it as painted; the cover of a secret door not yet found is drawn without it.

## The inside walls of Bree

`assets/house_parts/bree/` holds the walls Bree's plaster and timber houses wear inside: warm lime plaster in an oak frame, its posts, braces and plates as wide as those of the outsides (`tools/house_lab/framing.py`), in the same scans. `blender -b --factory-startup -P tools/blender/bree_wall_parts.py -- --out assets/house_parts/bree` models a wall, a half wall, a wall with a shuttered window, a corner pier, a square doorway (2.0 wide, 2.7 high, 1.28 deep, so it covers the ends of the walls beside it) and one plank leaf of its pair. The same five wall pieces stand there as `board-*` with upright planks in place of the plaster (`wall` 480 triangles, `gate` 1,432). `data/props/wall_kits.json` names them as `bree_house` and `bree_board` (now and then a window), `bree_blind` and `bree_board_blind` (none). `python3 -m tools.house_lab.bree_stone_parts --out assets/house_parts/bree` models three more in the same measures, with the same door leaf: `stone-*` (coursed grey-brown stone, `bree_stone` with a small high window, `bree_stone_blind`), `footed-*` (stone 1.52 high under a lime and timber frame, `bree_footed`, no window) and `brick-*` (the red brick scan over a stone foot, `bree_brick`). A house gets one by a hand `wall_kit` on a room of it, where its words fit; `tools/place_by_hand/bree_house_walls.json` lists every house with its words: 18 in plaster, 12 in boards (the other rooms of the Prancing Pony among them), the guard tower, the Shaded Stone Building, the City Barracks and Harpstone Haven in stone, the Sorcerer's Stone Tower on its stone foot, the weaponsmith's in brick. A house whose words name no wall gets plaster. Rooms whose words name a finish wear one of `assets/house_parts/town_finish/` (below); rooms of logs or dwarven halls and hobbit holes keep their own walls.

## Hand props in the scanned materials

`python3 -m tools.house_lab.textured_props` models the Rivendell arcade window and mirror arcade of the Hall of Mirrors and the library bookcase of Fornost in `assets/house_parts/textured_props/`, each wearing one finish of `data/house_kit/materials.json`. The mirrors are the one part no scan wears: `UV2.x` -1.75 has the wall shader draw smooth dark glass that gives back the vertex colour as a painted reflection. The bookcase's shelves open on its +Z side, so a placement's `facing` is the bearing its books look at.

## The oak post

`python3 -m tools.house_lab.post_parts --out assets/house_parts/bree` models the post of the Bree and Mannish halls in three parts that stack (`post-foot` 0.3 high on a padstone, `post-shaft` 2.2, `post-head` 1.35 with its crossed bolsters and four knee braces, 1.96 across): hewn oak with chamfered edges, finish `bree_timber`. Every kit's `pillar_parts` and `LOOK_PILLARS` in `wall_kits.gd` name it. A part whose one material names a finish of `data/house_kit/materials.json` is drawn in that finish wherever a kit's mesh is drawn (`RoomTone.kit_surface`).

## The stone pillar

`tools/house_lab/pillar_parts.py` models the pillar of the Dunedain's stone, which `old_stone_parts` and `fornost_wall_parts` each write in their own finish: `pillar-foot` (0.6 high, a square plinth under rounded mouldings), `pillar-shaft` (3.0 high, three fluted drums, stretched to the ceiling), `pillar-head` (0.6, a bell with eight carved tongues under a square abacus), 1.13 across at foot and head, and a `-worn` form of each with broken corners and bitten drums. The `old_stone` and `fornost_*` kits, Tharbad's street walls and the `finish_*` kits of stone and metal name it. The faces where the three pieces stack are closed (`tools/house_lab/joint_caps.py`, also run by `lorien_pillar.py`): the shaft is narrower than the bed it stands on, and a kit mesh is drawn from one side, so an open face shows the sky through the joint. `tests/test_pillar_joints.py` holds it for every pillar under `assets/house_parts/`; the pillars of the Meshy kits and the Dwarven ones are store files and are not closed by it.

`python3 -m tools.house_lab.leaf_parts --out assets/house_parts` models the shared door leaves and timber gates, hung by the kits in `wall_kits.json`: `mannish/door-leaf` (planks, two iron straps and a ring), `mannish/gate-leaf-iron` (an arched barred gate), `timber/gate-leaf`, `old_stone/door-leaf` (the pair of the old-stone kits), `orc_camp/door-leaf-narrow` (the orcs' plain leaf), and the look gate `timber/gate`. A kit doorway whose kit names no leaf wears `leaves.plain` (`mannish/door-leaf`), and a stone or secret door `leaves.plain_stone` (`mannish/door-leaf-stone`, the same arched outline in courses of dressed stone); both rows say `single`, so one leaf fills the opening whatever its width. `tools/doorway_openings.py` reads each leaf's shape and each gate's opening from the mesh.

## The inside walls of Fornost

`python3 -m tools.house_lab.fornost_wall_parts --out assets/house_parts/fornost` models the pale ashlar of the inhabited houses of Fornost: even courses over a plinth, a string course, a square doorway (2.4 wide, 2.55 high). Triangles: `wall` 502, `wall-half` 286, `wall-patched` 790 (newer blocks, two holes filled with rubble), `wall-window` 976 (small, high, barred), `wall-worn` 1,258, `wall-broken` 970, `corner` 426, `gate` 1,000. The corner pier is 1.1 across.
`data/props/wall_kits.json` names four kinds: `fornost_blind` (smooth), `fornost_mended` (patched now and then), `fornost_house` (patches and windows) and `fornost_ruined` (worn and broken). A house gets one by a hand `wall_kit`, chosen from its words; `tools/place_by_hand/fornost_house_walls.json` lists all 42 with them. A house whose words name no wall gets `fornost_house`; windowless or unworn rooms (the soldiers' quarters, the Savoury Tavern, the Circular Temple with its tower stairs) `fornost_blind`; the Poorhouse and Olly's Tavern `fornost_mended`; the stables with their missing walls `fornost_ruined`. The guardhouse cabin (3903) has plank walls (`bree_board_blind`), the passage under the city wall (3855) the stone of its gate towers (`old_stone_blind`). The gate towers keep the older, coarser `old_stone`.

## The finishes single houses and halls name

`assets/house_parts/town_finish/` holds walls in the measures of Bree's for one house or two each, where the room's words name paint, cloth, soot or fittings. `python3 -m tools.house_lab.town_finish_parts --out assets/house_parts/town_finish` models all of them; `KINDS` there lists each with its colours. The kits are `finish_*` in `data/props/wall_kits.json`; blue and green plaster, the hangings and the mahogany are pairs: the hand row names the outer kit, plain towards a street, and its `inside` (`finish_*_inside`) is what the room sees, as in Rivendell. For 117079, 117613, 117682, 117691, 117701 and 117702 the hand kit is the interior. Its `outside` supplies the street face, posts and gate, including at the covered market and the pier. Both sides share the green boards of 117690 ("on both the inside and outside"), the wool of 117693, the logs of 117706, the bare planks of 117649 and the gaps of 3859.

| Kit | House |
| --- | --- |
| `finish_blue_plaster`, `finish_yellow_plaster`, `finish_green_plaster` | Rope Carver's Store 117655, Harry's Manor 117691 (dark planks on its western side), Seer's Lodging 117687 |
| `finish_blue_board`, `finish_yellow_board`, `finish_green_board` | the front room of the Prancing Pony 117079, the Planning Office 117682, A Small House 117690 |
| `finish_hedge_board`, `finish_ochre_board`, `finish_grimy_board` | Mayor's Front Office 117701 with its painted trees and hedge, Mayor's Office 117702, Bill Ferny's House 117649 |
| `finish_stall`, `finish_log_post`, `finish_wool` | the stable 117613, the sawmill 117706, the marquee 117693 |
| `finish_drape`, `finish_mahogany`, `finish_sooty_brick` | the guards' kitchen 117642, the Grand Hall of Eriador 119463/119464, the forge 117653 |
| `finish_pale_wood`, `finish_pale_wood_blind` | the elven village's houses 1592, 1593, 1598 to 1604 and 1956: slim unpainted silvery-honey boards inside and out in the `carved_wood` scan (`town_pale_wood`), a window now and then or none |
| `finish_red_plaster` | the red rooms under Tharbad 11702, 11703, 11704, 11705, 11707. The rooms of a space with no walls of their own words wear the kit of its lowest room with a hand line, so 11614 states the sewers' own `numenorean`. A wall between two rooms is one piece: 11701 sees its north wall red too. The leaf is red plaster and so is the frame of the doorway, flush with the wall, for the hidden door of 11704 |
| `finish_gapped_board`, `finish_silver_stone` | Fornost's animal market 3859, Arvedui's Memoir Chamber 119654 |
| `finish_oak_panel` | the Waiting Room 11568 in Tharbad: panels in frames from floor to ceiling, its `outside` the street wall of the town |
| `finish_rust_tube` | no room now: the Tube under Tharbad, 11677 to 11680, 11698 and 11699, is a round bore of the cave shell in its rust surface (`data/cave_shell_pilot.json` `tunnels`, MAPEDIT.1837) |
| `finish_mould` | the Long, Low-Roofed Tunnel 11617, 11618 and 11621: walls that curve in at foot and head, grey-green with mould; keeps to its room |
| `finish_old_brick`, `finish_mossy_brick` | the Dead-end Tunnel 11619 and the Intersection 11684, whose green and black doors the kit names too; the shaft 11620 |
| `finish_smooth_rock`, `finish_black_rock` | natural rock cut smooth, no courses or joints, edges rounded at corners and doors, each with a pair of plain slabs of the same rock as its door leaves: the oddly smooth chamber 119134; the smooth, well-proportioned passage 8135; the black Dunland corridor 60224 to 60227 and 60229 to 60233, and its closet 60832. Each needs a hand `wall_kit`; these kits and `finish_mould` keep to their room (`keeps_to_room` in `wall_kits.json`): a neighbour in the same space never takes them from the group |
| `finish_black_stone` | the courses of `old_stone_parts` recoloured to a near-black of no brown, in the `black_stone` finish (no soil, no foot grime), the joints near black too (`DRESSED` in `town_finish_parts.py`: wall, half, gate, corner and pillar; one arched plank leaf, `mannish/door-leaf`, fills the arch), for black stone or marble the words call laid, built, constructed, crafted or in blocks; hewn and natural black rock keeps `finish_black_rock`. A rule of `retired.rules` chooses it, no hand line |
| `finish_black_stone_white_mortar` | the same kit with white joints in the wall, half and gate (`MORTARED`), for black stone whose room's words also say white mortar |

Not drawn: the grey stone north wall of the Planning Office, the wide south opening of the stable (its stalls stand on all four sides, not two), the clay back of 117690. A missing plank of the barn is a dark gap, not a hole one sees through.

What a kit cannot say, because it dresses all walls alike and shares its corner piece, stands as single pieces, each in one room by a hand line of `data/overlays/readings.json`. `python3 -m tools.house_lab.town_room_parts` models them, painted by `beorn_paint.py`: a prop is not drawn in the kits' scans and shows no vertex colour, so its tones lie in a small picture inside the file.

| Piece | Room |
| --- | --- |
| `town_marble_curve` | the two curved corners at the north end of Arvedui's Memoir Chamber 119654, white marble with black and silver specks. Its murals, portrait, plaque and pillars come from `data/props/murals.json` and the words |
| `town_canvas_corner`, `town_hammock_stand` | the marquee 117693: a canvas over each corner makes eight sides. Hearth, hammocks, bed and chair stand by hand too, since the corner places of the words lie behind the canvas |
| `town_red_pattern` | the north wall of the Mayor's Office 117702 |
| `town_coach_shed` | the coach shed at the city wall west of West Alley 119658 in Tharbad, its painted timetable above the door |
| `town_pigeon_holes` | seventeen, side by side, line the four walls of Tharbad's Mail Office 11566 from floor to ceiling. The desk stands by hand too, since the room is 8 m wide |
| `town_knife_wall` | the north wall of the Humble Workshop 11580 |
| `town_blue_tapestry` | the east wall of the Waiting Room 11568 |
| `town_blood_streaks` | the walls of the Black Blood Alley 11515 and 11500: streaks without a backing |
| `town_damp_cracked_low`, `_tall`, `_wide` | the Muddy Cellar 93650: broken patches of damp with fine cracks and a little mould, without a backing. Each patch is parted at the joints of the wall stones behind it and starts from their own colours, so it fits only its place on the wall |
| `town_mould_spread`, `_climbing`, `_scattered` | the Small Laboratory 93834: scattered patches of discoloured mould on the mortar, without a backing. Made like the damp, only weaker and slightly greener: parted at the joints and coloured from the wall stones behind, so each fits only its place on the wall |
| `town_seepage_forked`, `_single`, `_row` | the Hall of the Assassins 11639: hairline cracks with narrow trickles of water below them, without a backing, parted and coloured like the damp. All nine are modelled once each, since a hand line can neither mirror nor turn a piece on its wall |
| `town_weapon_heap` | the north-east corner of a Small Yard 11555 |
| `town_armour_wall` | the wall behind the counter of the Armoury 11497 |
| `town_drain_pipe` | the south wall of the channel under Tharbad's East Gate 11590, sewage falling from it to the water |
| `town_window` | the north wall of Tharbad's Reception 11559 |
| `town_dock`, `town_canoe` | the Small Landing 11640: the dock stands dry at the south wall beside the arch to the water, two canoes before it |
| `town_gobelin_murder`, `town_gobelin_death` | ten hang on the four walls of the Hidden Pit 11676 |
| `town_withered_tapestry` | four in the Narrow Corridor 11589 |
| `town_back_door` | three padlocked back doors in Chapman's Lane 11578. They are pictures of doors: no way leads through them |
| `town_sewage_*` | still sewage in the sewers of Tharbad (FEAT.800): a whole floor (11697; deeper 11687, 11688; sloping 11689), a dry shore on one side (11672, 11690, 11692; deeper 11698), round the platform of 11673 and the landing of 11671, a stream (11678, 11709), a pool (11699), a pool with a dry bank in the south-west (11670). A look only, 7 or 15 cm over the floor: nobody swims or wades, the terrain stays INDOORS |
| `town_chute_water`, `town_chute_lip`, `town_snagged_rocks` | the Watery Chute 11695: water curling down the inside of the way down with running strands that wind over it (`water.swirls` of its row, laid by `model_water.gd`), a broken lip round it, and pointed rocks with torn cloth away from the middle. The way itself and its steps stay as they are |
| `town_packed_fall`, `town_blood_pool` | the End of the Corridor 11720: packed earth, stones and broken beams close the east end up to its hewn roof, the blood lies at the foot |
| `town_blocked_end` | the West Corridor 11721: large fractured blocks with dark joints close the west end up to its vault |
| `town_round_wall`, `town_round_wall_arched`, `town_chamber_ceiling`, `town_rough_boards` | the round chamber 95746: four quarters of one smooth wall, two of them open at an arch, a flat ceiling at 7.6 m with the square opening, and planks over a part of the south arch. Each quarter fades with the wall behind it |
| `town_low_dome` | the vaulted room 102444: a ceiling 3.2 m high in the middle that curves down to 0.4 m on all sides, drawn from below only |
| `town_empty_bracket` | the corridors 93648 and 93833: a wrought iron torch bracket with nothing in it. It gives no light |
| `town_ceiling_beads`, `town_ceiling_beads_few` | the ceiling of the corridor 93648: drops of water that hang and do not fall |
| `town_mica_band`, `town_mica_ceiling`, `town_mica_floor` | the end of the corridor 93833: smooth grey slabs with small flecks of mica high on every wall, on the ceiling and on the floor |
| `town_sewer_landing` | the plank landing of 11671, from the middle of the pool to the dry south |

Three door leaves of the sewers are painted by `door_leaves` of the room, a phrase that a `named_leaves` row of the kit `numenorean` answers: `burnished black metal` (93833 south), `green wood` (11684 west), `black wood` (11684 south). A hidden door never takes a named leaf, so the red door north of 11684 and the iron ones of 11675 and 11676 keep the kit's own.

A sheet of sewage stands at the middle of its room, `[0, 0]`: any other place in a cave is moved clear of the rock. Its top stays under 25 cm, so that nobody is kept from standing in it (`StandClear.LOW`), and over the 5.6 cm of the puddles the readings strew. The banks of a cave rise out of it. No sheet may lie over a way in the floor: it would hide the way after it is found (ADR 0504), so the sheet of 11670 leaves a bank there, irregular like the other shores, and closes again before the open side to 11671, where the water of both rooms meets.

A piece on a wall stands at the wall's drawn face, not at the depth of its model: a kit wall is laid at half its depth from the line of the side (`FACE_DEPTH`). The room that owns the wall (`side_kits.owner_of()`; between two rooms of one kind the one named first in the side's key) sees that half (0.3 in the town kits, 0.325 with a window, 0.5 in `numenorean` and `mannish`); the other sees the lining, 0.15 (`LINING_DEPTH`).

A floor place of a hand line is stretched with a room of more or less than one cell, the piece is not: metres are divided by the room's cells. Figures keep clear of a placed piece by its kind's footprint, not its shape, so a building takes a kind of its size (`barn`, `hut`); such a kind stands its piece some way ahead of `at`, which the line counts in.

## The streets of Tharbad

`streets` in `data/props/wall_kits.json` dresses the walls of Tharbad's own space, and no space inside it (the dungeons, the warehouse, the yard): the closed stone sides of its open street rooms, and the walls of its roofed buildings, whether a wall one owns between two rooms or a lone wall. A house named in the row's `houses` gets `tharbad_house` (stone with window pieces), everything else `tharbad_town` (the same stone, no window, tinted to the town wall), so a side that is the town wall, or has open air, rock or another wall behind it, never carries a window. `keeps` names the two river gate rooms (11590, 11598), whose walls stay as they were. A new house of the town is named in `houses`; nothing else changes. The twin in `found_gd` reads neither table.

Both kits lay `street-gate` (`tools/blender/tharbad_wall_parts.py --part street-gate`: two piers under a flat lintel, a square opening 2.0 wide and 3.0 high, 0.6 deep, centred on the side line) for their gate. The Chief of Thieves' mansion wears `tharbad_town` through a hand `wall_kit` on 11568 (`tools/place_by_hand/tharbad_yard_kit.json`; the field is `wall_kit` in `overlay_schema.gd` and `overlay_check.py`), so its rooms 11568 to 11572, one house, have stone walls and a square gate where the yard meets its door. The Old Tower, whose words tell of missing walls and fissures, wears `old_stone_ruined` the same way through 11491 (`tools/place_by_hand/tharbad_tower_kit.json`), its cellar and upper room with it. Fornost's gate towers (3863, 17855, 17857 to 17859) wear `old_stone_blind` by hand rows too (`tools/place_by_hand/fornost_gate_towers.json`). Their open tops (17856, 17860) belong to no house, and a hand `wall_kit` on such a room dresses every room of the space that has no house: they keep the city's battlement. An outer crown (`data/house_kit/outer_crowns.json`) frames the way into its space with its own wall: the edge step (`kit_face.framed()`) lays no gate piece there and records the crown's plain `opening`, and the side pieces step (`bake/side_pieces/crown_cells.py`) lays no stone on a closed border that faces a cell a crown fills.

The raised pavement of a street room follows the lane profile of `data/house_kit/street_widths.json` up to the lane's kerb. Where that leaves a plate (the kerb more than one strip width, 1.65 m, further in than the ordinary kerb at the wall, anywhere along the room) and the profile names no house at that flank in `fronts`, the flank keeps the ordinary strip: 1.65 m wide, kerb at the wall, flat on the room ground (`StreetDressing.keeps_width()`, `flank_edge()`). A flank cannot be listed by hand; rooms trimmed to their lane have no plate and are unchanged. The ground shader gets the same fact as `kept_sides`; a lane kept on both flanks is not given to it as `street_widths`.

Each file carries one material with one picture and one normal map, like the elven gate (the corner names the wall's extracted picture by `uri` and carries none, so the two share one texture): the wall drawer gives a mesh one material, so stone, window oak and pane share the picture. The normal map is worked out of the picture itself (`bent()` in `dwarven_gates.py`): carving, plaster and wood grain catch the light. How rough a part is, is one number, 0.8. The vine, the leaves and the band of the
arch are laid out of the kit's own `gate-open`, lightened to the white of the stone, and so is the fine grain of the plain stone; its soft clouds and the wood are drawn by the script. `closed_solids.py` beside it fills faces round holes and turns every solid outward.

| Part | Size | Stands |
|---|---|---|
| `bay-plain`, `bay-window` | 4.0 x 4.15 x 0.6 | as the wall kits' bays: finished face at -Z, back on Z = 0. The band (leaves, or waves in the Havens) is carved in the top 0.30. The window is 1.8 x 2.0 clear, sill at 1.10, open through the wall |
| `panel`, `panel-window` | 4.0 x 4.15 x 0.15 | the lining of the room's face, seen from -Z; the second leaves the window free |
| `gate` | 4.4 x 4.15 x 1.4 | on the wall's middle line, clear 1.7 x 3.6, pointed; its field lies 2 mm behind the bays', so the two never fight where they overlap |
| `door-leaf` | 0.82 x 3.6 x 0.12 | the right one of a pair, hinged on its +X edge, mirrored for the left; oak in Rivendell, silver-grey in the Havens |
| `corner` | 1.3 x 4.15 x 1.3 | on the corner at -0.5, -0.5, as the kit `elven` has it, no higher than the walls: a roof is seated on the highest piece of its sides, and a taller post would lift it off them |
| `pillar-foot`, `pillar-shaft`, `pillar-head` | 0.75, 2.0 and 0.9 high, shaft 0.72 thick | stacked, the shaft stretched to the ceiling |
| `pier` | 0.6 x 0.6 x 4.15 | on its own axis, on every joint of the 4 m grid. Above 2.20 a core that the arches cover, seen only at corners and ends |
| `arch` | 4.0 x 2.32 x 0.6, from 1.83 to 4.15 high | on its own axis, from pier to pier. Clear 2.8, springing at 2.20 on corbels, crown at 3.60 |
| `balustrade-run`, `balustrade-post` | 2.0 x 1.0 x 0.3; 0.4 x 0.4 x 1.15 | two runs a bay, a post over each joint of the 4 m grid; it covers the last 0.2 of the runs beside it |
| `balustrade-dark` | 2.0 x 1.0 x 0.3 | the same run in dark grey-green stone, only by hand (`rivendell_dark_rail`) |
| `trellis` | 4.0 x 1.05 x 0.3 | open carved lattice of pale stone under a rail, climbing plants with blossoms, only by hand (`rivendell_trellis`; `tools/house_lab/elven_trellis.py`) |
| `bay-half`, `panel-half` | 2.0 x 4.15 x 0.6; 2.0 x 4.15 x 0.15 | beside a way, half with half. Same profile and same stone at the joints as the whole bay |
| `band`, `band-corner` | 4.0 x 0.3 x 0.08; 0.08 x 0.3 x 0.08 | the carved leaves of the upper floor line, back on Z = 0 against the arch's face, foot at 3.85. The pattern repeats each 4 m. In an inner corner two bands cut into each other as a mitre; round an outer corner the corner piece closes the gap |
| `eave-strut` | 0.14 x 1.75 x 0.9 | dark wood on the joints of the 4 m grid, wall face on Z = 0, Y = 0 at the wall's top. It hangs 1.47 down, reaches 0.88 out and rises 0.28, where the underside of the elven eave runs |

Its green stands apart in `assets/house_parts/rivendell_green/` (`tools/blender/rivendell_green.py`): leaf cards on thin stems, at most 500 triangles a piece. All pieces name one picture, `leaves.png`,
which `tools/blender/drawn_leaves.py` draws: lobed ivy, rose leaves, full pale roses, small white blossom, herbs. The game draws them as cut-outs (`palette_cutout.gdshader`): both faces, alpha scissor, no wind.
Every piece looks to -Z and keeps to its side of the stone; the script stops if one leaves its place.

| Piece | Size | Height (Y) | Stands |
|---|---|---|---|
| `green-pier-ivy`, `green-pier-rose` | 1.95 x 4.55 x 0.57; 1.64 x 4.54 x 0.59 | 0.05 to 4.60; 0.05 to 4.59 | on a pier's axis. Fans out over the spandrel, stays off the arch's opening. Goes through to the next floor |
| `green-through-ivy`, `green-through-rose` | 1.58 x 4.59 x 0.59; 1.54 x 4.59 x 0.57 | 0.01 to 4.60; 0.01 to 4.60 | on a wall, from floor to floor. Its two stems stand at 0.12 left and right at both ends, as those of the pier and wall pieces do at theirs, so one follows the other |
| `green-wall-ivy`, `green-wall-rose` | 1.58 x 3.35 x 0.57; 1.59 x 3.71 x 0.54 | 0.01 to 3.36; 0.01 to 3.72 | on a wall, thinning out at the top: on the ground, or on an upper floor over a pier or through piece of its kind, never by itself |
| `green-hang-eave` | 1.61 x 2.12 x 0.42 | -2.12 to -0.00 | hangs from the top of a wall (Y = 0) |
| `green-hang-rail` | 2.09 x 1.88 x 0.49 | -0.61 to 1.27 | over a balustrade run, on the run's own pivot, hanging out over the edge |
| `green-post-a`, `green-post-b` | 1.11 x 2.21 x 0.51; 1.05 x 1.54 x 0.52 | -0.93 to 1.27; -0.28 to 1.26 | on a balustrade post's own pivot: ivy, rose |
| `green-bed` | 1.20 x 0.48 x 0.85 | 0.00 to 0.48 | a flat bed round the front of a pier's foot, on the pier's axis |
| `green-box` | 1.38 x 0.55 x 0.51 | 0.00 to 0.55 | a low stone box against a wall |

## Dwarven stairs

`assets/house_parts/dwarven/stair-*.glb` (`tools/blender/dwarven_stairs.py`, the stone of the kit's walls): step 2.0 wide, 0.20 x 0.30, its pivot in the middle of the tread's
top; broken step; cheek 1.0 along the flight; newel; landing 2 x 2. `data/house_kit/dwarven_stairs.json` holds the step, the widths (1.6 narrow, 4.0 ordinary, 0 = the whole side)
and the words that ask for one. `tools/house_lab/flight.py` lays a flight from rise, width and run: even steps, joints that alternate, and a landing with a turn where the run
is longer than the room, never a steeper stair. That plan is for halls whose way records a flight of its own; no room has one yet.
In the rooms of today the parts fill the way as it stands (`KitStair`, `src/runtime/rooms/kit_stair.gd`): spot, footprint, climb and the line the figures walk are the way's record, only the
drawing changes. A finished room whose wall kit is in the table's `kits` lays every straight stair of stone from step, cheek and newel, over the same solid core; rough and natural rooms,
winding stairs, slopes, wood and iron, and a model a hand names keep theirs. So does a look the room's own words ask for: where the installed model that would stand there
has a tag at the start of one of the room's words ("carved", "ancient", "cracks"), it stays; a model picked with no word for it gives way. Treads are shorter than the part's 0.30 where the footprint is (`least_tread`), cheeks and newels stand inside
the footprint, and only on a stair that goes up.

A stair that room words call broken (worn is not enough) has a hand row in the table's `broken`, one per drawn end, with the words quoted. Its flight lays the broken step on every
`every`-th tread and, on the drawing that goes up, a few pieces of step on the floor at its foot. The solid under the treads, the levels and the way are those of a sound stair.

The four elven kits (`elven`, `elven_house`, `elven_ruined`, `elven_house_ruined`) lay the same flight from their own parts, `assets/house_parts/elven/stair-step|cheek|newel.glb`
(`tools/blender/elven_stairs.py`, the stone cut from the elven kit's wall picture), with the same sizes, so the table's numbers hold for both; the table's `elven` row names them.
A room of an elven kit keeps no modelled look its words ask for (`words_keep_model`): "ancient" there is the people, not moss.
The flight's width is still the way's record (1.8 m unless the bake states more): a wider flight needs the bake's way size rule.

## Alkarambar and the outlying elven homes

The northern exit from 12343 meets the south face of Alkarambar. The hall and the sanctuary share one instance.
`tools/house_lab/alkarambar.py` supplies its exterior to `outer_crowns.py`. The two marble leaves each span 1.4 m
of the 2.8 m opening. Keep the portico clear of that opening and the pillars on either side of the way.
`python3 -m tools.house_lab.alkarambar_parts` builds the two leaves, column, pedestal, inscription and glazed panel.
The west lancet is a relief. Check both door positions and the passage to the sanctuary after a world bake.

Rural exteriors in `outer_homes.py` keep their site measurements, thatch and local timber. The elven finish adds
carved ridge pieces clear of the chimney. A hall can specify its depth before the terrain and obstacle checks.
The store of outer homes is rebuilt with `python3 -m tools.house_lab.outer_homes` and the selected space keys.

## Elven roofs

The ridge span limit includes the overlap between pieces. A shape can supply `dress_fit` values for the eave root
and verge seat. Check the dimensions of each ornament against `parts.json`, including joined roofs and the variants
for undiscovered neighbours. Out-of-range parts lose the carved mesh and fall back to their simple shape.

Outlying buildings use the same roof planner. A place can borrow only the metalwork and tracery with `ornament_of`, naming a place with its own `ornament`. Its tiles, shape and special ceilings remain local. The stable room keys under `keep` leave a whole cluster to its existing cover. This keeps house gables off the earthen tunnels on the coastal path and the stronghold parapet.

An elven house drawn small on open land can instead stand as one fitted plan. Its `walls` entry in `plain_houses.json` names the source place for the elven roof and the frame and shutter colours. `tools/house_lab/elven_fitted.py` seats the roof on the measured wall top and retains the fitted plan's openings, plinth and chimney. A `window_side` uses the house's local sides with its main door facing south. An `unglazed` window keeps its frame and shutters. Regenerate these plans with `python3 -m tools.house_lab.plain_houses` and update their measured doors with `python3 tools/model_doors.py` when their dimensions change.

Elven houses that touch share a roof. `data/house_kit/elven_looks.json` defines grey slate, white tile and weathered shingles. A room's stable key in `own` takes precedence over the town's `wears` mapping for planned roofs, smaller rooms and older lids. Rivendell's shingled houses take the `broad` profile. The bridge keeps its white tile and the cottage its grey slate, both with the default shape. A shape is a profile (rise per metre of half width, sag, lift at
the eave, overhangs), its parts, sizes and gable windows. `shape` names the one in use: `gentle`, steep with a slight
sweep that eases towards the eave (ADR 0530), with plain verge boards, a triple window in the gable and a spire on the ridge's end. Beside it stand `slender` (as steep, but straight) and `curved` (low and
swept, with knobs on the ridge and curled verge feet). Foot and lift together are 0.4 m in every shape: the lip then lies in the trough of the eave part. To change, put a name in
`shape` and run `python3 -m tools.house_lab.elven_roofs`; to compare first, add `--shape slender --out FILE`.
`tools/house_lab/block_roof.py` plans a block of any outline: the longest runs of cells carry the ridges, a run that ends on another joins it, runs side by side share a
gutter. Every quarter of a cell is a slope, a hip or a valley, so a corner never gets a pyramid. The curve is laid as strips, 5 cm from it at most; neighbouring strips share their edge, with no step between them.
Each strip's row says where it lies in its whole slope (`fall`: the heights of eave and ridge, the length already run from the ridge, the way to a valley), so the tile courses and the weathering run on over the bends.
The white tile is a pale, weathered silver-grey with courses of 0.2 m (`white_tile` in `data/house_kit/materials.json`).
Where the next room belongs to another house, each house closes its own half with a wall under the tiles: whoever enters one house never sees the attic of the next.
Only rooms with nothing above them get a roof; a room under another storey has none, whatever place that storey belongs to: the baked buildings say so (`capped`, `over`).
A room whose baked walls are cloth or leather gets none either: a tent is its own cover (`roofed_rooms`).
A lower roof whose gable would stand in an upper storey's wall ends there. An eave or a gable ends on the wall where its tiles would come up through the floor of a higher room beside it.
Where that room only meets the house at a corner, the eaves run on and end at the house's corner (`clear_of_floors` in `tools/house_lab/elven_roofs.py`).
The rule is one for every people, `tools/house_lab/past_walls.py`: tiles, gable boards and timbers may pass their wall unless they come between the floor and the walls' top of a higher room beside the house. An eave
that hangs high over a hill path stays. The houses of men (`bree_crowns.py`, `city_crowns.py`) keep their gables and eaves and lose only the stretch of tiles that would lie in the room; a gable whose whole outside
face meets such a room stands plain, without its window or timber frame. A plot house carries the higher floor of each side in its design name (`bake/edges/plots.py`, `bake/edges/plots_beside.py:higher_sides`),
so `tools/house_lab/plot_houses.py` builds the roof that respects it. The name knows the side, not the stretch: a room that meets a part of that side, or its corner alone, counts for all of it. A room over the house itself is no matter of this rule but of `capped`.
`tools/roofs_through_floors.py` names every house of the baked map, of any people, whose roof still stands over such a floor.
What the older lid is made of follows the walls where they say so (`MapRoof.cover_from_walls()`); a planned roof, a kit crown, a house model and a stone roof come first.
A group whose rooms are all walled in cloth or leather gets a tent: a ridged lid in the walls' own cloth (`WallPieces`), flush with the walls, with seams at the walls' spacing, folds and a sag between them, one rise for all cloth and the same profile at every cell border, and no boards, chimney or spires. An elven group walled all in logs that states no elven roof look is thatched. A mixed group is left as its people or chance roof it.
A house the plans leave out (a half-size one, or any room without a plan) gets the older lid, whose eaves and gable ends reach 1.3 m past a free side. The bake writes each cluster's `eaves` (`eave_reaches`: a joined side, a room beside that stops the eave, or a room on the cell above shuts a side);
the game redraws them for rooms drawn in a place (`MapRoof.drawn_eaves()`, rooms beside on the same storey) and then, for every room of every older lid, shuts a side again where a room whose floor stands 0.5 to 2.5 storeys over its own floor meets the strip the overhang would cover
(`MapRoof.shut_over()`, `MapLayout.stands_over_reach()`, floors from `MapLayout.floor_height()`, so a bridge raised on the same storey counts as well as a room one storey up). The strip is the side's overhang, widened along an end only where the side at that end is open too, since only there does the roof run past the wall;
sides that a room meets over their own length are shut first; then a room met by a corner alone shuts the first side (west, north, east, south) whose widened strip reaches it, and the next side then no longer reaches into that corner. The census (`tools/roofs_through_floors.py`) measures the overhang, the verge boards and the spires of such a lid against every room beside the house with the sides the game ends with, and
`--eaves-by-ground-only` shows the sides the bake and the game drew before this rule. A room that belongs to a planned house but has no plan row of its own is left to the plan. `tests/roof_clear_of_upper_rooms_smoke.gd` asks every cluster of the baked map for its settled sides and fails on any open side whose strip meets such a room.
A wall of a worked room that stands lower than its ceiling (the wall of a half-size house beside it) is met by the ceiling's skirt over its whole height, so no slot lets the roofs beyond show. `MAX_SKIRT` still caps the skirt in natural rooms and on an open side of a worked room, where a low rail must stay open (`RoomCeiling.skirt_start()`).
The roof sits on the highest wall under it. Where a side stands lower (the next room is smaller, the ground falls), the gap is closed in the plan's `wall_head`, the plaster of the gables, as `deep` as they are, so the gable's foot reaches down to the wall. A corner post taller
than its walls does not count as the side's wall (`SidePieces.own_wall_top()`): the roof rests on the post, and the head closes the slot over the walls between;
a plan without one is timber framed and gets a beam. A building's wall keeps its full height beside a terrace: the parapet belongs to the terrace's open sides (`LOWERED` in `bake/edges/kit_face.py`).
An eave is a `profile` row: the model near by, and from about 30 m its own outline (`points`, `faces`), which stays under the tiles.
`python3 -m tools.house_lab.elven_roofs` writes `elven_roofs.json`, one row list a room with the rooms its ridge runs on to. Run it after a bake that moves
those houses: `test_house_drawers_ratchet` plans them anew and names every room whose rows are older than the map or the looks.
`HouseKitRoofs.over()` draws a lid from it when every open room of the building stands in the plan's `frame`, with the plan's size and neighbours, and leaves the older lid otherwise. Each building draws its own
share of the block, so entering one house opens only its part.
A lid the plan leaves out keeps its older model (`MapRoof.LID_KITS`), but its white tile wears the light and dark of that model in the slates' own mean colour, read from the same two tables
(`MapRoof.slate_tone`), so an old lid never stands beige beside the planned roofs. It wears what its place wears (`MapRoof.look_of_place` reads `places`, up the parents of the room's space, and a room's `own`). A pavilion's dark wood stays wood.
Rivendell's older lids keep their model's shape. `MapRoof.course_material` applies the planned roof material to the `coursed` kits, including grey slate on both rooms of the vineyard cottage. The empty look in `own` names the slate covering. Weathered shingles use `scatter` to shift the texture along the eave in patches a few metres across. Each pitched shingle face uses two texture reads, plus four relief samples within 70 m when fine ground and house detail are enabled.

**Rivendell's dress.** The `dress` rules in `tools/house_lab/elven_dress.py` use the parts from `tools/blender/rivendell_look.py`. Each roof carries a ridge crest, a finial and struts under eaves and verges. A gable opens only on a whole cell over free ground with a way everybody sees. A hidden way leaves the same closed gable with a triple window as a side without a way.
An open gable has a wall set back 1.6 m, a deck with a branch rail, slim posts, small arches under a tie beam, tracery in the triangle and one lantern that glows at night (`lantern` in the parts table).
A gable facing a neighbour has no window. Its plaster carries flush verge boards, a tie beam and tracery (`blind_gable`, `gable.blind`) unless another gable backs onto it (`backed_by`). Rivendell's eave and gable window use slimmer models through `own_parts`. Where a way opens in the middle of Rivendell's stone wall (`arcade.walls`), leaf columns and pointed arches flank the doorway and leave it free.
The block's stable key selects the crest, finial, tracery, post spacing and one of four shingle tones. Eaves reach 1.88 m or 1.3 m (`narrow`) where houses stand close together.
Each finish in `made_of` adds a surface. A dressed house has a limit of 20,000 triangles nearby and a third of that at middle distance. From afar the ornament alone is limited to 1,500 triangles (`tests/test_elven_dress.py`).

**Grey Havens.** The place's `ornament` borrows the same dress and material assignments while leaving each covering, stone gable and window in place. The roofs keep the `gentle` profile. Crests follow the wave band in the walls. Knotted finials, blue-green patina, silver trim and star or lancet tracery distinguish the harbour. The arcade fits only a centred public way through `havens_house`. The observatory keeps its glass.
The slim elven eave uses 36 triangles at middle distance per run. Its 1.56 m section starts 0.32 m inside the wall so its lip stops 0.06 m short of the 1.30 m overhang. Verge struts start at the wall centre to fit the 1 m verge.

**Players' homes.** `tools/house_lab/elven_homes.py` plans them with the place whose street they stand on: each home is a cell of that place at its own stand (`front_fit`), so its roof
joins its neighbours', closes at a shared wall, and stops at higher rooms by the rules above. A home whose ridge meets no other takes one of the `homes.forms` of `elven_looks.json` (ridge along the street, gable to the
street, a wing over the door, hipped) and one of its `rises`; the room's stable key orders them and the one least like the homes beside it wins, so a row never repeats a form and a new bake moves none. A home that
is hidden, or stands over another house, keeps to itself. A home under another room, and a garden or a path under the open sky, is planned with no rows: walls and no roof. Two eaves that would cross
where houses touch at a corner end there. The rows lie in `homes`, and `HouseKitRoofs.planned` reads them for `LegendHouse`; its lid fades like every other. The house of a home whose way in is
known stands in the reach of whoever is beside it, as other houses do (`HouseReach.house_place`).

**Rooms of one elven house.** A row of `joined` in `plot_houses.json` joins rooms of an elven place too, by the same rules (outside a town two rooms at most, two cells, one rectangle, one floor, a source and a reason; `plot_house.rooms_of_join` checks both). They stand under one roof: the
rectangle as one range, its ridge along the longer side and, in a square, from room to room; curve, eave and height are those of a whole cell. `elven_roofs` writes each room's share of it as `joined` on its roof row, beside
the roof it has alone, and `joined` and `runs_on` on its row of `houses`. Each room keeps its own lid, with a wall under the tiles, so entering one room opens its share alone. Where no ridge runs through all of the rooms the tool stops.
The game asks one question for roof and walls, `HouseKitRoofs.one_house`: a hand joined the rooms, each is under a fitting roof, and no hidden
way between them is unfound (`DiscoveryPolicy.house_parted`), whether or not the player knows the rooms. Then the rooms draw their shares, and `JoinedWalls` lays the wall between them in plain bays (its ways stay) and leaves out the pier where their outer wall runs on (`runs_on`). A pier stays where another
wall, a courtyard's say, meets the house. While such a hidden way is not found, every piece is that of rooms nobody joined, so nothing outside tells of it. The bake lays all walls and piers as before; it knows nothing of this.

Roof and walls of an elven house are the same whether or not the player knows the rooms beside it: the houses next to a known one stand too (ADR 0011). The map's loader thread reads the file
(`StartupWatch.prepared`), so the main thread never does.

The parts are `assets/house_parts/elven/` (`tools/blender/elven_parts.py`): eave run with a ribbed cove that starts on the wall's top and reaches the lip, so no gap is left between
wall and roof, its mitred corner, ridge, hip, valley, verge with its curled foot, spire and gable window.

The walls below are the kit `elven_house` of `data/props/wall_kits.json`, or the kit the place names for it. `front` names the piece of each 4 m bay of a side that looks at the open, counted from
both corners inward and begun again when the list ends; a wall between two roofed rooms keeps the kit's ordinary mix (plain bays in a joined house). `corner` is the carved pier where two sides meet.
A windowed bay left beside a way stays a half panel, and a room under the rock keeps its solid wall. A wall the room's words
fill whole with art (`solid_for_art`) is solid inside and shows blind windows outside; any smaller picture hangs between two windows (`windows`). Any kit can state both. They need a bake. The plain bay (`wall-plain`) wears the plaster of the windowed
bay (`wall`), laid by `tools/meshy/shared_plaster.py`, so the joint between the two falls on one tone.

**Ost-in-Edhil.** The surface shops and citadel use the ruined elven kits on individual faces
(`tools/place_by_hand/feat860_edhil_ruins.json`). Their carved stone bays, piers and pointed arches survive among
cracked walls and empty window openings. The market keeps more broken stone than the rotunda and gallery.
The battered rotunda entrance and the breached west face of the emporium have a 2.8 m opening.
Shared walls and the windowless council chamber have solid bays. Applying these choices by side keeps them
out of the vote for the halls below and leaves the existing white tile and open ruins alone.
A house part is drawn in one tone only when every kit that wears its file says `even`, so the three Edhil kits say it
as Rivendell's do.

## Ceilings

A roofed room of worked stone gets boards on joists only where something says house. `RoomCeiling.timber_frame` asks in this order, with the
words of `data/house_kit/ceilings.json`:

1. A reading of the roof, or the room's own words about its ceiling (`says`), decide.
2. Dwarven-made rooms keep their stone (`RoomCeiling.dwarven_made`).
3. The room's own name, or the file name of the model that stands over it, says stone (a hall, a cellar, a road): stone. A tower or a keep does not.
4. A model that stands (`house_model` of the baked room; a refused one says nothing), a kit house, or a house in the room's name: boards.
5. The names of the building's rooms say stone, or its walls are read as marble or hewn rock: stone. Then a house among them: boards.
6. The place is a stronghold: its own name is a `strongholds` word, or more than half of its covered rooms lie in the rock or are named for stone: stone.
7. Nothing says anything: boards. These are private homes and back rooms.

A vault or an underground hewn room is then given a look by the place (`RoomCeiling.own_look`, `placed_look`), never to dwarven-made rooms and never over a
stone the room says for itself (words or roof reading of stone, a painted or domed ceiling, a castle crown). Dwarven-made is the one test
`RoomCeiling.dwarven_made`: the people are in `keeps`, or no people is stated and the kit begins with `keeps_kit`; another people stated holds over a dwarven kit.
In this order:

1. Underground, a ceiling said or read as wood (a stated roof reading, or the room's own words) wins: the people's boards, else `wood_look` (`joists`).
2. Underground, with no stated worked masonry, and words that say cave, cavern, grotto, stalactites, stalagmites or an underground lake (`cave_words`; a cave-in or a cellar is not one): rough rock (`cave_look`).
3. A room of a read hall (`ceiling_hall`) keeps its stone.
4. `people_looks`: elven and silvan pale boards on pale beams, hobbit wood panels on dark beams, orc and troll rooms logs when roofed and rough rock underground.
5. A cellar or basement (`under_house`) of Men whose words name a house above it, or whose way up leads to a roofed room: boards on joists.
6. Underground, or named for a `no_house` word (road, square, passage, passageway, checkpoint, junction, tunnel, prison, dungeon, catacombs, cistern, barrow, grave, pit, tube, cellar, cellars, basement), and not a `stone_over` word: `men_look`, plain masonry.

Rooms of one hall (ADR 0190: the read halls and the open rooms joined to them by `join_open_rooms`, which compares the kind before any look and leaves out a room where the hall's ceiling would reach the floor of a room over it) share one look: rough rock
if any member says cave, else the commonest look when every member has one, else none (the hall keeps its stone). So no lake or hall changes its ceiling in the middle.

`looks` names each look: its kind, the house material of its boards, the colours of boards and beams. Plain masonry is a flat vault without ribs.
Every vault that is not painted or domed and not dwarven-made (plain masonry, or a stone vault kept by the room's words, a hall, a reading) keeps its shape and ribs
but is drawn with a small-stone picture, not modelled blocks: the boards' shader (`ceiling_boards`, one variant) maps the house atlas layer `stone` or
`rubble` by world position at the material's own metres, with its rough and bump, tinted like the room's walls. The layer is `stone` (dressed, cut or block walls),
`rubble` where the walls reading is in `rubble_walls` or the kit is `rubble_kits` (ruined); `layers` fixes it for a people (elven and silvan: the plaster layer (white_plaster) held flat by its coat and tinted with the wall's own colour (wall_rock), ribs in the same plaster).
Dwarven halls and dwarven-made places keep the vault of blocks and ribs (ADR 0186, 0190).

## Looks

`data/house_kit/bree_looks.json` holds the paints, patterns, roofs, windows and accents of Bree. A house without a plan of its own takes
each by a hash of its room, so a new room beside it changes nothing. Walls are lime plaster or weathered boards. Strong colour sits on
shutters; a wall has it only where the room's words name it. `own` holds what one house takes from its words, or keeps because the user accepted it.

## Houses in the villages

`data/house_kit/house_types.json` holds the words that say what a building is; `house_type.py` reads the names first, then the first sentence.
Where the words mislead or say only "a building", its `decided` row names the type and quotes the text it rests on, by the room's stable key.
A place that is open by its own whole text (a street, a garden) has an `open` row with its quote; `Sky` reads it as open to the sky and not indoor, so it has no ceiling, stone deck or lid. A canopy of a street corner waits for its model: it is listed in `docs/model-requests.md`, and none is drawn.
A building seen from open ground takes one of two footings (`plot_house.py`):

- **Plot**: rooms of a whole or half cell at full scale on one floor. The house is as large as its rooms and its walls are their walls, so on entering only
  the roof goes. The edge step names the design (`bake/edges/plots.py`), `python3 -m tools.house_lab.plot_houses NAME` builds its file in `data/house_kit/plots/`,
  and `HouseKitCrown.wall_plans()` stands it on its rooms like a house of Bree. A design nobody built stops the step with that command.
  A made model that has a doorway on every way out stands before it; where none has, the plot is asked before a kit house is fitted into the room.
- **Fitted**: squeezed rooms, ruins, and houses on the open land. One whole house at one scale inside the room (`data/house_kit/plain/`).
- **Whole house**: a house of the open land whose room has a frame of its own. `data/house_kit/whole_forms.json` holds one form per room, one row per
  value (wall material, colour, pattern, height, roof form, cover, pitch, ends, door, hearth, shelves, a smaller `body` with its `yard`, kind, state), each
  with its own reason: the room's words (`words`), our choice (`ours`) or a drawn prop (`drawn`). `not_shown` lists what the words say and the plan leaves
  out, and why. `rules` holds what no form decides for itself: the windows, two under the eaves and one in a gable end of a dwelling, none by the hearth, the
  shelves or a neighbour. Where a surveyed site cannot take the usual count, `window_limits` caps the unnamed lights by compass side on both faces.
  `windows` states them instead: `{"is": {"east": 1, "north": 0}, "shape": "round", "words": "..."}`. A side left out has none, and zero is an answer. A side may
  say its own shape, `{"count": 1, "shape": "narrow"}`. The shapes are `rectangular`, `narrow` (two thirds as wide), `square`, `round`, `broad` (five thirds as
  wide, in the next wider bay: a picture window) and `tiny` (square, three fifths as wide, in the next narrower bay). The sill is the same for all, the bay for all but those two. A stated window on a wall the hearth, the shelves or the next room takes is an error. Check that the corner posts stay on the measured plot.
  `window_shape` gives one shape to all windows of a house without `windows`, and to those of a `windows` that names none; `round` fits an annular casing through the wall. A `country` view shows cultivated fields by day or night, or grassland
  when `plains` is set. Only the interior has a view. The outer house keeps its normal window lights.
  `roof_cover` may name a main covering (shingle, slate or tile) and what it is mended with: `{"is": {"main": "shingle", "patch": ["brick", "plank"]}, "ours": "..."}`.
  The patches are brick, plank or another of the three coverings. They lie flush in the slope, a sunk joint round each: three on each slope, at fixed shares of its length and of its way
  from the ridge to the eave, the far slope mirrored, the materials taking turns, about a sixth of it in all (`tools/house_lab/mended_roof.py`). Eaves, ridge and hipped ends
  keep the main covering. Plank is no covering of a whole roof, and thatch takes no patches. `light_shingle` is a patch too, the same shingle paler and without moss. With `"on": "east"` only the
  slope that falls to that side is mended, in one wide section from near the ridge to near the eave; a side no slope falls to is an error.
  `chimney` names the side of a chimney that stands outside only, for words that show a stack where the room has no fire: a breast against the middle of the wall up to
  the eaves and a stack past the ridge, with lead laid round it where it leaves the roof. Its parts are none of the flues `ChimneySmoke` knows, so it never smokes, and it brings no hearth. Without `windows` its wall has
  none. It is refused on a wall with a doorway, a hearth or the next room, and where a stated window stands in its place. A hearth keeps its own chimney.
  `roof_verge` states the metres the roof hangs past a gable on the land, where the usual overhang would cross the plot's line; only a gable roof takes it. `wall_logs` and `lining_logs`
  paint the round logs of a log wall, outside and inside, so that they have the tone of the sawn boards beside them.
  `tools/house_lab/whole_record.py` holds every field a form may have and its values. The command refuses an unknown field, side, shape or value and `words`
  that are no exact quote of the room's text, and names the room, the field and the value.
  A `work_bay` belongs on the outside wall with the stove. A hanging hide frames the opening beside the firebox. It never creates a way.
  A yard gate that already owns its door keeps it. The house has a recessed passage on that side. Check both approaches with the gate open and shut.
  A small house is sized by what stands in its room. Count every copy of a numbered furnishing on its stated side. A fixed prop with an explicit
  position only takes one place. Use the baked props with the `add`, `hand` and `suppress` lines of `readings.json`
  and `layout_hand.json` on top, so a plan made before the bake that carries them still holds after it. `python3 -m tools.house_lab.whole_houses [--world DIR]` lays each form twice with the same builder (`whole_plan.py`): inside, on
  the room and its baked ways (`whole/ROOM.json`), and outside, at the size of the home's site (`whole_outside/ROOMS.json`, one file per home, read when that
  home is drawn; it takes the place of the home's own placements and `shut` list, its way and leaf stay). In a house of several rooms each doorway
  belongs to the one room whose wall holds it; a doorway across two rooms is refused. A side with a doorway may have a shut
  state, a list `shut` in the same file: the whole side laid once more as a wall without the doorway, one run of plinth and as many windows, spread as in any wall without a doorway, which
  `HouseKitCrown.shut_bays()` puts in the place of the whole side, its hall and its leaf. The rest of the house must be the same in both states, or the command refuses the house. To add a house, write its form and run the command: a new house never comes to the older drawers. It refuses
  what it cannot express and says why: a neighbour without a form, a way up or down, two ways on one wall, a leaf in a doorway the words call empty, a
  window that would stand where a way is kept back, and an outside that differs from the inside in windows, holes, wear, chimney, dormers, cover or gables.
  The accepted plan is the one source in the game (`src/runtime/houses/whole_house.gd`): it pours each side of the ground storey once per state with the
  crown's own pour, so no wall panel, corner post or foundation of the side kit stands in such a house; which state a wall has follows the window of the
  way as it is read for the viewer; and its `inside` rectangle bounds the floor, the entry, the crowd's places and the props. Nothing is put before a window.
  Round a house smaller than its room the room's floor ends in the walls (`HouseInside.floor_within()`); the frame's own land, which the bake lays
  under the whole room, is the one ground up to them, and nothing is laid over it.
  The leaf in a doorway is the way's own. A way more than 1 cm off the plan is an error. `--check` says in about 5 s whether the files still fit a world;
  it reads only `edges.json.gz` and the way records, so it can judge a bake as soon as these two are written.
  `tests/test_whole_houses.py` holds the plans, `tests/whole_house_smoke.gd` what the game builds in every state of a way. `python3 -m tools.house_lab.whole_cost [--sides]` counts the vertices of the walls; the smoke prints the time to pour them. The width of a doorway and its
  leaf stay the bake's: a narrower leaf or a doorway lower than the baked one needs a bake.
  After furnishing, `WholeHouse.settle` moves any thing that crosses the inner face, a doorway or a stair well to the nearest free place, keeping it by its
  wall, and clears the lanes from the ways to the middle only when the walk would be shut. Nothing is shrunk. Crops are not drawn in a whole house unless
  placed by hand.
- **Things of a mine's head**: `tools/house_lab/mine_things.py` makes the fence round a shaft, the platform with its windlass and the stacked ore buckets, for hand lines
  (`shaft_fence`, `hoist_platform`, `ore_buckets`); fence and platform share one middle, the shaft's, and leave the walk to its ladder free. `tests/test_mine_entrance.py` holds them.
  `ceiling` has one value, `open`: the room gets no ceiling of boards, and one sees the rafters and the underside of the roof from within, so a hole in the ceiling is the hole in the roof
  (`tools/house_lab/open_roof.py`). It needs a gable roof with gable ends and no end torn off. In first person the roof stays over one who is inside (`MapRoof.is_ceiling`); from above it
  comes off as ever. `gable_light` names the side of a light cut through the gable over a wall, one pane seen from the street and from within; it is refused where the next room stands.
- **Split boards, sign and trough of a whole house**: `splits` (`scattered` or `wide`) makes every wall no neighbour touches one thin skin of boards on posts and rails, with gaps cut clean through it, so daylight falls in
  and the floor runs on to the posts (`tools/house_lab/split_boards.py`); boards within and without only, and no hearth or shelf on such walls. `sign` hangs a trade's painted board beside the doorway of its side, on the hand
  without a window and under the eave, and is refused where the eave leaves it too low (`tools/house_lab/whole_sign.py`). `trough` stands a rusty iron trough with green water clear of every way (`tools/house_lab/water_trough.py`);
  the room's own trough is then suppressed in `readings.json`. `trunks` (two tones or more, on log walls) lets the walls stand as tree trunks side by side, `trunk_tables` cuts tables from some of them and keeps every
  other thing off their floor (`stands` in the plan), `mirror` hangs a large mirror on the wall of its side (`tools/house_lab/living_wood.py`). `wall_corners` gives the corners the colour of the walls where the street sees the house itself.
  `puddle` (`{"at": [x, z], "wide": w}`) lays standing water in a wet rim on an earthen floor (`tools/house_lab/floor_water.py`); one under a wall or before a way is an error.
  The lean-to of the practice yard (21421) is a course of `fort_courts.json`, made by `tools/house_lab/yard_shelter.py` from the stable's west wall. `tests/test_shabby_well_pair.py`.
  `roof_kept` (`elven_roof`) leaves a home its own share of the village roof of the elves instead of a roof of its own: every piece stays as the village has it, only the gable takes the colour of the walls, and `tall` has to meet
  the roof's underside. It takes no other roof work, ceiling, sign or beams; a hearth gets a slim stack. `entrance` (`forked` or `leafed`, with the leaf of a house) carves the doorway: an arched head in the plane of the leaves, which swing
  both ways, and two forked posts or two leafed stems beside the way; all timber of the home takes the entrance's tone. `drapes` (`{"colours": [...]}`) hangs a tied pair at each window within, one colour a window in turn.
  `tools/house_lab/elven_front.py`, `tests/test_elven_front.py`.
- **A town house whose upper storeys stay** (`crown_kept`, first at the Small Bakery 3882 in Fornost): only the ground storey is drawn from the plan.
  Every row of the town crown over its seam is kept piece for piece, one storey up, and keeps its key, because the game reads the storey of a window from it.
  The walls below have to end at the seam and stand on the line of the walls above, in the same stone. To the street they carry the crown's courses, its band, its corner stones and the curbs of
  its doorway; a wall against a neighbour has none of them. A corner goes with its north or south wall, its piece of the band too, so each side stays closed when it is drawn alone.
  `tools/house_lab/kept_storeys.py`, `tests/test_kept_storeys.py`. `tools/house_lab/fornost_profile.py` writes such a form and its shared row: stone, wear and roof are read from the crown, and a new house
  gives only its key, its kind and the rooms beside it. `tests/test_fornost_profile.py` builds the six houses it is made for together.
- **Whole house in a shared place**: a room of a village or a street takes a whole house by one hand row in `shared` of `data/house_kit/whole_forms.json`, beside its form: its stable key (`rooms`),
  its `frame`, the drawer that gives the room up (`replaces`: `plot`, `bree_crown`, `fornost_crown`, `elven_roof`, `old_roof`), and for each side another roofed room touches, which rooms stand `beside` and
  whether the house `stands` `flush` or `clear`. `tools/house_lab/shared_place.py` holds the row against the baked world and refuses it, by key and room, where anything no longer fits; no piece may
  pass the line to a neighbour. Nothing is chosen by a rule. A row of two rooms is one house in two halves: `plot_house.rooms_of_join` has to allow the pair (ADR 0621), the halves have the same walls, roof and breadth, and
  each runs flush to the other. Three rooms or more go to the user first; one on several storeys and one of Beorn's or the shack's crowns are refused so far. Rooms with a `scale` under 1 get the plan at their own full
  measure, drawn at that scale (`tools/house_lab/drawn_scale.py`; `scale` in the plan, and the game takes it only where the room has the same scale). It has no file in `whole_outside`:
  the street sees the house itself. `tests/test_shared_place.py` also holds that every room has one drawer.
- **Plot on the land**: a one-room home that keeps a surveyed plot at full scale on a field. `data/house_kit/land_plots.json` holds one row per home: its `room`, the field in `front`,
  the `way` (the side of the field one leaves through to enter, so the door is on the plot's opposite wall), the `plot` rectangle in cells and the models it `replaces`. Every step takes the row from
  `outer_crowns.land_plots()` and refuses a home whose front, way or rectangle has changed. The field's stand area (`core` in `heights.json`) ends at the plot's inner line
  (`house_solve.clear_plots()`), so nobody is stood inside the house.
- **Whole room under a hill**: a room the map calls underground whose words make it a home. `tools/house_lab/smial_rooms.py` holds its walls; the same
  command writes its plan and lists it under `under` in `whole_houses.json`. It has walls only: its floor, ceiling and stair are the room's own, its outside
  stays the model on the land, and the game lays neither roof nor land for it. No land lies behind its wall, so a round window of such a room names the drawn
  view it has (`view`, for example `archet`): the shader `view_` and that name (`src/runtime/houses/shaders/view_archet.gdshader`), listed in `WindowLight.VIEWS`, day and night. A name
  without a shader stops the command. Its stair goes where the ways' rules put it, unless the two rooms' hand lines say (`place`, `exit:down` and `exit:up`, one
  over the other); the guard round the opening is a hand prop (`stair_rail`). `tests/test_smial_rooms.py` holds it.

A miniature whose shape its rooms' square walls cannot make is a **shell plan** (`data/house_kit/shells/`, named by the space's `model`): the house from
outside as one body at its own size (`PortalIcon.place_shell()`), off while the player is in one of its rooms. The plans are Bree's East Gate tower and Tharbad's Old Tower (`tools/house_lab/old_tower.py`: stone body, brick drum, corbel and brick cone of the tower from the street to the roof 11586, whose walk (`RoofWalk`) draws only the plank disc). At town scale, `tharbad_small` uses three levels of detail and leaves the bridge arches open for the river. Bree's East Gate tower:
`tools/house_lab/bree_crowns.py` writes it with the crowns, `gate_tower.py` lays the round tower (stones, iron bands, slits, sacks, open top with a
railing at 117647's floor) and `guardhouse()` the low house of 117641, 117642 and 117643. The tower stands in the south-west corner of its cell, set into
both house walls; a spur of its own stone, 6 m high, runs from it to the town wall on the cell's east side.

Bree's outer line is made of the parts in `assets/house_parts/bree_line/`. `python3 -m tools.house_lab.ring_parts --out assets/house_parts/bree_line` makes
the stone wall (three lengths), pier, arch, iron leaf, the stone slabs in and before the arch, palisade (two lengths), timber gate and post; `tools.house_lab.hedge_parts` makes the four hedge
lengths, whose leaves reach over each joint, two of a garden's low hedge and two of the clipped garden hedge of the elves (`GardenHedge`); `blender -b -P tools/blender/bree_line.py` draws the hedge's leaf picture and its normals. The stones have the
courses and tones of `gate_tower.py`. All but the hedge carry no picture: they wear the scans of the houses (Materials, below).
`tools/house_lab/ring_view.gd` stands the parts beside Bree's houses in the game's light and ground and takes pictures; `bree_ring_view.json` holds the places.

Tharbad's walls are the cut stone of `assets/house_parts/tharbad/`, made by `python3 -m tools.house_lab.city_stone --out assets/house_parts/tharbad`: calm flat blocks with recessed joints, modelled, in the finish
`city_masonry` (Materials, below). Every other course goes on through the end of a length with one tone and one face, so no joint line stands at a module's end. `low-wall` (4.0 x 1.2 x 0.6 m, body 0.5) and `low-wall-short`
(1.5 m) stand on the middle of their foot with X along the wall.
`city-wall-a` and `city-wall-b` (4.0 x 6.0 x 1.4 m, walk at 5.315 m) are the city wall of every stone ring: `city_ring.py` lays them in turn, end to end, without an overlap. `inner-face-a` and `inner-face-b`
(4.1 m high, front on z 0) are the city side below the walk: `SideKitDraw.stand_face` stands them before the plain core of a ring wall's foot when the world is drawn, not in the bake.
`gate-tower` (30.8 x 17.5 x 23.9 m) and `corner-tower` (9.9 x 9.0 x 6.8 m) are made by `python3 -m tools.house_lab.city_towers --out assets/house_parts/tharbad`, the towers of the same rings (`city_ring.py` GATEHOUSE, TOWER). The same run writes `gate-tower-front`, `-back`, `-right`, `-left` and `-floor`, the gate tower with its lid off (ADR 0600), from the gate tower's own stones.

`south-gatehouse` (14.9 x 11.7 x 7.6 m, finish `city_masonry`) and the two `south-gate-leaf-left`/`-right` (2.0 x 3.3 m each, oak with iron bands, no light between planks or at the joint) are Tharbad's south gate, made by `python3 -m tools.house_lab.south_gate --out assets/house_parts/tharbad`: two towers 5 m wide and 10 m to the parapet over a battered foot, a deep vaulted passage 4.0 m wide and 5.5 m high with a fixed timber head above the leaves with dressed voussoirs and a rib, a bridge block with a plain plaque and a lower parapet, joining the ring's wall on both sides: the passage width and the gap the ring leaves (4.2 m, its ends 0.1 m inside the towers, no kit gate piece, no lintel wall) are one row, `data/props/hand_gatehouse.json`, read by `bake/inputs/hand_gatehouse.py`, `south_gate.py` and `bree_crowns.py`. `WayObject.frame_node()` draws the gatehouse and `leaf_node()` hangs the two leaves, both named by the row of `gate_models` in `data/house_kit/bree_crowns.json`; they open and close with the way. The engine cuts their levels of detail (`ModelMeshes.leveled()`, PERF.42).
A face whose slot (UV2.x) is 0.3 has its joints drawn by the shader: UV0 is metres along the wall and up it, and the finish's `blocks` in `data/house_kit/materials.json` is the mean length and the height of a stone.

Ingrove, the Beorning village of the Vale, has its own line in `assets/house_parts/vale_village/` (gate assembly `ingrove`): `blender -b -P tools/blender/vale_green.py -- --out FOLDER`
draws the one picture (thorn and ivy mats, sprays, four blossoms, moss, grass, bark) and its normals, with the leaf stage of `bree_line.py`, and `python3 -m tools.house_lab.ingrove_props --green FOLDER` presses them into the pack (colour as PNG of 256 tones, normals as JPG of 1024); `python3 -m tools.house_lab.vale_parts --out assets/house_parts/vale_village`
models the parts. The living wall is a closed body about 3 m deep, thorns and briars outside, ivy, moss and flowers inside; its three runs of 16/3 m (three to a cell's side) share one end section and one box, so any two meet, and
the sprays across a joint are cut on it from one shared seed, each neighbour drawing the other half. `corner` is the same body bent through a quarter turn and stands as the assembly's `tower`. The gate is as wide as one run, so that one run hides it. It has no posts: two shoulders narrow the wall to the depth of its leaves, and a leaf is living wall on both faces. Each part has a middle and a far body (`_LOD1`, `_LOD2`: about 780 and 230 triangles a run against 3139) with the same closed heart, so runs of two levels still meet.
A piece's `lod` row in `imported_pieces.json` holds for whatever draws its file: `NatureMeshes` for a prop, `CaveKit.loaded()` for a wall line and a gate (`ImportedPieces.leveled_row()`).
The guardroom 9549 and the smithy 9552/103304 are log houses as the others are; the Watchtower 9550 is the tree with platform and ladder the game draws for any lone room up a tree. An open room up a tree is no roof walk of the house below it (`plot_house.roof_walk()`), and rooms at full height that fill one cell together are one plot house (`fill_one_cell()`).
`python3 -m tools.house_lab.ingrove_props` makes what stands in the streets, each with its own picture: the round stones of Bear's Way with the black bear of 9572 laid in them, the fountain's basin, the
bear trap, the training ring, the archery range, a clothes line and flower beds. They stand where the hand's rows of `data/overlays/readings.json` say.
The houses of the Beornings are the plot houses in logs: `data/house_kit/log_houses.json` gives each house its roof's axis, ends, pitch, wear and the sides that see no open air; `tools/house_lab/log_houses.py` puts
notched logs (`vale_log`), a field-stone foot, shutters and gables in the place of the timber frame, and `tools/house_lab/log_parts.py` models the logs and one thatch a house (`vale_thatch_*`), each with a middle and a far level. The middle and the far body of a thatch are closed; its near straw is open only along the cut edge at eaves and verges.
After a change run `python3 -m tools.house_lab.log_parts` and `python3 -m tools.house_lab.plot_houses NAME...`. A Beorning design that is not in the table is refused by name: give it a row and model its thatch.
`python3 -m tools.house_lab.vale_view --out tools/house_lab/vale_ring_view.json` writes the scene `ring_view.gd` draws (`--scene=res://tools/house_lab/vale_ring_view.json`). The eighth number of a view turns the
gate's leaves, `trees` stands installed trees with the game's own levels, and `CHECK piece` prints the triangles of every level.
The orc family (FEAT.753, the camp before Dol Guldur) is `assets/house_parts/orc_camp/`, made by `python3 -m tools.house_lab.orc_camp_parts --out assets/house_parts/orc_camp` on the same
part class as Bree's line (`orc_parts.py` holds the logs, lashings, hides, skulls and metal it draws with). The game makes the parts' lower levels itself, as for every kit piece.

- **Stockade**: runs of 8 m (two mixes and a patched one) and a corner crib, 6 m of leaning stakes on an earth foot. The rows `orc-camp` and `orc-camp-patched` of `gate_assembly.json` make a `ring_course` of them,
  with the metal gate: two black leaves with a dragon in blood (one leaf, turned for the other; hinge at x = 0), a timber frame, and two twisted stone pillars that differ. `orc_stake_post` is a gate post that stands alone.
- **Buildings**: the wall kits `orc_logs`, `orc_hides`, `orc_watch` (waist-high, for tower tops) and `orc_stone`, bays of 4 and 2 m and 4.15 m high, each with its doorway; the leaf is `door-leaf`. A corner of walls gets a post over the joint: `corner-logs` (bound logs, 1,096 triangles) or `corner-stone` (quoins with two rusted bands, 1,302), 1.26 across. A room asks for one by `wall_kit`.
- **Roofs**: a room whose `materials.roof` is `hide` gets the lids `lid-span`, `lid-end` and `lid-single`: hides sagging between bent poles.
- **Rail**: the crest `orc_rail`, a lashed rail at the edge of a wall walk (`side_kinds`, `make`).
- **Yard**: `orc_meat_rail` and `orc_skull_pole`.

A piece has three materials at most, so parts that need others are files of their own; the finishes are in
`pieces` of `materials.json`: `orc_timber` (weathered wood, rust, mud), `orc_iron`, `orc_rock`, `orc_hide` (hide, straw, wood) and `orc_bone`. The wood's scan is brought near a neutral grey there,
and the logs' own vertex tones make them grey, fresh cut, barked or charred.
`python3 -m tools.house_lab.orc_camp_scene` writes `orc_camp_view.json`, the camp for `ring_view.gd --scene=`. Its `growth` rows name tree and undergrowth pieces of the catalogue, drawn through `DressingLook` as the game
draws them in the wood of `tone`; the `scene-stump-*` parts serve only that tool scene.

`python3 -m tools.house_lab.missing_parts_view` writes `missing_parts_view.json` for `ring_view.gd --scene=`: the parts that
replaced borrowed wall-kit pieces, each beside its kit's wall with the doors closed and open, the pillars in rooms and the
battlements, with every wall laid as the game lays it (its face to the room, its lining behind it, stretched to meet the next
one); its `views` list holds the pictures to take.

Where a Fornost crown joins a city wall row and a house, it draws two bodies: the southern wall row is a windowless
castle-kit wall body of the south row 3863-3866 at the shared city wall height (9 m, `CITY_WALL_HEIGHT`), the staircase
tower cell 3863 included and no gap beside gate passage 3855, with a wall walk to its outer edges and its pale stone; the tower
top above 3863's storeys is the parapet of its own top room 17856. Where a stone run of the ring course stands along the row's
edge (`_ring_runs()`), that edge has no parapet of the row's: the city wall owns the breastwork and the merlons on the outside, and the
row's walk runs on to the city wall's, both 9.0 m high, as one broad walk. An edge the course does not run along keeps the row's own
battlement (breastwork 1 m and merlons 0.9 m on the south, a low parapet on the north), on the part it leaves free; the
northern house is a two-storey castle-kit stone house with a slate gable roof, upper-storey arrow-slit windows on the
sides its rooms' words name, and its own south wall on both storeys where it meets the wall row. The generator lays a
door bay in the wall of either body at every way that leaves the building from a member room, hidden ways too, on that
way's storey and at the middle of the room's real rectangle; the rest of the south wall is solid.
The city wall stands as its own piece outside the row's south face (inner face on y -13.5, walk at 9 m, its model's rounded inner
rim 0.16 m over the walk); the row keeps its north low parapet, 0.6 m over the 9 m walk, above
the house's wall top at 8.75 m and eave top at 9.17 m, leaving no slit at the shared wall. `CITY_WALL_HEIGHT` is the
height of the wall walk above the ground. A Fornost house's look (tone, storeys, roof) is chosen by its room key. The stone
wall readings of the Fornost houses 3898, 3932 and 102588 are hand rows of their own in `data/overlays/layout_hand.json`
(`dressed_stone`); `plain_houses.json` `read_walls` holds only the base table's readings.
The one city-wall height is `bake/shared/grid.py:CITY_WALL_HEIGHT`.

**A hidden way in a Fornost house.** The bays of a crown's outer walls stand as built whether or not the rooms behind them are known (ADR 0011): only a hidden way the player has not found is
closed. The bay of such a way has a plain wall of its own width in the crown's list `shut` (`tools/house_lab/shut_bays.py`), under the bay's key with `/shut` behind it, with the room and side of the way.
`HouseKitCrown.shut_bays()` puts it in the place of the bay until the way is found. No other bay has one. A house of Bree or on a plot has no such list: `HouseWays` gives it its wall.
A bay whose planned opening is smaller than the way behind it, a portal as well as a door, is cut round the way and its wall closed up to it (`HouseKitCrown._fitted_bays()`).

The rule acts in every place. `data/house_kit/plot_houses.json` holds the looks by people and wall, and `own_plans`: the towns that draw their houses from a plan
of their own, each with its reason. A house such a plan leaves out stands in its `leaves`, by the room's stable key, and takes a plot like any other. `towns` says how a
town builds where nothing was read of a house: its wall, its state, its least number of storeys, with the words that say so. `looks` states the paint, the accent or the pattern of one room's house, by the room's stable key and with its reason: only what its people and its wall have, never more than one of roof, wall and accent shared with a neighbour, and every other house keeps its look. A new place needs only the designs the step asks for. No house: an inner room, a road, a tent, a tower, a room of a castle or
fort, a room narrower than half a cell, a house with a platform on its roof or a walked roof over it, a house the parts cannot show yet (`waits`: open sides), and a place of a people whose parts are not made yet. A room nobody is known to have
built is of the people of its place. Inside, a Beorning room whose words name no walls wears log walls, not the Mannish stone kit (ADR 0568). The release check `standing_houses` holds each plot house to its rooms' rectangles, floors and ways, and each room to one house.

**Broken roofs.** A house whose words say holes in its roof, or half of it gone, wears that roof (bake rule 5.13): the mark `holed0` to `holed3` or `half0` to `half3` after the size in the design's name, the number drawn from the house's own key. `tools/house_lab/broken_roof.py` cuts
the holes out of the planes of the longest range in steps, one course high, a metre clear of walls and other holes and off the chimney, and lays rafters and broken battens under them; thatch thins out to a lip and shows rafters only. A roof half gone keeps one gable, its ridge beam sticks out.
Where no hole fits, the roof stays whole and the tool says so. The `board` of the crown is a dark board under the holes: `HouseKitCrown.shut_plan()` lays it while a room under the roof is unknown, and the lid is built again without it once all are known.
The holes and missing planks of walls are not drawn. In a corner inside lies one heap of fallen timber (prop kind `roof_timbers`, the one kind the word rules may add to a read room), except in a ruin, under a roof that never closed or that was of stone, and where the reading places
its own rubble or timber.

The house stands on the storey of its way out. A loft, bedroom or cellar drawn at the same cell is another storey (`authored_storey`), never a neighbour; a bedroom
above gives the house a second storey, a loft does not. Where the layout makes one building of a house and rooms that are none of it, the
house's `leaves` row names its own `rooms`; the others keep their lid. A room whose text says it has no windows gets none.

A roof the player walks is a room of its own over the house. `data/house_kit/roof_walks.json` holds one row a room: `form` (`hip`, `planks`, `cap` on a worn brick drum of the tower's own size (courses, a corbelled edge, no wall above the falls), `air` for a room that is only a fall), `rise`, `body`
(the storey its plain walls start at, so a cell without a house is not hollow), `beams` (a side with a timber crossing over a street), `ladder`, and `ways` (where the arrow of a way beside the roof stands).
`RoofWalk` (`src/runtime/houses/roof_walk.gd`) draws it and gives its height and its routes; figures, ghosts and the ground query ask it. The house below takes its roof from `walked` in `plot_houses.json`:
`walkhip` (slate at the kit's lowest pitch, hipped) or `walkplanks` (flat, no parapet), with no chimney and no dormer, always under the walked surface (`tests/test_roof_walk.py`). Its lid stays while a walker stands on it.
The bake lays no wall, gate or parapet on the sides of these rooms (`side_frames.on_walked_roof`), so an edge the text lets you fall from is open.
A roofed house under an open room that no `walked` row names still gets no plot house.

Rooms that are one house by their words stand under one roof only by a row of `joined`: its rooms, its source and its reason. Outside a town a row holds two rooms, which may be drawn
smaller at one scale; three rooms or more are shown to the user first (ADR 0621). They cover at most two cells and
fill one rectangle, else the step stops. The house is built as one room of that rectangle. Its design holds each room's own tiles (`1.0.1x2` covers one by two), and
each doorway, window and ground frame belongs to the room behind it. Such a house takes its look after all others, so it changes none of them. The rooms stay
separate buildings in the layout; the common house takes its plan whichever of them the player knows. An elven house of such a row takes no plot; its roof and walls follow "Elven roofs".

Inn, shop and smithy have a front (`tools/house_lab/trade_front.py`): a gable to the street, and

| Trade | Body | Sign |
|---|---|---|
| inn | two dormers, windows of many panes | tankard |
| shop | a counter under each front window and its shutter propped up over it | its trade by its name (`trades`: loaf, sword, shield, letter, leaf), else a sack |
| smithy | stone walls, never thatch, the front shutters propped up | anvil |

A way that is `covered` on either face of its way row is no doorway of the design: a player on that side must not see from the wall that a door is there. A secret
way that is not covered has its door described openly (`door_look.described_openly`, ADR 0504), and the game draws it from the start. Each face is covered or not by its own
room's words (`Doors.covers`, FIX.1508); on a hidden door without a name a doorway
or a curtain they state counts too and shows as that opening, open or with a hanging (a flap or a drapery is one), not as a door; a gap or an archway does not count (FIX.1532). Where the far face has a door of its own, a plain
one or one its words state, that door keeps its leaf and the hidden face is only uncovered. A house front is one piece, so a way that one room names and the other does not is a hidden way of the design.

**Door parts.** The name carries a hidden way with a mark of its own: `hw275x340` a hidden way in the west wall, `gwloaf` the front a trade has behind it (counter and,
with a word, a sign), only where no open way has the front. The file is then two things. Its base is the house without its hidden ways, the same bytes wherever they are;
roof, upper storey and every wall belong to it. `doors` holds beside it one part for each hidden way, and one for each set of them in one wall: that wall's ground frame
with the doorway, its windows, its counter and sign. `HouseWays.part_on` picks the part of the ways that are known by `DiscoveryPolicy.side_concealed`, so with
Discovery off always; the wall is built again when that changes. A window over the door stays, since the upper storey is the base's. A hidden way in the wall of an
open trade front stops the builder. `standing_houses` holds each hidden way to its mark.

**The painted door.** A house whose every way out is hidden has a painted shut door (ADR 0504): the mark `p` and the side's letter in the name (`pn`, `pe`, `ps`, `pw`), `painted` in the file.
`plots.painted_side` chooses its wall from the outer walls that meet a street in their middle, else any open room, by a hash of the house's key. It never asks where the hidden way is, so both may
share a wall; where one wall alone meets an open room they always do. A wall a neighbour or another room of the house touches is out, and so is one with an open counter; without a wall
left there is no painted door. The door stands in the middle, 2.75 by 3.4, or 1.1 by 2.6 on a wall shorter than a cell. The part is that wall's ground frame round a doorway, its windows,
and a leaf with straps and a ring (`tools/house_lab/shut_door.py`); a wall whose timbers the game does not draw brings the door's frame along. The gable of an inn, shop or smithy with hidden ways
alone turns to the painted door, never to a hidden one. It stays turned that way with Discovery off and after a find, though the working door may then be on another side.
Base and painted part are the same bytes wherever the hidden way is.

The game draws it while `DiscoveryPolicy.house_shut` holds: Discovery on, and every way out not known. It is part of the wall, also of a house nobody entered: no leaf that moves, no way,
label or exit, nothing to click. The pavement before it stays whole, as before every door the player does not know. That shows it is no door to walk through, and nothing about
where the hidden one is, since that side has a whole pavement too. Lamps keep clear of the painted door, and wall art of every window the wall has in any state,
whatever the player knows, so that nothing shifts when a door is found. With the first way known it goes, and the found side takes its door part. `standing_houses` holds the mark to
the way rows, and its side to the house's key, which the row of such a house in `plots` carries.

**A hidden way with Discovery on.** While it is not found, the game draws that side as one without a way: the whole wall with the house's own frame,
no opening, leaf, cover or label, an unbroken pavement, and no rise of the street to the threshold. `DiscoveryPolicy.side_concealed` is the one question; it asks
both faces of the way. A way that one side alone hides, or that the words of one room alone name, counts as known once the player was in the room that shows it. Then, and once found, the side
is drawn as with Discovery off. The street before it (pavement, trodden entry) asks that question alone. The wall asks `HouseDoor.walled_up`, which also wants a house that lays a wall there: planned, under a kit roof, or a room inside a house model (`HouseDoor.house_on`): without one, without a course or under
a made model, or on the far face of a way into another frame, the hole stays and keeps its cover. Props and lamps keep clear of the door in every state, so that nothing shifts when it is found (FIX.1284).

**Under a kit roof.** The walls below an elven roof are the side step's kit pieces, not a plan's. There `ClosedBays` closes the side: the doorway and the half panels beside it go, and
the whole bay beside them stands once more on each side, with its lining, so windows and panels keep their rhythm. That holds towards the open and between two rooms under one roof, whatever
the wall is made of. A side too short for a whole bay beside its door takes the first of the kit's `front` bays, or its plain wall between two rooms.

**The painted door under a kit roof.** Where every way out of such a house is hidden, `python3 -m tools.house_lab.elven_roofs` lists its rooms under `houses` in `elven_roofs.json`, with `painted`, the side, on the room
whose wall it is. A house is the rooms under one roof block, the rooms of the same building straight below them (`HouseKitRoofs.roofed` asks the same in the game: a ground room has no roof plan of its own), and those a
way in view joins to them. The wall is on the lowest storey that meets open ground. The side comes from `plots.painted_wall`, the rule of the plots, never from the hidden way. A hidden door the house's own words name
(`covered` false on its own face) is never painted shut: the house has no painted door. The game asks `house_shut` with those rooms; of a joined house with a hidden way inside not found (`one_house`) with the room by itself
(`HouseKitRoofs.house_seen`), so nothing found at the other room moves its door. A joined house on a plot is one house whatever is found, so there all its rooms are asked. `PaintedArch` opens the middle of that wall outside: the kit's arch with its own leaves shut, half panels beside it, all in the wall's own pieces. Inside, the wall stays plain. The leaves have the colour of a door
in view, not the grey of a secret one. Lamps keep clear of it in every state. After a bake that changes which ways are hidden, run the tool again; `test_house_drawers_ratchet` tells.

**A fitted house with a hidden way alone** (the Inn of the Seven Stars) shows its painted shut door as it is: the model's own leaf, shut in its frame, in a wall that meets the street. It
does not move, and has no label, exit or gap in the pavement, until the way is found. The room inside keeps the cover of its kit wall. A fitted house with a visible way as well would give its
hidden side away by its own leaf; it needs a wall part first, as a plot has.

**A house nobody entered, with Discovery on.** Every house shows its finished outside before the player was in it (ADR 0011): one of Bree or on a plot, a stone house of Fornost, an elven house, a house
under an ordinary lid or in one whole model. A house here is a building of which a room touches a room under the open sky; an inner hall is none. `HouseReach` (`src/runtime/map/house_reach.gd`) is the one
owner of which houses there are and from where each is seen: from its own rooms, from a room that touches it by a side or a corner, and from a room across one open room, two cells at most. A neighbour on the same level counts, and so does one that lies lower than the house, however far lower (a house on the slope above a street is seen from the street); a room on a higher level than the house, and one on another storey, never does. It
stands as soon as one of those rooms is drawn: `BuildingIndex.outside_stands`. One kind is itself a secret: where every way in is hidden, no room outside names one openly and each leads from a room under a
roof (a cache behind a map on the wall), the whole house is away, with roof and outer walls, until a way is found or the player was inside (`HouseReach.stands`). An elven roof beside one is then
the roof it has without that house: `alone` in `elven_roofs.json`, one entry for each mix of unknown houses that matters to it, the most unknown first (a player's home nobody found counts as one). A house whose hidden way leads from under the open sky stands, that way closed. It takes its plan whatever rooms are known. A house that is a small place of its own (a miniature or a model entered by a
front way) is seen from the same reach round its footprint, once such a room is visited (`HouseReach.places`, `DiscoveryPolicy.way_in_known`); while its front way is hidden and not found it stays away, unless it is a model that
shows a shut door to the open sky. The loader's thread asks all of this once for a layout (`HouseReach.read_ahead`); a room just learnt only looks it up. Then its outer walls, roof, upper
storey, foundations and front doors are those of Discovery off, and nothing outside moves when its rooms become known. The rooms themselves are not built: no floor, name, light,
furniture, exit or wall between two unknown rooms. The inner face of an outer wall shows the outer wall's own stuff until its room is known, never its lining. Panes are
opaque from both sides. The ground is cut under it as under a known one, in a nested space too, so the first visit cuts nothing new. `DiscoveryPolicy.houses_standing`
keeps the rooms of every house that stands; it asks again only about the houses beside a room just learnt or lost from sight, and a loop over rooms takes that table once.
A front door that hangs on the house's side of the way is hung by `HouseFronts`, one node of the window: it places the leaf where the room's own view would stand, without the
door's name, takes it down in the moment that view stands (`MapWindow.show_view`), and looks over the houses again only when the look round, a lid or what the player knows changes. A wall that fades before the camera is
no such change (`WallFade.kit_fades`, apart from `WindowRoofs.roof_changes`): a front that stands hides and shows with its wall and roof, and without one a camera step costs nothing.
A room of an upper storey takes the roof off the house under it when it is known or its own house stands.

The front faces the first open way that has a doorway. The sign hangs beside its door. None hangs on an abandoned or ruined house, or where the words of the
street already name a sign, since that one stands in the street, or call the house inconspicuous. A house of stone or brick carries no jetty.

## Hobbit houses

`tools/house_lab/hobbit_parts.py` makes the hobbit family from `data/house_kit/hobbit_houses.json` into
`assets/house_parts/hobbit/`. Each house is whitewashed or bare stone with round corners and sloped feet, under a loaf of thatch or turf whose low
eave rises over the door; a `burrow` is a stone front that bends back into its own hill. A row of `looks` swaps white for bare stone or straw for
turf. A doorway is always a frame with its door in a wall; the family has no free-standing arch.

| House | What it is |
|---|---|
| `great-house` | the largest: 16 x 32 m, whitewashed, thatched, a wing and a long back, a carved oak door, two great windows in its east side |
| `stone-hall` | 16 x 8 m, bare stone and thatch, few small windows, a round door at the ground |
| `stone-cottage` | bare stone and turf, one hearth |
| `white-cottage` | whitewashed and thatched, two arched windows at its door, its chimney outside the west end |
| `wing-cottage` | bare stone and thatch, a wing beside the door, two hearths |
| `burrow` | a hole in its own hill |
| `modest-hole-timber` | the same hill and the same round way, its front of fieldstones, plaster and hewn timber under a hanging lip of turf, a stone stub of a chimney without smoke |
| `large-smial` | timber front, 16 x 12 m: a red door and two wide windows under a beam with carved diamonds, two flues |
| `comfortable-smial` | timber front, 12 x 7 m, for a plot by a street: a light blue door in the middle, a small window at each side |
| `demure-home` | timber front: a blue door, one window, its crest and heaps laid otherwise |
| `twofoot-house` | timber front: a brown door and two boarded vegetable beds before it |
| `deserted-smial` | timber front of a home nobody keeps: grey boards, a leaning post, a shutter on one hinge, fallen plaster, weeds, no pot |
| `baradoc-home` | timber front mirrored: a green door to the right of its window |
| `modest-hole` | a small front whose door stands to one side of the hill's middle, one round window beside it, no chimney, a low hill that runs out flat into the ground |

| File | What it holds |
|---|---|
| `<house>-walls-near`, `-middle`, `-far` | walls, frames, steps, chimneys; middle keeps the bars of the windows; far keeps the steps as one block and the windows as paint, and leaves the doorway to the leaf |
| `<house>-roof-near`, `-middle`, `-far` | the covering, its comb and the pots; near a turf roof carries tufts of grass |
| `<house>-leaf` | the door: its boards with their paint in the vertex tones, its iron straps and its brass knob, each a surface |
| `<house>-glass` | the panes the lab shows; a plan lays its own `window_pane` rows |

The middle thatch keeps every course of the near one with the dark line under it, on a coarser outline; the far roof and the middle and far turf are plain. The comb lies on the thatch at every level, on the far one no higher than the straw under it: a plan holds the box of each part at each level, and the bake reads the plan. The box is also why the far level has no pots and no feet.

A level is drawn once its error is under a pixel. `hobbit_plans.errors_of` measures it from the files with `tools/level_error.py`: the distance between the surfaces of two levels, both ways, that 95 percent of the area stays within, for the worst surface of the part. The tool writes it to `data/house_kit/level_errors.json` as [middle, far], in metres, by the name of the part without its level. The bake does not read that table: `HouseKitParts.errors_for` looks a part up when its file is laid, and `HouseKitCrown.Sheet` takes the largest among the parts it draws as one. A part the table does not hold, that is every other kit, counts with `HouseKitParts.LEVEL_ERRORS`.

The gardens' hedge is not of this family's stone and straw: `bree_line/low-hedge-a` and `-b`, two metres of the great hedge's leaf cards on a waist-high body with a broken top. `garden-hedge-a` and `-b` are the same leaves clipped to a flat top 2.2 m high: the solid hedge of the peoples in `kept_hedges` (`data/props/side_families.json`).

The covering's coordinates run down the slope and along the eave, so its material carries `own_grain`.

`python3 -m tools.house_lab.hobbit_plans` writes `data/house_kit/hobbit/`: the houses as plans, each part once a level (`only`), a pane for each window, one door in the front. A home whose row in `hobbit_rows.json` names no `way`, because the world has no door there, hangs no leaf: its leaf stands open beside the doorway as still pieces (`left_open()`), shut only at the far level, whose wall has no hole. The game reads them two ways. The great house (Mayor's Office) and the stone hall (Mathom-house) stand over their rooms through a `house_model` line in `data/overlays/layout_hand.json`, the rows in `tools/house_lab/hobbit_rows.json` (`rows.rooms`). The three cottages (stone, white and winged, all 12 x 9 m with the same door) stand so over single shops, a post office, a guard post and a home of the Shire's villages, neighbours never alike, named in `data/overlays/house_census.json`; `tests/test_small_place_outsides.py` holds them to roofed rooms of the Shire that are a home or a shop and whose words say neither a hole nor a ruin; a room no word keeps from being a hole needs the words of the room outside. The words of these rooms say no walls and no roof, so which cottage is our choice, by what they do say and then by the room's id. A hobbit plan the census names is fitted to its room; one the hand layer names has rooms of its own size (`fitted_to_its_room()` in `bake/verification/place_checks.py`). The stone cottage also stands at the front of the Pawn Shop's space, `space:house-110144`: the same tool writes it, turned so its door lies on the north side as the shop's way enters, into `data/house_kit/outer/hobbit.json` (one of `HouseKitCrown.OUTER_FILES`), hung on the way `1881:south|110144:north` the row names, with that way's held opening `way_opening` and leaf kind, so `HouseKitCrown.portal_fits` takes it as it takes a home's. It stands at the front of the Tipsy Cat's taproom too, `space:house-2841`, on the way `2840:east|2841:west`: the tool turns the plan by quarter turns, so the door may lie on any of the four sides (`door.side` of the row), and the plan's `low` and `size` turn with it. A room that names a house plan draws it around its own rooms; a space's front draws it by the outer row, and the room inside the instance then draws its own room. A leaf cut from a file is one leaf at any width, never the pair a plank door of that width would be (`HouseKitCrown.leaf_count`). The outer file is read by the game only: the bake does not read it, so it levels no land under the cottage. `tests/test_hobbit_plans.py` measures the rows against the rooms, the row against the way the world holds, and keeps the way from door to lane free.

A `bank` with a `hill` is one closed body of turf (`Bank.hill`): it hangs over the wall's head, closes round both ends of the wall and runs back over the crest into the ground. A `bank` that holds a `hill` and a `hall` has no back behind its door: the doorway runs through the wall into a dark hall with a board floor under the turf, so an open leaf shows depth and no second disc.
Pintsize's home (114933) is the first home with both halves: `modest-hole-timber` stands at the front of its space, and `tools/house_lab/smial_rooms.py` draws the room inside as a whole house. Its record there says `roofed` and holds its own `Measure`, because a home on the land is no smial under the ground: the plan is `small`, lies under a roofed sky and carries one turf lid that lifts with the roof. The inside is larger than the hill outside. The records of other smials keep the measures they had. Six homes of Hobbiton follow the same pattern, each with a space, a front and a room of its own: 2461, 2431, 2444, 123205, 19452 and 104066. A room's `Look` gives the places of its windows by side; a side named in `great` has large ones. `tests/test_hill_home.py` holds all seven by the same rules: no turf hangs in the doorway or stands steeper than a bank, the leaf and the things beside the door leave the way free, the windows beside the door are those of the front, and the furniture is what the room's words name.
Its doorway is the wall kit `hobbit_round_door` (`assets/house_parts/hobbit_way/`, written by `python3 -m tools.house_lab.hobbit_parts`, its folder set with `--ways`): a gate piece with a round hole of 2.0 x 2.0 m and a round leaf with a knob on both faces. Each of the other six homes names the kit of its own colour (`hobbit_round_door_blue`, `_brown`, `_green`, `_grey`, `_red`, `_sky`): the same gate, and the same leaf under another material name. That name is a row of `pieces` in `data/house_kit/materials.json` (`hobbit_leaf`, `hobbit_leaf_blue` and so on) with the material and colour of the front's `leaf` in `hobbit_houses.json`, so a door is one colour on both sides; `tests/test_hill_home.py` compares them. Where the world has no door (2461, 2431, 2444) the kit is named but hangs no leaf. The home's line in `data/overlays/layout_hand.json` states it with `doorway_kits`, and the bake takes the way's opening and leaf from it; both plans are cut for that opening, so the home is drawn by them only on a world baked with that line.

Two fronts are kept for it. `plan` in the home's row of `tools/house_lab/hobbit_rows.json` chooses `modest-hole` or `modest-hole-timber`; `python3 -m tools.house_lab.hobbit_plans` then writes `outer/hobbit.json`. Both hang the same leaf on the same hinge, so the choice needs no change of the way. A house whose `front` is `timber` is built by `tools/house_lab/hobbit_front.py`: every fieldstone, post, stave and board is a body of its own, the cheeks' stones are larger and stand out more, and wood carries its grain along itself (`Hewn`).
What differs from home to home stands in the house's `hewn` row in `data/house_kit/hobbit_houses.json`: `posts` (place, lean), `beam` (height, depth), `braces`, `heads` (place, drop under the turf), `carved` places on the beam, the size of the `pads`, `stones` (where the cheeks begin, the height of the foot, its rise, `heaps`, `bare` patches and the far level's sheets), `boards` (from, to, foot), `shutters` (window, side, sag), `weeds`, `beds` (from, to, near, far), `pot` and a `seed` that lays other stones. The door and any number of round windows are the bays of `bank.front`; `bank.level_to` keeps the wall's courses level up to a height, so that a window near the low end of the wall keeps its whole hole. `tests/test_hobbit_front_rows.py` builds six patterns of it: the first home, its mirror, the door in the middle, two broad windows, a worn home and one of boards.
An inside leaf whose file names a surface `iron` or `brass` hangs those as children of its boards in the shared metal (`HouseKitCrown.leaf_metals()`).
`python3 -m tools.house_lab.hobbit_view --fronts FILE` writes a scene for `ring_view.gd` with the older model and both fronts side by side, and prints its views; `--homes FILE` does so for every hill home as its plan draws it, in one row and the three homes of one hill as they stand to each other.

See the lab views with `tools/house_lab/ring_view.gd` and
`--scene=res://tools/house_lab/hobbit_ring_view.json`, a scene `python3 -m tools.house_lab.hobbit_view` writes together with its views; `NAME@2` and
`NAME@3` in a view ask for a level. `tests/test_hobbit_parts.py` holds the meshes closed, their size at each level, their height under a room's
8.35 m, and every doorway filled.

## Smoke from the chimneys

`ChimneySmoke` (FEAT.882) stands a plume on every chimney the client draws: the kit's `chimney` and `home_chimney` rows, the plain roofs' stacks,
the smials' pots, and the chimneys and smoke holes of the whole house models, listed in `data/props/chimney_mouths.json` by the model's file, in its own
units. Its `parts` do the same for wall meshes that hold their chimney, the hobbits' stone houses. A house drawn as a shell (the gate tower) smokes from its plan's rows. Of a house no room is lived in, none smokes: a room is lived in under a roof (or in a hobbit's hole dug under a hill), unless its words call it ruined, abandoned or
the like, or its name a crypt, a shed, a barn or a cellar. A smithy, by its service (weapon shop, armour shop, but no tailor) or its name (forge, smithy),
smokes thicker and darker, always has a chimney where its roof can carry one, and else smokes from the ridge. The plume is one shared mesh of soft puffs
moved by its shader, one draw call and no script work per house. It goes with the roof when the roof is opened, and ends at 150 units from the camera.
The small outside of a whole village or camp (`CampOutside`) does not smoke.

## Homes of Men in the open land

`data/house_kit/homes.json` lists six types (hut, cabin, cottage, farmhouse, barn, byre) with the lengths, depths, walls, roof ends, chimneys and extras each may
have. `tools/house_lab/homes.py` picks among them by a hash of the space, so a home never changes from run to run; the room's words outrank the pick (split logs, red, freshly painted).
`tools/blender/home_parts.py` makes the parts in `assets/house_parts/homestead`. `python3 -m tools.house_lab.outer_crowns` writes the homes named in its `HOMES` into `outer_crowns.json`:
the door on the side of the way, windows on the front and on the sides that `bake/inputs/open_air.py` calls open (rule 5.15 of the bake rules).

- `tools/house_lab/home_site.py` chooses the size: the picked look first, then the type's other lengths and shifts. It refuses a look where the land falls more than 1.2 m under the 1.4 m foot
  or stands over the floor, or where the roof meets a road, a fence, a wall, a tree or a neighbour's house; the route to the door itself is allowed. A porch that would stand in a road or fence is left off.
  Where no look fits, the generator stops with the reasons and the place keeps its old model.
- A long side of a barn can have fallen in (`fallen` in `outer_homes.py`, a side with no way): stumps of boards, a heap of them, the rafters and wall plate that came down, the thatch torn past the ridge
  and boards closing the dark halls now seen from within. `python3 -m tools.house_lab.broken_parts` makes those parts.
- Behind the door stands a dark hall a little deeper than the leaf is wide, so an open leaf turns inside it.
- The door is as large as the type says (2.1 m for a home, 2.7 by 2.6 for a barn). The way keeps its own opening, held as `way_opening`, which `portal_fits()` compares with the way's record.
- The stone foot goes 1.4 m below the floor. It is drawn with the ground stones, so it does not lift the house.
- A corner's alpha says how far a part is seen: 0 near only, 0.7 middle distance too, 1 at every distance.
- `own_grain` in `materials.json` lays the scan by the part's own coordinates, in metres along the grain.

## Materials

`data/house_kit/materials.json` holds them, `assets/house_materials/README.md` the pictures and how each is made. A row says its layer, metres a tile, tint,
roughness, relief and `coat`: how much of the picture a paint hides (0.35 leaves the boards or the stains to be seen). `even` calms a coat: at 1 no blotch, stain, wear or shade from house to house is left, at 0 (every material that names none) all of them. The elven gables wear `even_plaster`, tinted to the stone of the bays under them. `courses` lays a covering along its
roof. `shades` darkens the foot and the head of a wall part by its height in its storey, on the corners the box has already. `variation.house` is how much lighter or darker one house is than the next.

A roof has a cap over its ridge. Thatch has cut straw blocks there, scalloped along their lower edge and held by hazel spars, and a cut lip under its eaves, all of
the straw of its field. A thatched ridge never sags. The city seen small keeps plain rolls (`outer_crowns.json`).

A wall kit's part has one material and its own picture; `SideKitDraw` shades that picture by its kit's colour and the room's tone, never by the names of its surfaces.

A part of a wall, gate or fence can wear the houses' scans instead: its first surface has a material named in `materials.json` under `pieces`, which says the
scan of its body, its iron (`outer`) and its foot (`frame`). `HouseScans.piece_material()` makes the material with the houses' own shader, for the wall runs and the
hung leaves alike. The model carries the rest a corner at a time: colour is the stone's or beam's tone, alpha is 1 less the damp, the second UV is the scan (0 body, 1 iron,
-1 foot, 2 body with the grain turned) and a shift that gives each stone another part of the picture. It needs no picture of its own.

## The town from outside

A hand row of `gems_hand.json` with `settlement: true` draws its space from outside as the town itself (`SmallTown`, stood by
`GemStand`). Nothing is exported for it: places, sizes and floors come from the baked layout, houses from the crowns the streets use.

| Part | Rule |
|---|---|
| House | `small` of its crown: the coarse form of the crown's own rows, written by the same export (`tools/house_lab/small_form.py`). It stands on its anchor room's middle and floor, at one scale; the crown is already as large as its room |
| Colour | one vertex colour a face: the mean of the material's picture (`mean` in `materials.json`) under the house's tint or paint |
| Ground | the floors of the rooms, with turf relaxed between them down to the hedge. No plinth |
| Hillside home | a room the bake marks `home`, as in the street: turf over it, a round door on its way's side |
| Cost | one mesh and one batch of windows, planned once a map |
| Refused | a part that stands inside the hedge of a settlement row, so no icon can stand among the houses |

`tools/blender/small_town_view.py` renders the same plan without the game.

## The timber frame

`tools/house_lab/framing.py` frames every outer wall and gable of a plan, one rule for all storeys: corner posts, a post on both
sides of each opening, posts between them no further apart than the pattern's panel, rails from post to post, a plate under the
eaves in lengths that meet over a post, joist heads over the posts where a storey stands above. A pattern (`STYLES`) only says
the panel's width, the rails, the braces at the ends and the fields that carry a cross or a diamond. Gables get rafters,
collars, posts and one window. `checks.timber_faults` asks that every timber ends on another timber, for any plan.

A live ground floor stands on the ways of the map, not on the plan's own door: the export of Bree gives the plan the recorded
opening of each side, and `frames` in a crown names the rows of `miniature_ground` that frame that side. `SideKitDraw` lays them
through the parts table on its wall. When the way's opening is no longer the exported one, the side keeps its older panels.

**The upper storey never stands behind the ground floor.** The planned timbers of the live ground floor stand on a plane 0.46 m outside the cell (`HouseKitCrown.PROUD`), so the
exporter (`stood_out`) builds the whole plan that much larger on every side of the building that no roofed room touches, and a frame says how far it stands
out (`out`). Where two houses meet at a corner only, `standing` lets both step out along one axis and neither along the other, so that no wall enters another
house's space; it gives up the sides without a street first. On a side with a street before it a house of two storeys or more also gets a jetty of 0.3 m, when wall, jetty and eave of two such houses leave
the lane open to the sky. The plan's own depths alone say how proud a timber stands. Behind a planned
frame the live wall gives way: the outer faces of its plaster, beams and battens and of the fill round a doorway stand one lap (`HouseKitCrown.LAP_STEP`, 1.6 cm)
further in than on a wall without a plan (`SideKitDraw.set_back`), so none lies in a timber's plane. What hangs on the frame (a sign, a shutter, a painted door)
and the frame's own jambs need no offset of their own; only the wall's fill round a doorway is set back with the plaster.

**A corner of a house has one post.** At a corner that no other finished house shares, the house's wall sets a post if both walls are solid for 0.7 m there; where the street's own key
lays a side of the house, the wall that stands does it at either end. A post of the bake takes its place (`SideKitDraw.baked_posts`) when it is as wide as the wall is deep (1 m), begins no
higher than the floor and is seen from outside. If it ends below the top of the house's wall, the house's post begins on top of it. A baked post that is thinner or begins above
the floor leaves the corner open, so the house's post stands whole there and the two stand in each other. A baked post on a side that the house's panels replace is not drawn and does not count.

With Discovery on a baked post counts only while its side is drawn (`SidePieces.stands`, which `SideDraw.shows` asks too): before that the house closes its corner itself, whatever the street has
there, so the corner tells nothing of a street not yet known. The wall is built again when a side its corner relies on comes to be drawn, or the hidden way beside it is found; the other walls of its tile stand (`SideDraw.renew`). The fade, the storey the
player stands in and the inside view never change the choice.

**A house is planned at the size its room has, and nothing stretches it.** `size` in a crown is the room's size in cells, and every reader takes it from there: `BuildingIndex.fits`
(a room of another size gets no plan), `LidPlacement.of_house` (a planned lid stands on the middle of its anchor room, unscaled), `SideKitDraw`
(one ground frame for a side, on the whole side) and `tools/house_lab/plan_audit.py`. An elven room drawn small (`scale` under 1) has a roof of its own,
planned in the room's own units with its scale in `tall` (`past_walls.in_units_of`); the lid is that much lower and `HouseKitRoofs.keep_true` gives the pieces the same scale sideways. A house without a plan keeps `LidPlacement.lid_transform`. A longer wall gets more
bays: `bay_axes` lays the windows 4.5 to 9 m apart, on the same axes in every storey, with the door on the axis its way has; a side without a street keeps every second one. A house deeper than one roof can span (`WIDEST_RANGE`) carries equal parallel
ranges. Where a neighbour touches only a part of a side (`held`, `Fixture.party`) that part is bare wall. The live
ground timbers of the free rest still stand 0.46 m outside, so `grounded` plans the ground floor once more on that outline and only the storeys above keep the room's own line; the frame
stops where the neighbour's wall and jetty begin (`BESIDE_NEIGHBOUR`), and a free strip shorter than a bay stays bare.
Export again with every change that moves or resizes a room of Bree, in the same commit: `python3 -m tools.house_lab.bree_crowns`. It solves the layout itself (`tools/house_lab/laid_town.py`), so the plans are right before the bake; `python3 -m tools.house_lab.plan_audit` checks them.

## Named, not modelled yet

Each is a piece slot unless said otherwise, and draws nothing until its row and its file exist.

| Slot | Size, pivot | Who writes its row |
|---|---|---|
| `aperture` (dwarven 2.4 x 1.2), `window` of a family | a bay, as today's window | the wall plan |
| `porch` 4.0 x 2.0, `bracket` | the door bay's foot, face line | the wall plan |
| `ceiling_bay` 4.0 x 4.0, `beam_head`, `skylight` | the middle of the board plane | the room's ceiling |
| `rib` 1.0 along the arc, `springer` | as a run | the room's ceiling |
| `rail` 2.0 of a stair | the flight's line | the way's record, one per way |
| `arch_front` (hobbit), `quoin`, `parapet` | the way record's radius, a stone corner, a battlement run | the wall plan |

Hewn rock that is not dwarven work (`cut_rock`) takes `house_parts/hewn/` (`tools/house_lab/hewn_parts.py`): wall, half wall, a seamed bay, gate
and one corner pier that reads the same from inside and outside, since the game turns no corner.

The `earth` look takes `house_parts/earth_walls/` (`tools/house_lab/earth_parts.py`, finish `packed_earth`): wall, half wall, a bay with heavy roots,
the two upper courses a raised wall is carried up in, and a gate with a timber lintel over an arch (`look_gates.models`).

Low walls an elven town or an earth wall top takes instead of a room-high wall (`side_kits.CRESTS`, `battlements.PIECES`), 4 m runs in scanned
materials: `house_parts/rivendell/garden-wall` (`tools/house_lab/elven_garden_wall.py`), a solid wall 1.0 m high of the people's pale cut stone,
foot, three courses and a wider coping, and `house_parts/earth_walls/bank-crest` (`tools/house_lab/turf_bank.py`, finish `turf_bank`), an earth
wall's crest 1.2 m high, stone faces under a turfed top. Neither comes from `assets/wallkits`.

Every house part's triangles agree with their own normals (`tests/test_house_parts_winding.py` lists what remains), and the way through every gate
`wall_kits.json` names is closed to both sides and above (`tests/test_gate_reveals.py`).

## The house's wall on an open side

A door in an open room's side, into a house of another space, stands in that house's own wall and no further
(`bake/side_pieces/wall_owners.py`, FIX.2463). The wall is as long as the house's outer width: the width a hand states for the
front, else the house's inside, never more than one room, as an inside may be larger than what stands on the street. It is laid
only where the side already had a wall, holds its door, and stands level at the floor of the lane at that door, its foot down
to the ground at both ends. Where the storey above has a house wall on the same line, standing on the front, the
house's plain wall runs on beside the front as far as that wall does (`front_under()`, the rest's `bears`): nothing upstairs stands on
air, and the doorway stays in the middle of its front, at its door. The rest of the side
is closed by something people built (the user, 2026-12-31: "either fence, palisade or city wall - some humaine side"): what the
room's words or `data/overlays/sides_hand.json` name, else a fence, never growth alone (`beside_front`, side_compose.py). Water, a
drop that closes the side and rock or a bank the words name stay the barrier (`closed_already()`), a side stated open stays open, and
no low town wall stands beside that fence;
in a town that walls its open sides the wall that stands there stays as it is, windows too.
A town's street beside a place with no roof (an arch beside a pavilion) wears no house wall past the line they share: the side is
closed there as the town closes a side with nobody across, in Rivendell with its low garden wall (`past_an_open_neighbour()`, side_frames.py).

`WallOwners.claims(room, side)` answers who owns a wall on any side in a place, with the stretch each owner explains;
`judge(room, side, walls)` compares that with the walls laid: `owned`, `too_long`, `two_owners`, `no_owner`, or one of two
classes apart (FIX.2468). `built_open` is a wall nobody claims that a room under the open sky raises by being a building itself, by
its look or by a style a hand gave a garden or terrace; it is never right by rule and counts as a side without an owner in the ratchet.
`town_ground` is a side that rests on the town ground alone. Three more owners are named: `ring`, the outer wall of a town that has one
(a city street's closed side with no room and no longer run of the ring beyond it, on the main storey or where the room's words name
the city wall, and never a wall the room raises by being a building itself), and `street_plot`, a house planned in `data/house_kit/street_plots.json`, which owns the width
`RoomTown.street_plot()` draws it with on the side it stands on: the lot less `inset_m` at each end, 85 percent of that unless the plot says `fill`,
and `street_row`, a planned row of houses (`data/house_kit/street_rows.json`, MAPEDIT.1847). A row states one footprint in metres of its
town and the sides it closes: only what the ways leave of a street's side, so a street with a way through that side may stand beside one,
which `street_plot` never allows. Each side is owned as far as a house of the row stands on its line (`bake/side_pieces/street_rows.py`).
`StreetRow` (`src/runtime/houses/street_row.gd`) draws the houses of `data/house_kit/street_row_houses.json` once, in place of the baked
walls of all its sides, whichever of them is laid first; a lot that is taken, wet, uneven or no longer filled by its sides leaves the baked
walls as they are, with a warning. The houses are written by `python3 -m tools.house_lab.street_rows`, and the town's miniature reads the
same footprint and houses. The front defaults to south. East and west fronts run along the north axis, with spans measured
south to north from the lot centre. A house belongs to the tile containing its midpoint. Split a row at tile lines so that each
tile has a face to draw its houses from, as at Well Passage. `python3 -m bake.tools.house_walls_census --list too_long` lists the sides of a
baked world; the census also counts the built sides under the open sky outside every place, as a report and not in the ratchet. `tests/house_walls_ratchet.json` names the sides that stood wrong when it was written; a side may leave it and none
may join; its `kept` lists the walls without an owner in the data that stay, and `kept_past_house` those that stay past their house; neither excuses a wall that steps along its house, only `kept_stepped` does; each side with its own
reason (the room texts, or a decision of a town check). A side without an owner is a finding, never opened by rule. Fences, rails, garden walls and earth banks do not count.
