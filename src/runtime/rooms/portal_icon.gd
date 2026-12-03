class_name PortalIcon
extends Node3D

# A local space drawn as the model of what it is (docs/current/map-layout.md, "The layout of one map"; formerly "Outside: the portal
# icon"): a tower or a dark tower, a town's gate, a cave mouth, a hut or a house, the head of a stair
# or the rim of a shaft, the door of an instance, or a waymark where a road leads on into open
# country drawn elsewhere. It stands on the space's footprint in the frame the space is entered from,
# turned so that its door faces the way the footprint faces -- towards the front room -- and none of
# the space's rooms is built while it stands there. A town is a walled square and a village houses round
# a green (TownModel); a gate is a gate.
#
# It is built in its own frame: the footprint's middle at the origin, on the front room's floor, its
# door towards -Z before LocalSpaceRoot turns it. It keeps the space it stands for and why it is
# this model, and names nothing in play: what it is shows in the editor (docs/current/map-layout.md, "Drawing a space", the
# no-play-mode-tooltips rule).
#
# The pieces are the kits', all CC0: the castle kit's round tower and door for a tower, its hexagonal
# tower and pointed roof drawn nearly black for a dark one; the dungeon kit's dressed stone wall with its arch
# and a leaf for a gate (a fort's, a camp's, the way into a complex: a gate in a wall, never towers); the cave kit's rock arch under
# its overhanging brow, among boulders, for a cave mouth; the fantasy town kit's planking and steep
# roof for a hut, and plastered walls under the town's own gable roof for a house; a mound of the ground's
# own turf with a walled passage into a dark doorway for a barrow, and the dungeon kit's arch and door for
# the door of anything else; the survival kit's signpost, a cairn and a standing stone for a way on into open country; the
# nature kit's bushes, trees and logs round a dark opening for a forest's way in (build_thicket()). A
# space entered by a way up or down stands at the stairwell of the room it is entered from, whichever
# storey it is on: the head of a stair (a stone kerb round a way down, a landing at the top of a way up)
# or the rim of a shaft (a ring of stone round a hole, a landing over a climb). Each is drawn through
# the palette of the room it stands by, like every kit piece, and falls back on plain shapes where its kit is not installed.

## A tower is white stone, all but free of the pack's own colour; a dark one is nearly black.
const TOWER_TINT := Color(0.96, 0.95, 0.91)
const TOWER_DARK := Color(0.30, 0.29, 0.30)
const TOWER_SATURATION: float = 0.1
## How tall a tower's shaft stands for each storey of the space inside it, and the least and the
## most it stands: two to three times a wall, so that it reads as a tower from above and does not
## hide the country behind it.
const TOWER_STOREY: float = 1.8
const TOWER_LOWEST: float = 7.0
const TOWER_TALLEST: float = 11.0
## How much of its footprint a tower's shaft fills across, and the most it is across: on a whole
## cell a tower of the footprint's width would be a drum.
const TOWER_SHARE: float = 0.86
const TOWER_WIDEST: float = 7.0
## A tower standing on a footprint of its own -- a cell or more beside the room it is entered from, not a
## spot inside that room -- is as tall as the storeys inside it stand, Grid.LEVEL_HEIGHT a storey
## as the inside is stacked, and as wide as its footprint lets it be while it still reads as a tower
## rather than a drum: no wider than its height over this, and no taller than three times its width.
## Never smaller than a tower was drawn before. The tower at Bree's East Gate, four storeys on two by
## two cells, was 7 across and 7.2 tall; it is 15.3 across and 18.4 tall.
const TOWER_SLENDER: float = 1.2
## How tall a door is, in any model that has one, and a house's walls.
const DOOR_HEIGHT: float = 3.2
const HOUSE_WALLS: float = 4.15
## A dark tower's stone and its roof.
const DARK_ROOF := Color(0.24, 0.22, 0.26)
## A hut's planking and its thatch, before the palette of the room it stands by.
const HUT_WOOD := Color(0.62, 0.52, 0.40)
const THATCH := Color(0.70, 0.60, 0.42)
## The stone of a stair's head and a shaft's rim, worked or left as rock, and a landing's timber.
const KERB_STONE := Color(0.64, 0.62, 0.58)
const KERB_ROCK := Color(0.46, 0.44, 0.42)
const LANDING_WOOD := Color(0.45, 0.37, 0.28)
## How high a stair's kerb and a shaft's rim stand over the floor, and how thick they are.
## A waymark at a place's other way in from open land (WAYMARK): a weathered standing stone on a low slab of earth, about a
## man and a bit tall and a twentieth of a cell across, muted grey-brown, quieter than any place's own model.
const WAYMARK: String = "waymark"
const WAYMARK_HEIGHT: float = 2.2
const WAYMARK_STONE := Color(0.43, 0.40, 0.35)
const WAYMARK_FOOT := Color(0.31, 0.28, 0.23)
const INSIDE_ROW: String = "front_inside"   # a front the bake stood inside its room (BuildingFront.shown_of()): a hut there, no cabin (FIX.539)
## How far over the floor a way up reaches, where its arch or landing stands: one storey.
const WAY_UP: float = Grid.LEVEL_HEIGHT
## How tall a waymark's signpost and its standing stone stand.
const PATH_POST: float = 2.8
const PATH_STONE: float = 2.2
## A barrow's mound (build_barrow()): its radius as a share of its footprint across, how high it rises for the
## radius of its foot, how far its skirt is sunk under the floor at the least, and how full its round is
## (mound_height()).
const MOUND_SHARE: float = 0.44
const MOUND_RISE: float = 0.46
const MOUND_SINK: float = 0.6
const MOUND_POWER: float = 2.0
## Where along its radius a barrow's turf comes down onto the floor, the rest being the skirt sunk under it,
## and how far under the floor the turf comes down to, which is under the footprint's ground (laid a little
## under the floor) by a hair, so that the two meet at a slope of nearly nothing.
const MOUND_FOOT: float = 0.88
const MOUND_EASE: float = 0.07
## Its way in: the tallest its doorway stands, how wide its jambs are, how thick the passage's walls and how
## long each of their stones, and how far apart the stones of its kerb stand round its foot.
const BARROW_DOOR: float = 2.6
const BARROW_JAMB: float = 0.6
const BARROW_WALL: float = 0.55
const BARROW_WALL_STONE: float = 1.3
const BARROW_KERB_STEP: float = 3.0
## Its stone, weathered grey in the palette of the room it stands by: the dressed stones of its way in, and the
## kit's rocks of its kerb, whose own colour is darker.
const BARROW_STONE := Color(0.56, 0.55, 0.53)
const BARROW_ROCK := Color(0.95, 0.94, 0.92)
## A cave's mouth (build_cave_mouth()): how far inside the footprint's edge towards the front room the
## face of its rock stands, how wide the hole is at the least and the most, how high the top of the
## hole stands, and the most the rock round it rises to.
const MOUTH_INSET: float = 0.6
const MOUTH_WIDTH := Vector2(2.4, 3.4)
const MOUTH_HEIGHT: float = 3.1
const MOUTH_ROCK_TALLEST: float = 6.0
## The least rock either side of a cave mouth's hole.
const MOUTH_FLANK: float = 2.0
## How far to either side of the line of sight the model still counts as in the way. Small: a
## tower stands inside the room it is entered from, a step from whoever stands at its door, and a
## wider box took in the body standing there and faded the tower whenever anyone was near it.
const MARGIN: float = 0.3
## How much of a faded model shows: gentle, as it is a stand-in the camera looks past (a lid's 0.24 made a gate vanish).
const FADE_OPACITY: float = 0.5

## What the model is: one of MapLayout.ICONS.
var kind: String = ""
## The space it stands for.
var space: StringName = &""
## Why it is this model: "hand" where the overlay says, "rooms" where the space's rooms did.
var origin: String = ""
var pieces: Array[MeshInstance3D] = []
var faded: bool = false
## What the model occupies in its own frame, for deciding whether it is in the way.
var extent := AABB()
## Whether the model is earthen, a mound of the land's own turf: it sinks to its footprint's level, down into the land round it,
## and is never raised onto the highest ground under it on a foot of rock (ModelFooting.seat(), Placement's SINK; the user,
## 2026-10-21: barrow mounds sink to the footprint's level). Said by the model, not by its place's name: build_barrow() makes
## one, and an imported entrance model whose entry says `"earthen": true` (data/props/imported_pieces.json) is one.
var earthen: bool = false

## Builds the model for a space as MapLayout.space() describes it, in the colours `look` gives:
## {"tint", "saturation"}, the palette of the room it stands by.
## The key of a shown record that holds the piece the bake picked for its way (BuildingFront.with_entrance()).
const ENTRANCE_PIECE: String = "entrance_piece"
## The key of a shown record that holds how tall the bake drew the way's piece near (its row's `tall`, bake/building_size.py near_size(),
## BuildingFront.shown_of()): the piece stands that tall, no longer at its catalogue `entrance.tallest` (FIX.797 slice 2).
const ENTRANCE_TALL: String = "entrance_tall"
## The icon's meta that names the way-in piece it draws (build_entrance()): a way-in model, which the game lays no foot of rock under.
const ENTRANCE_META: StringName = &"entrance"

func build(record: Dictionary, look: Dictionary) -> void:
	model_look = look
	earthen = false
	kind = str(record.get("icon", "house"))
	space = record.get("id", &"")
	origin = str(record.get("icon_by", ""))
	name = "Portal_" + kind
	set_meta("space", str(space))
	set_meta("origin", origin); set_meta(INSIDE_ROW, bool(record.get(INSIDE_ROW, false)))
	var size: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE)
	var quarter: bool = posmod(roundi(LayoutPlacement.fit_facing(record) / 90.0), 2) == 1
	# The footprint in the model's own frame: across its front, and deep behind it.
	var across: float = size.y if quarter else size.x
	var deep: float = size.x if quarter else size.y
	var box: Dictionary = record.get("box", {})
	var levels: int = 1
	if box.has("low"):
		levels = (box["high"] as Vector3i).z - (box["low"] as Vector3i).z + 1
	var stairwell: Dictionary = record.get("stairwell", {})
	# A hand that gives a hobbit's house one of the Shire's hobbit-hole models has it stand as the house's own, its
	# door where the hill's would be (SmialModel).
	var hand_hole: String = SmialModel.name_of(str(record.get("model", "")))
	if not hand_hole.is_empty() and smial(record) and build_smial_model(across, deep, hand_hole):
		earthen = true
		refresh_extent()
		return
	# A hobbit's home outside the Shire (Smial.is_home(), or a hand's `model` naming one of the four there) is a small
	# hobbit-hole model on its square, whatever else the place might be drawn as.
	if kind in ["house", "hut", "cave", "door"] and str(record.get("kind", "")) != "barrow" and not smial(record) \
			and (not hand_hole.is_empty() or (str(record.get("model", "")).is_empty() and home(record))) and build_home(across, deep, hand_hole):
		refresh_extent()
		return
	# A model file a hand gave the space's outside stands instead of the icon's own shape, and else a Meshy model of what
	# the place is, a ruin, a castle, a tower or an evil place's gate (EntranceModels); BUILT keeps the icon's shape.
	var hand_model: String = str(record.get("model", ""))
	# A cave's mouth model a hand named (MouthFrame.mouth_model()) is drawn as its mouth (CaveMouth.build_cave(): the laid frame, or where
	# the bake laid no pocket the closed rock as that very model, CaveMouth.knob_frame()), never raw over the footprint: 106051 W (FIX.548)
	# stood a big open arch on flat land.
	if kind == "cave" and MouthFrame.mouth_model(hand_model):
		set_meta(CaveMouth.HAND_MOUTH, MouthFrame.mouth_model_id(hand_model))      # the knob is that model (CaveMouth.knob_frame())
		hand_model = ""
	# A hand's `model_scale` draws it that much larger than its footprint, centred on it, as it draws a miniature's shell
	# (LocalSpaceRoot.build_shell()): Rivendell's valley a little over the hole cut for it, its edges under the land round it.
	var grown: float = float(record.get("model_scale", 1.0))
	if not hand_model.is_empty() and hand_model != EntranceModels.BUILT \
			and build_model(hand_model, across * grown, deep * grown, float(record.get("model_height", INF))):
		# A hand's `model_ruins`: the model stands in the ruins of what was round it, on the whole footprint (TownModel.ruins()).
		if bool(record.get("model_ruins", false)):
			for part: Array in TownModel.ruins(across, deep, look, look_seed(), minf(across, deep) * grown):
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		# A hobbit-hole model is a hill with its round door: set into the land as a barrow's mound is (ModelFooting.seat(), SINK),
		# never raised onto the highest ground under it on a foot of rock -- the hole at Scary's field 2546 stood eight units up on
		# the hill behind it, 2625 on a dark plate (MAPEDIT.90 B, the user: "bright round doors set in the hillside").
		earthen = not hand_hole.is_empty()
		refresh_extent()
		return
	# The piece the bake picked for the way (its row's `entrance`, BuildingFront.shown_of()); a hobbit's hole keeps its own shape; a stair's head too.
	var entrance: String = "" if record.has("stairwell") or (kind in ["house", "hut"] and (smial(record) or home(record))) else str(record.get(ENTRANCE_PIECE, ""))
	if not entrance.is_empty() and build_entrance(entrance, record, across, deep, levels):
		refresh_extent()
		return
	match kind:
		"tower":
			build_tower(across, deep, levels, bool(record.get("dark", false)), bool(record.get("inside", false)))
		"dark_tower":
			build_dark_tower(across, deep, levels, bool(record.get("inside", false)))
		"gate":
			# A gate is a gate in a wall, never between towers (FIX.522; the user, 2026-11-14, at Before the Gates 15759: "Get rid
			# of that 2 white towers model. It just never fits, never, nowhere. THIS IS NOT A TOWER. ITS JUST A GATE"): the
			# door's wall of dressed stone with the kit's arch and its leaf. A front the bake seats takes its culture's gate model
			# (bake/building_fronts.py GATE_PICKS, BuildingFront.shown_of()); this is the shape where none is.
			build_door(across, deep, look)
		"cave":
			CaveMouth.build_cave(self, record, across, deep, look, front_aside(record, across))   # the bake's `mouth` says what it sits in (FEAT.224)
		"stair":
			if stairwell.is_empty():
				build_stair(across, deep, look)
			else:
				build_stair_head(stairwell, look, str(record.get("kind", "")))
		"shaft":
			if stairwell.is_empty():
				build_stair(across, deep, look)
			else:
				build_shaft_rim(stairwell, look, str(record.get("kind", "")))
		"door":
			if str(record.get("kind", "")) == "barrow":
				build_barrow(across, deep, look, record)
			else:
				build_door(across, deep, look)
		"town":
			for part: Array in TownModel.walled(across, deep, look, look_seed(), town_gates(record), str(record.get("town_gate", "")) == "great"):
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		"village":
			for part: Array in TownModel.village(across, deep, look, look_seed(), in_shire(record)):
				add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))
		"ship":
			for part: Array in ShipModel.pieces(record, across, deep):
				# A wreck's hole (MAPEDIT.6) is the dark of its flooded hold: an opening's dark, tinted by the hull round it.
				var material: Material = OpeningDark.volume(part[0], Vector3.UP, part[2]) \
					if str(part[3]) == ShipModel.HOLE_LABEL else plain_material(part[2])
				add_piece(part[0], part[1], material, str(part[3]))
		"hut":
			if smial(record):
				build_hole(across, deep, look)
			elif wild(record):
				build_cabin(across, deep, look)
			else:
				build_hut(across, deep, look)
		LayoutPlacement.LEGEND_DOOR:
			# A legend's home entered by a way up or down (LayoutPlacement.door_only()): a small hatch at the stair, nothing more.
			if not stairwell.is_empty():
				build_hatch(stairwell, look)
		WAYMARK:
			build_waymark(across, deep)
		"thicket":
			if str(record.get("variant", "")) == "lean_to": LeanTo.build(self, across, deep, look)
			else: build_thicket(across, deep, look, str(record.get("variant", "thicket")), bool(record.get("ruin", false)))
		"path":
			if str(record.get("family", "")) == "path" or str(record.get("origin", "")) == "hand" or open_air_outside():
				build_trail(across, deep, look)
			else:
				build_path(across, deep, look)
		_:
			if smial(record):
				build_hole(across, deep, look)
			elif kind == "house" and wild(record):
				build_cabin(across, deep, look)
			else:
				build_house(across, deep, look)
	refresh_extent()

## The model file a hand gave the space (its `model`, OverlaySchema.valid_model()), drawn instead of the icon's
## own shape: every mesh of it as a piece, turned so that the file's front (+Z, as Meshy and Blender export it,
## the door of the lighthouse) faces -Z, the front room, scaled alike on every axis to the largest that fits the
## footprint across and deep, centred on it, its lowest point on the ground. What the model occupies
## (refresh_extent()) is then the file's own bounds as drawn. False, drawing nothing, where the file does not
## load or holds no mesh, and the icon's shape stands instead. A hand's `model_height` caps it, as it caps a shell
## (LocalSpaceRoot.build_shell()): a slim tower fitted to a whole cell's width stood five times as tall (the round
## tower of the Dwarven Guard Tower; the user, 2026-10-23: "place the round kit tower, though not too big").
func build_model(path: String, across: float, deep: float, tallest: float = INF) -> bool:
	return place_model(path, across, deep, tallest, 0.0, false, "Model")

## A Meshy model of what the place is (the bake's pick, the row's `entrance`, the piece `piece`), drawn as build_model() draws a
## hand's, but no taller than its look wants -- a tower as tall as the kit's tower would stand (tower_size()), anything
## else its piece's `tallest` -- with its front on the footprint's front, towards the front room, at the front room's side of it
## (front_aside()), so that its way in is where the room it is entered from is (a tower too: it stood in the middle of its cell, its
## door far from the room, FEAT.224 tower entrances; the bake's BuildingFront stands it on the side line). False where its file does not load, and the icon's shape stands.
func build_entrance(piece: String, record: Dictionary, across: float, deep: float, levels: int) -> bool:
	var look: String = EntranceModels.look_of_piece(piece)
	var tower: bool = look in EntranceModels.TOWER_LOOKS
	var tallest: float = tower_size(across, deep, levels, bool(record.get("inside", false))).y if tower \
		else float(record.get(ENTRANCE_TALL, EntranceModels.tallest_of(piece)))
	var aside: float = front_aside(record, across)
	if look == "cave_door":
		# A door into rock is no portal: the cave's mouth of rock stands round it (its hole left out), the door in its
		# opening, smaller, its foot sunk into the ground (the user, 2026-10-10, of the Streambed of the Sirannon: "this
		# door should stand with the back to the rock. Its not a portal. ... It may be also smaller a bit. It is also
		# slightly flying").
		build_cave_mouth(across, deep, model_look, aside)
		if not place_model(NatureKit.path_of(piece), across, deep, CAVE_DOOR_TALL, aside, true, "Entrance"):
			return false
		for each: MeshInstance3D in pieces:
			if str(each.name) == "Entrance":
				each.position += Vector3(0.0, -CAVE_DOOR_SINK, MOUTH_INSET)
		set_meta(ENTRANCE_META, piece)
		set_meta("entrance_look", look)
		return true
	if not place_model(NatureKit.path_of(piece), across, deep, tallest, aside, true, "Entrance"):
		return false
	earthen = CaveMouth.dress(self, record, piece) if look in CaveMouth.DRESSED else bool(NatureKit.entry_of(piece).get("earthen", false))
	set_meta(ENTRANCE_META, piece)
	set_meta("entrance_look", look)
	return true

## Every mesh of the model file at `path` as a piece, turned so that the file's front (+Z, as Meshy and Blender export
## it, the door of the lighthouse) faces -Z, the front room, scaled alike on every axis to the largest that fits the
## footprint across and deep and stands no taller than `tallest`, its lowest point on the ground. Centred on the
## footprint, or with `to_front` its front on the footprint's front and its middle `aside` along it (kept inside the
## footprint). What the model occupies (refresh_extent()) is then the file's own bounds as drawn. False, drawing
## nothing, where the file does not load or holds no mesh.
func place_model(path: String, across: float, deep: float, tallest: float, aside: float, to_front: bool, label: String) -> bool:
	var scene: PackedScene = ModelTextures.load_scene(path) if ResourceLoader.exists(path) else null
	if scene == null:
		push_warning("PortalIcon: the model %s of space %s does not load; its icon is drawn instead" % [path, space])
		return false
	var root: Node = scene.instantiate()
	var found: Array[Array] = []
	model_meshes(root, Transform3D(Basis(Vector3.UP, PI)), found)
	root.free()
	if found.is_empty():
		push_warning("PortalIcon: the model %s of space %s has no mesh; its icon is drawn instead" % [path, space])
		return false
	var bounds := AABB()
	for each: Array in found:
		var box: AABB = (each[1] as Transform3D) * (each[0] as Mesh).get_aabb()
		bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
	var fit: float = minf(minf(across / maxf(bounds.size.x, 0.001), deep / maxf(bounds.size.z, 0.001)),
		tallest / maxf(bounds.size.y, 0.001))
	var centre: Vector3 = bounds.get_center()
	var at := Vector3(-centre.x * fit, -bounds.position.y * fit, -centre.z * fit)
	if to_front:
		var room: float = maxf(across - bounds.size.x * fit, 0.0) * 0.5
		at.x += clampf(aside, -room, room)
		at.z = -deep * 0.5 - bounds.position.z * fit
	var seat := Transform3D(Basis.from_scale(Vector3.ONE * fit), at)
	for each: Array in found:
		var piece: MeshInstance3D = add_piece(each[0], seat * (each[1] as Transform3D), model_material(each[2]), label)
		# Faded front-only: a whole model in plain alpha showed its inside and back walls through its front.
		piece.set_meta("faded_material", MaterialLibrary.see_through(each[2], FADE_OPACITY, true, HouseDoor.of_house(self))); piece.set_meta(HouseDoor.LEAF, each[3])
	set_meta("model", path)
	return true

## The palette the place stands in (build()'s `look`), for a model file's own materials (model_material()).
var model_look: Dictionary = {}
## How much of its own colour a model file keeps beside the land's palette: half. At its texture's full colour a
## model with ground of its own (Bree's turf, Lorien's mound) stood on the land as a bright pasted tile; in the
## land's palette whole, as the kit's pieces are drawn, a town's roofs and an inn's blue planks went grey.
const MODEL_OWN_COLOUR: float = 0.5

## A model file's material in the place's palette, half way (MODEL_OWN_COLOUR): its saturation between the land's and
## its own, its tint between the land's and white. With no look (a test's bare icon) and for a material that is no
## textured StandardMaterial3D, as it is.
func model_material(material: Material) -> Material:
	var source := material as StandardMaterial3D
	if source == null or model_look.is_empty():
		return material
	var tint: Color = (model_look.get("tint", Color.WHITE) as Color).lerp(Color.WHITE, MODEL_OWN_COLOUR)
	var saturation: float = lerpf(float(model_look.get("saturation", Palette.SATURATION)), 1.0, MODEL_OWN_COLOUR)
	return Palette.shade(source, tint, saturation)

## The map and the overlay of the space root this model stands in, or null where it stands in none.
## What a look of this space is seeded with (SpaceSchema.seed_of(), FEAT.106): its stored number, else its id.
func look_seed() -> String:
	var catalogue: MapCatalogue = catalogue_of()
	return SpaceSchema.seed_of(catalogue.layout if catalogue != null else null, str(space))

func catalogue_of() -> MapCatalogue:
	var root: Node = get_parent()
	return root.get("catalogue") as MapCatalogue if root != null else null

func overlay_of() -> MapOverlay:
	var root: Node = get_parent()
	return root.get("overlay") as MapOverlay if root != null else null

## The way in this model stands at, as the space root it stands in has it (LocalSpaceRoot.entry, from the Portal read
## model: "room", "dir", "to"), or {} where it stands in none.
func way_in() -> Dictionary:
	var root: Node = get_parent()
	var way: Variant = root.get("entry") if root != null else null
	return way if way is Dictionary else {}

## The room outside the way in this model stands at (way_in()): its region, its land and its ground go by it.
func outside_room() -> String:
	return str(way_in().get("room", ""))

## Every mesh under `node` of a model file, each [mesh, its transform from the file's root through `frame`, its
## material]: a mesh of several surfaces is split into one mesh a surface, since a piece carries one material
## (add_piece(), set_faded()).
static func model_meshes(node: Node, frame: Transform3D, found: Array[Array]) -> void:
	var here: Transform3D = frame * (node as Node3D).transform if node is Node3D else frame
	var view := node as MeshInstance3D
	if view != null and view.mesh != null:
		var mesh: Mesh = view.mesh
		for surface: int in range(mesh.get_surface_count()):
			var material: Material = view.material_override
			if material == null:
				material = view.get_surface_override_material(surface)
			if material == null:
				material = mesh.surface_get_material(surface)
			if material == null:
				material = plain_material(TOWER_TINT)
			var part: Mesh = mesh
			if mesh.get_surface_count() > 1:
				var single := ArrayMesh.new()
				single.add_surface_from_arrays(mesh.surface_get_primitive_type(surface), GpuReadback.arrays(mesh, surface))
				part = single
			found.append([part, here, material, str(node.name if str(node.name).begins_with(GemLeaves.NODE_PREFIX) else node.get_parent().name) if GemLeaves.is_leaf(node) else ""])
	for child: Node in node.get_children():
		model_meshes(child, here, found)

## The sides of a walled town that have a gatehouse (TownModel.walled()), in the model's own frame: the
## way in, towards -Z, always; the far side where the town has another way out to other rooms; and the
## flanks where it has two more.
func town_gates(record: Dictionary) -> Array[int]:
	var gates: Array[int] = [1]
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	if catalogue == null:
		return gates
	var outside: Dictionary[String, bool] = {}
	for crossing: Array in SpaceNesting.crossings_of(catalogue.layout, record.get("id", &"")):
		outside[str(crossing[2]) if catalogue.layout.frame_of(str(crossing[0])) == record.get("id", &"") else str(crossing[0])] = true
	if outside.size() > 1:
		gates.append(3)
	if outside.size() > 3:
		gates.append_array([0, 2])
	return gates

## Whether the room outside the way in (outside_room()) is in the Shire, whose villages are hobbit-holes.
func in_shire(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var overlay: MapOverlay = root.get("overlay") as MapOverlay if root != null else null
	var outside: String = outside_room()
	if catalogue == null or overlay == null or not catalogue.rooms.has(outside):
		return false
	return Settlements.region_around(catalogue, overlay, [outside]) in Smial.SMIAL_REGIONS

## Whether the house a space is, is a hobbit's hole in a hill (Settlements.is_smial()), by its rooms, which
## the space root this model stands in knows the map of: the rooms `smial_rooms` names where it names
## them -- the room a way in other than the main one leads into (LocalSpaceRoot.configure_portal()).
func smial(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	if catalogue == null:
		return false
	var members: Array[String] = SpaceNesting.members_of(catalogue.layout, record.get("id", &""))
	if record.has("smial_rooms"):
		members.assign(record["smial_rooms"])
	if members.is_empty() and catalogue.rooms.has(outside_room()):
		return false
	return Settlements.is_smial(catalogue, root.get("overlay") as MapOverlay, members)

## Whether the place a space is, is a hobbit's home outside the Shire (Smial.is_home()), by its rooms as smial() reads
## them.
func home(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	if catalogue == null:
		return false
	var members: Array[String] = SpaceNesting.members_of(catalogue.layout, record.get("id", &""))
	if record.has("smial_rooms"):
		members.assign(record["smial_rooms"])
	return Smial.is_home(catalogue, root.get("overlay") as MapOverlay, members)

## A hobbit's home outside the Shire as its model: one of the two small hobbit-hole models, by the space, or the one
## `hand` names, drawn small in the middle of the footprint with its round door towards -Z, the front room
## (SmialModel.cosy()): clearly smaller than a town's houses round it. False, drawing nothing, where no model is
## installed.
func build_home(across: float, deep: float, hand: String = "") -> bool:
	var placed: Dictionary = SmialModel.cosy(look_seed(), Rect2(-across * 0.5, -deep * 0.5, across, deep), hand)
	if placed.is_empty() or not add_smial_parts(placed):
		return false
	set_meta("smial_home", true)
	return true

## The meshes of the hobbit-hole model `placed` (SmialModel.fit()) as pieces; false where its file holds none.
func add_smial_parts(placed: Dictionary) -> bool:
	var parts: Array[Array] = SmialModel.parts(str(placed["name"]))
	if parts.is_empty():
		return false
	for each: Array in parts:
		var piece: MeshInstance3D = add_piece(each[0], (placed["transform"] as Transform3D) * (each[1] as Transform3D), each[2], "Model")
		# Faded front-only, as a hand's model file is (build_model()).
		piece.set_meta("faded_material", MaterialLibrary.see_through(each[2], FADE_OPACITY, true))
	set_meta("smial_model", str(placed["name"]))
	set_meta("smial_door", placed["door"])
	set_meta("smial_size", placed["size"])
	return true

## A hobbit's house as its model: one of the Shire's hobbit-hole models where one fits (build_smial_model()), else the
## hill (build_smial()).
func build_hole(across: float, deep: float, look: Dictionary) -> void:
	if not build_smial_model(across, deep):
		build_smial(across, deep, look)

## A hobbit's house as one of the Shire's hobbit-hole models (SmialModel) instead of the hill build_smial() makes: the
## one `hand` names, else the one SmialModel.choose() picks by the space, the same in every build; its front where the
## hill's face would stand, its round door in the middle of it towards -Z, the front room (set back by a yard where it has
## one), and all of it on the ground the hill would cover (smial_ground()). False, drawing nothing, where none fits:
## then the hill stands.
func build_smial_model(across: float, deep: float, hand: String = "") -> bool:
	var ground: Rect2 = smial_ground(across, deep)
	var placed: Dictionary = SmialModel.fit(hand, ground, true) if not hand.is_empty() else SmialModel.choose(look_seed(), ground)
	return not placed.is_empty() and add_smial_parts(placed)

## The ground a hobbit's house stands on as its model, in the model's own frame (build_smial()): from its front at
## -deep / 2, where the hill's round door is, back to the feet of the hill's banks, and across to their feet either
## side, as build_smial() lays the hill on a footprint `across` by `deep` -- wider than a small footprint, as the hill is.
static func smial_ground(across: float, deep: float) -> Rect2:
	var bank: float = clampf(minf(across, deep) * 0.16, 1.0, 3.2)
	var width: float = maxf(across - 2.0 * (Smial.WALL_OUT + bank), 5.0)
	var depth: float = maxf(deep - (Smial.WALL_OUT + bank) - Smial.FACE_OUT, 5.0)
	var reach: float = width * 0.5 + Smial.WALL_OUT + bank
	return Rect2(-reach, -deep * 0.5, 2.0 * reach, Smial.FACE_OUT + depth + Smial.WALL_OUT + bank)

## A hobbit's house as its model: the hill it is dug into on the footprint, its front with the round door
## towards -Z, the front room (Smial). Its banks run down within the footprint.
func build_smial(across: float, deep: float, look: Dictionary) -> void:
	var bank: float = clampf(minf(across, deep) * 0.16, 1.0, 3.2)
	var width: float = maxf(across - 2.0 * (Smial.WALL_OUT + bank), 5.0)
	var depth: float = maxf(deep - (Smial.WALL_OUT + bank) - Smial.FACE_OUT, 5.0)
	var rect := Rect2(-width * 0.5, -deep * 0.5 + Smial.FACE_OUT, width, depth)
	var spec: Dictionary = {"rect": rect, "sides": ["bank", "front", "bank", "bank"], "banks": [bank, 0.0, bank, bank]}
	var door_at := Vector3(0.0, 0.0, rect.position.y - Smial.FACE_OUT)
	for part: Array in Smial.build([spec], door_at, Vector3.FORWARD, look, look_seed()):
		add_piece(part[0], Transform3D.IDENTITY, part[1], str(part[2]))

## How far along the model's front the middle of the room it is entered from lies, from the middle of
## the front: where a way in is to stand, since the footprint the fit found can run on past that room
## to either side. Kept a little inside the front's ends.
static func front_aside(record: Dictionary, across: float) -> float:
	var placement: Transform3D = record.get("placement", Transform3D.IDENTITY)
	var to_room: Vector2 = (record.get("front_fit", {}) as Dictionary).get("toward", Vector2.ZERO)
	var toward: Vector3 = placement.basis.orthonormalized().inverse() * Vector3(to_room.x, 0.0, -to_room.y)
	var reach: float = maxf(across * 0.5 - MOUTH_WIDTH.y, 0.0)
	return clampf(toward.x, -reach, reach)

## How wide and how tall a tower stands on its footprint: `inside` for a spot inside the room it is
## entered from, where it keeps the size it always had; see TOWER_SLENDER.
static func tower_size(across: float, deep: float, levels: int, inside: bool) -> Vector2:
	var width: float = minf(minf(across, deep) * TOWER_SHARE, TOWER_WIDEST)
	var height: float = clampf(levels * TOWER_STOREY, TOWER_LOWEST, TOWER_TALLEST)
	if inside:
		return Vector2(width, height)
	var tall: float = maxf(levels * Grid.LEVEL_HEIGHT, TOWER_LOWEST)
	var wide: float = maxf(width, minf(minf(across, deep) * TOWER_SHARE, tall / TOWER_SLENDER))
	return Vector2(wide, maxf(minf(tall, wide * 3.0), height))

## A round tower of the castle kit, as many of its pieces as keep it from being stretched, its
## battlements on top and its door at the foot, facing -Z.
func build_tower(across: float, deep: float, levels: int, dark: bool, inside: bool = true) -> void:
	var sized: Vector2 = tower_size(across, deep, levels, inside)
	var width: float = sized.x
	var height: float = sized.y
	var tint: Color = TOWER_DARK if dark else TOWER_TINT
	var shaft: Mesh = NatureKit.mesh("tower_round")
	if shaft == null:
		var plain := ShapeLibrary.make_cylinder(width * 0.5, width * 0.5, height)
		add_piece(plain, Transform3D(Basis(), Vector3(0.0, height * 0.5, 0.0)), plain_material(tint), "Shaft")
		return
	var native: float = NatureKit.height_of("tower_round")
	var count: int = maxi(1, roundi(height / (width * native)))
	var rise: float = height / (count * native)
	var material: ShaderMaterial = Palette.shade(shaft.surface_get_material(0) as StandardMaterial3D, tint, TOWER_SATURATION)
	for storey: int in range(count):
		add_piece(shaft, Transform3D(Basis.from_scale(Vector3(width, rise, width)), Vector3(0.0, storey * native * rise, 0.0)),
			material, "Shaft")
	var top: Mesh = NatureKit.mesh("tower_battlements")
	if top != null:
		add_piece(top, Transform3D(Basis.from_scale(Vector3(width, width, width)), Vector3(0.0, height, 0.0)),
			Palette.shade(top.surface_get_material(0) as StandardMaterial3D, tint, TOWER_SATURATION), "Battlements")
	add_door(Vector3(0.0, 0.0, -width * 0.5 - 0.02), tint)

## A house: plastered walls under the gable roof the town's lids are made of (MapRoof), its ridge along
## its width, and a door in the front. The town pack's buildings are timber sheds and pens, not houses
## of Middle-earth, so they are not used here.
func build_house(across: float, deep: float, look: Dictionary) -> void:
	var width: float = across * 0.8
	var depth: float = deep * 0.8
	var walls := ShapeLibrary.make_box(Vector3(width, HOUSE_WALLS, depth))
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.35)
	add_piece(walls, Transform3D(Basis(), Vector3(0.0, HOUSE_WALLS * 0.5, 0.0)),
		Palette.shade(null, tint * Color(0.86, 0.80, 0.70), 1.0, 0.0, Palette.DETAIL_ROCK), "Walls")
	var roof: Mesh = NatureKit.mesh("roof_gable")
	if roof != null:
		var stretch := Vector3((width + 1.6) / NatureKit.width_of("roof_gable"), 3.2 / NatureKit.height_of("roof_gable"),
			(depth + 1.6) / NatureKit.depth_of("roof_gable"))
		add_piece(roof, Transform3D(Basis.from_scale(stretch), Vector3(0.0, HOUSE_WALLS, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint * MapRoof.ROOF_TINT, MapRoof.ROOF_SATURATION,
				0.02, Palette.DETAIL_THATCH), "Roof")
	add_door(Vector3(0.0, 0.0, -depth * 0.5 - 0.02), tint)

## A door in a wall: a stretch of dressed stone across the front of the footprint with the kit's
## arch in it and a door in the arch.
func build_door(across: float, deep: float, look: Dictionary) -> void:
	var z: float = -deep * 0.5 + CaveKit.GATE_HALF_DEPTH
	for segment: Dictionary in CaveKit.segments(true, true):
		var piece: String = str(segment["piece"])
		var mesh: Mesh = CaveKit.mesh(piece, "worked")
		if mesh == null:
			continue
		var stretch: float = across / Grid.SIZE
		var at := Vector3(float(segment["offset"]) * stretch, 0.0, z)
		var material: ShaderMaterial = kit_material(mesh, look)
		if bool(segment.get("single", false)):
			add_piece(mesh, Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), at), material, "Arch")
		else:
			for yaw: float in [0.0, PI]:
				add_piece(mesh, Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(stretch, 1.0, CaveKit.FACE_DEPTH)), at),
					material, "Wall")
	add_door(Vector3(0.0, 0.0, z), (look.get("tint", Palette.COUNTRY) as Color), CaveKit.opening(CaveKit.mesh("gate", "worked")),
		across / Grid.SIZE)

## The head of a stair going down to the space: the kit's flight, turned to lead away from the
## front, with a dark opening where it goes under.
func build_stair(across: float, deep: float, look: Dictionary) -> void:
	var mesh: Mesh = CaveKit.mesh("stairs", "worked")
	if mesh != null:
		var stretch := Vector3(minf(across, CaveKit.STAIRS_WIDTH * 1.5) / CaveKit.STAIRS_WIDTH, 0.5,
			minf(deep, CaveKit.STAIRS_DEPTH) / CaveKit.STAIRS_DEPTH)
		add_piece(mesh, Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(stretch), Vector3(0.0, -CaveKit.STAIRS_RISE * 0.5, 0.0)),
			kit_material(mesh, look), "Stairs")
	var hole := ShapeLibrary.make_quad(Vector2(minf(across, 4.0), minf(deep, 6.0)))
	add_piece(hole, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0.0, 0.02, 0.0)), OpeningDark.flat(look.get("tint", OpeningDark.ROCK)),
		"Opening")

## A dark tower: the castle kit's hexagonal tower -- its squat ground storey with the door, as many
## lengths of shaft as keep it from being stretched, its battlements and a pointed roof -- in nearly
## black stone. The round tower drawn dark where the kit is missing.
func build_dark_tower(across: float, deep: float, levels: int, inside: bool = true) -> void:
	var foot: Mesh = NatureKit.mesh("dark_tower_foot")
	var shaft: Mesh = NatureKit.mesh("dark_tower_shaft")
	if foot == null or shaft == null:
		build_tower(across, deep, levels, true, inside)
		return
	var sized: Vector2 = tower_size(across, deep, levels, inside)
	var width: float = sized.x
	var height: float = sized.y
	var s: float = width / NatureKit.width_of("dark_tower_foot")
	var stone: ShaderMaterial = Palette.shade(foot.surface_get_material(0) as StandardMaterial3D, TOWER_DARK, TOWER_SATURATION)
	# The ground storey's door looks along +Z as modelled; turned to -Z, towards the front room.
	var turn := Basis(Vector3.UP, PI)
	# Its ground storey is not "Foot": that is the rock ModelFooting.add_foot() lays under a model (bounds() leaves it out), and a
	# tower's storey of that name was left out of its bounds -- the tower seated on its shaft, the door storey sunk into the land --
	# and the foot of rock laid under it renamed past the contract's eye (cave:mume:5892487 at the Stone Bridge, full5's land).
	add_piece(foot, Transform3D(turn * Basis.from_scale(Vector3.ONE * s), Vector3.ZERO), stone, "GroundStorey")
	var y: float = NatureKit.height_of("dark_tower_foot") * s
	var native: float = NatureKit.height_of("dark_tower_shaft") * s
	var rest: float = maxf(height - y, native * 0.5)
	var count: int = maxi(1, roundi(rest / native))
	var rise: float = rest / (count * native)
	for storey: int in range(count):
		add_piece(shaft, Transform3D(turn * Basis.from_scale(Vector3(s, s * rise, s)), Vector3(0.0, y, 0.0)), stone, "Shaft")
		y += native * rise
	var top: Mesh = NatureKit.mesh("dark_tower_top")
	if top != null:
		add_piece(top, Transform3D(turn * Basis.from_scale(Vector3.ONE * s), Vector3(0.0, y, 0.0)), stone, "Battlements")
	var roof: Mesh = NatureKit.mesh("dark_tower_roof")
	if roof != null:
		add_piece(roof, Transform3D(turn * Basis.from_scale(Vector3(s, s * 1.4, s)), Vector3(0.0, y, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, DARK_ROOF, 0.12, 0.0, Palette.DETAIL_SLATE), "Roof")

## A cave's mouth: a hole in a rock at the footprint's edge towards the front room -- where the way in
## leaves the room it is entered from -- with rock either side of it and over it, and the rock it
## goes into heaped over the rest of the footprint behind. A hole in a rock, not a wall with a
## doorway standing in front of a hill ("a natural cave entrance - a rock with a hole in it"), and
## at the front room's side, not in the middle of the footprint a cell or two off ("In reality the
## entrance is right there").
## How tall a cave's door stands in its rock (build_entrance(), the cave_door look), and how far its foot is sunk.
const CAVE_DOOR_TALL: float = 3.6
const CAVE_DOOR_SINK: float = 0.25

## The rock of a cave's door in the footprint: the cave kit's brow, rock either side and the hill behind. `aside` along the front.
## (the cave_door look): rock either side of the opening and over it, the hill behind; the door
## stands in the opening. A cave's funnel is CaveMouth.build_hole().
func build_cave_mouth(across: float, deep: float, look: Dictionary, aside: float = 0.0) -> void:
	# The grey of the country's own rock, as the boulders along the rooms' sides are.
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.86, 0.85, 0.84)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var front: float = -deep * 0.5 + MOUTH_INSET
	var wide: float = clampf(across * 0.24, MOUTH_WIDTH.x, MOUTH_WIDTH.y)
	var tall: float = clampf(minf(across, deep) * 0.3, MOUTH_HEIGHT + 1.4, MOUTH_ROCK_TALLEST)
	# The brow over the hole, the cave kit's own, its underside at the top of the hole.
	var brow: Mesh = NatureKit.mesh("cave_overhang")
	if brow != null:
		var stretch: float = (wide + 1.4) / NatureKit.width_of("cave_overhang")
		add_piece(brow, Transform3D(Basis.from_scale(Vector3(stretch, 1.0, 1.0)), Vector3(aside, MOUTH_HEIGHT - 3.25, front + 0.9)),
			kit_material(brow, look), "Brow")
	# Rock either side of the hole and over it, its face on the footprint's edge, and the hill behind:
	# [piece, across (share from the middle), behind the face (share of the depth), height (share of
	# the rock's), width (share of the footprint across)].
	var flank: float = maxf(across * 0.5 - absf(aside) - wide * 0.5, MOUTH_FLANK)
	var heap: Array[Array] = [
		["boulder_round_a", -1.0, 0.0, 0.92, 0.0], ["boulder_round_c", 1.0, 0.0, 0.84, 0.0],
		["boulder_round_b", 0.0, 0.10, 1.0, 0.30], ["boulder_round_c", -0.55, 0.30, 0.8, 0.34], ["boulder_round_a", 0.55, 0.32, 0.74, 0.34],
		["boulder_round_b", 0.0, 0.52, 0.8, 0.40], ["boulder_round_a", -0.4, 0.74, 0.5, 0.34], ["boulder_round_c", 0.42, 0.78, 0.46, 0.34]]
	for i: int in range(heap.size()):
		var entry: Array = heap[i]
		var piece: String = entry[0]
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh == null:
			continue
		var high: float = tall * float(entry[3])
		var width: float = float(entry[4]) * across if float(entry[4]) > 0.0 else flank
		var sx: float = width / NatureKit.width_of(piece)
		var sy: float = minf(high / NatureKit.height_of(piece), sx * CaveMouth.TALLEST)
		var sz: float = minf(sx, deep * 0.5 / NatureKit.width_of(piece))
		# The flanks stand beside the hole with their faces on the edge; the rest sit back from it.
		var x: float = aside + float(entry[1]) * ((wide + width) * 0.5 - 0.3) if float(entry[4]) <= 0.0 else float(entry[1]) * across * 0.5
		var z: float = front + width * 0.35 + float(entry[2]) * maxf(deep - width, 0.0)
		if float(entry[4]) > 0.0 and absf(float(entry[1])) < 0.01 and float(entry[2]) < 0.2:
			# The rock over the hole sits on the brow.
			var over := Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(sx, maxf(sy - MOUTH_HEIGHT / NatureKit.height_of(piece), sy * 0.35), sz)),
				Vector3(aside, MOUTH_HEIGHT - 0.2, front + 1.6))
			add_piece(mesh, over, Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Rock")
			continue
		var place := Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3(sx, sy, sz)), Vector3(x, 0.0, z))
		add_piece(mesh, place, Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK),
			"Rock" if i < 3 else "Hill")

## A way in set INTO a rock wall (MAPEDIT.90 round 3, the user, 2026-10-25, at the Bear's Cave west of Blunt Plains 9020: "Why
## can't the entrance be IN the wall beneath the room? ... it does not have to be this complete full blown cave entrance with the
## cave behind it ... Just the entrance, preferable with a fitting door leaf"; and "This kind of cave entrance from above fits
## everywhere, where we have a rock wall behind. West Moria gate is very similar"). ModelFooting.inset() builds it in place of
## the free-standing model where the land rises as a wall behind the way in, and moves it back so its front stands at the wall's
## foot: an opening recessed into the face (the dark of a shallow recess, nothing modelled behind it), a frame of rough rock
## either side, broken slabs layered over the lintel, a worn threshold stone, and in the opening the way's own leaf
## (inset_leaf()). Its front is z = 0, the opening's middle x = 0, its floor y = 0; it faces -Z, toward the room outside.
const INSET_WIDTH: float = 2.6
const INSET_HEIGHT: float = 3.3
## How deep the recess goes into the wall behind its front (the dark), and how far the frame's rock stands out of it.
const INSET_RECESS: float = 1.6
const INSET_PROUD: float = 0.5
## How far behind the front the dark of the recess begins: a leaf stands in front of it, between it and the frame.
const INSET_DARK: float = 0.6
## The leaves an inset may hold: none (the dark), a curtain of hanging roots, a shut stone leaf, a rough timber leaf.
const INSET_LEAVES: Array[String] = ["", "roots", "stone", "timber"]
const ROOT_BARK := Color(0.36, 0.28, 0.20)
const TIMBER_LEAF := Color(0.42, 0.33, 0.24)

## Builds the inset way in (see INSET_WIDTH; `crawl`: CaveMouth.CRAWL_SIZE), clearing what was built before. `leaf` one of INSET_LEAVES; `lintel` the slabs over it. `frame`: the bake's frame model (CaveMouth.frame_of(); MouthFrame.build()), else the rough rock posts and slabs.
func build_inset(look: Dictionary, leaf: String, lintel: bool = true, crawl: bool = false, frame: Dictionary = {}) -> void:
	for piece: MeshInstance3D in pieces:
		remove_child(piece)
		piece.queue_free()
	pieces.clear()
	var rock: Color = (look.get("tint", Palette.COUNTRY) as Color) * Color(1.04, 1.03, 1.0)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var tone: Color = MouthFrame.tone_of(frame, lintel, catalogue_of(), overlay_of())
	if not frame.is_empty() and MouthFrame.build(self, frame, tone, leaf):
		refresh_extent()
		return
	var wide: float = CaveMouth.CRAWL_SIZE.x if crawl else INSET_WIDTH
	var spring: float = (CaveMouth.CRAWL_SIZE.y if crawl else INSET_HEIGHT) - wide * 0.5
	MouthFrame.dark(self, wide * 0.5, spring, INSET_DARK, tone, 1.0)
	var seed: int = hash(look_seed())
	# The frame: a rough rock either side of the opening, leaning a little into the wall, standing out of it by INSET_PROUD.
	for side: float in [-1.0, 1.0]:
		var piece: String = "outcrop" if side < 0.0 else "outcrop_b"
		var mesh: Mesh = NatureKit.mesh(piece)
		if mesh == null:
			continue
		var high: float = spring + wide * 0.5 + 0.6 + 0.4 * float((seed >> (4 if side < 0.0 else 9)) & 3) / 3.0
		var sx: float = 1.5 / NatureKit.width_of(piece)
		var sy: float = high / NatureKit.height_of(piece)
		var turn := Basis(Vector3.UP, side * 0.35 + float(seed & 7) * 0.2) * Basis(Vector3.RIGHT, 0.08)
		add_piece(mesh, Transform3D(turn * Basis.from_scale(Vector3(sx, sy, sx)), Vector3(side * (wide * 0.5 + 0.5), -0.2, 0.55)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, rock, saturation, 0.0, Palette.DETAIL_ROCK), "Frame")
	# The lintel: broken slabs layered over the opening, each a little out of line with the one under it.
	var slab: Mesh = NatureKit.mesh("rock_f") if lintel else null   # a knoll's opening has no layered lintel (its natural lip is the outcrops)
	if slab != null:
		for layer: int in range(2):
			var jitter: float = float((seed >> (layer * 5 + 2)) & 15) / 15.0 - 0.5
			var span: float = wide + 1.5 - 0.4 * layer + 0.4 * jitter
			var thick: float = 0.8 - 0.15 * layer
			var scale := Vector3(span / NatureKit.width_of("rock_f"), thick / NatureKit.height_of("rock_f"), 1.9 / NatureKit.width_of("rock_f"))
			var at := Vector3(0.3 * jitter, spring + wide * 0.5 - 0.1 + 0.62 * layer, 0.75 + 0.3 * layer)
			add_piece(slab, Transform3D(Basis(Vector3.BACK, 0.09 * jitter) * Basis(Vector3.UP, 0.25 * jitter + PI * layer) * Basis.from_scale(scale), at),
				Palette.shade(slab.surface_get_material(0) as StandardMaterial3D, rock * Color(0.95, 0.95, 0.94), saturation, 0.0, Palette.DETAIL_ROCK), "Lintel")
	# The threshold: a worn flat stone at the floor, the ground running up to it.
	add_piece(ShapeLibrary.make_box(Vector3(wide + 0.5, 0.18, 0.9)), Transform3D(Basis(Vector3.UP, 0.04), Vector3(0.0, 0.0, 0.1)),
		plain_material(rock * Color(0.92, 0.91, 0.88)), "Threshold")
	inset_leaf(leaf, wide, spring, rock)
	refresh_extent()

## The leaf in an inset's opening: a curtain of long roots hanging from the lintel (a growth door: "longroots"), a shut leaf of
## stone (CaveKit's), a rough timber leaf of planks, or nothing (the dark).
## `deeper`: how much farther behind the front than the plain frame's the leaf stands (a frame model's opening, MouthFrame.build()). `toned`: `rock` is the face's own colour (MouthFrame.tone_of()), which a stone leaf is drawn in, not a tint over the kit's pale stone.
func inset_leaf(leaf: String, wide: float, spring: float, rock: Color, deeper: float = 0.0, toned: bool = false) -> void:
	match leaf:
		"roots":
			var bark: Material = plain_material(ROOT_BARK)
			# a curtain that shuts the opening: roots side by side across all of it, each hanging to the floor (the user, 2026-11-29:
			# "door leafs smaller than the opening they hide")
			var count: int = maxi(13, ceili(wide / 0.11))
			for i: int in range(count):
				var x: float = (float(i) / float(count - 1) - 0.5) * (wide - 0.1)
				var top: float = spring + sqrt(maxf(wide * wide * 0.25 - x * x, 0.0)) - 0.05
				var hang: float = top + 0.1
				var thick: float = lerpf(0.10, 0.16, face_hash01(i * 13 + 1))
				var root := ShapeLibrary.make_cylinder(thick * 0.5, thick, hang, 5)
				var lean := Basis(Vector3.BACK, (face_hash01(i * 5 + 2) - 0.5) * 0.18) * Basis(Vector3.RIGHT, (face_hash01(i * 11) - 0.5) * 0.12)
				add_piece(root, Transform3D(lean, Vector3(x, top - hang * 0.5, 0.3 + deeper + 0.15 * face_hash01(i * 3))), bark, "DoorLeaf")
		"stone":
			var door: Mesh = CaveKit.door_leaf()
			if door != null:
				var stone: ShaderMaterial = Palette.as_colour(door, 0, rock * Color(1.08, 1.08, 1.05), Palette.DETAIL_ROCK) if toned else Palette.shade(door.surface_get_material(0) as StandardMaterial3D, rock * Color(1.2, 1.2, 1.16), 0.0, 0.08)
				add_piece(door, Transform3D(Basis(), Vector3(0.0, 0.0, INSET_DARK - 0.15 + deeper)) * CaveKit.leaf_fit(door, Vector2(wide, spring + wide * 0.5), 0.32),
					stone, "DoorLeaf")
		"timber":
			var wood: Material = plain_material(TIMBER_LEAF)
			var planks: int = 4
			for i: int in range(planks):
				var x: float = (float(i) + 0.5) / float(planks) * wide - wide * 0.5
				var top: float = spring + sqrt(maxf(wide * wide * 0.25 - x * x, 0.0)) - 0.15
				add_piece(ShapeLibrary.make_box(Vector3(wide / planks - 0.04, top, 0.14)), Transform3D(Basis(), Vector3(x, top * 0.5, INSET_DARK - 0.1 + deeper)), wood, "DoorLeaf")
			for y: float in [0.8, spring * 0.9]:
				add_piece(ShapeLibrary.make_box(Vector3(wide - 0.2, 0.16, 0.08)), Transform3D(Basis(), Vector3(0.0, y, INSET_DARK - 0.22 + deeper)), wood, "DoorLeaf")

## A hash of `n` in 0..1, the same from load to load (the roots' lengths and leans).
static func face_hash01(n: int) -> float:
	return float(((n * 2654435761) & 0xFFFFFFFF) >> 8 & 0xFFFF) / 65535.0

## Whether a house or a hut of the world stands outside any settlement (Settlement): in rock and mountain, in the
## wilds, where a village's plastered house with its gable roof is wrong (the user, 2026-10-17). It is then a rough
## cabin (build_cabin()).
func wild(record: Dictionary) -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var outside: String = outside_room()
	if catalogue == null or not catalogue.rooms.has(outside):
		return false
	if StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD:
		return false
	return not Settlement.settled(catalogue.layout, catalogue.layout.cell_of(outside))

## A small rough cabin set into the slope for a house or hut outside a settlement, from the pieces we have: the timber wall set (hut_wall,
## hut_door) on the front and the two sides at a low height, the uphill back wall left as the hill's own rock (a heap of boulders), and the
## hut's thatch low over it. Smaller than a hut, a shelter more than a house. Its front faces -Z, the front room; ModelFooting sets its back into the slope.
func build_cabin(across: float, deep: float, look: Dictionary) -> void:
	var wall: Mesh = NatureKit.mesh("hut_wall")
	var door: Mesh = NatureKit.mesh("hut_door")
	if wall == null or door == null or bool(get_meta(INSIDE_ROW, false)):   # inside its room a hut, its rock heap no foot (FIX.539)
		build_hut(across, deep, look)
		return
	var side: float = clampf(minf(across, deep) * 0.32, 2.8, 4.0)
	var high: float = clampf(side * 0.6, 1.9, 2.4)
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.4) * HUT_WOOD * Color(0.85, 0.82, 0.78)
	var wood: ShaderMaterial = Palette.shade(wall.surface_get_material(0) as StandardMaterial3D, tint, 0.4)
	# Front (the door, quarter 1 faces -Z as in build_hut()) and the two sides; the back (quarter 3) is the hill.
	for quarter: int in [0, 1, 2]:
		add_piece(door if quarter == 1 else wall, Transform3D(Basis(Vector3.UP, quarter * PI * 0.5) * Basis.from_scale(Vector3(side, high, side)),
			Vector3.ZERO), wood, "Wall")
	var stone: Color = (look.get("tint", Palette.COUNTRY) as Color)
	var rock: Array[Array] = [["boulder", -0.4, 0.5, 1.0], ["rock", 0.0, 0.54, 1.1], ["boulder", 0.4, 0.5, 1.0], ["rock_tall", -0.15, 0.62, 0.7]]
	for i: int in range(rock.size()):
		var entry: Array = rock[i]
		var mesh: Mesh = NatureKit.mesh(str(entry[0]))
		if mesh == null:
			continue
		var scale: float = side * float(entry[3]) / NatureKit.width_of(str(entry[0]))
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3.ONE * scale),
			Vector3(side * float(entry[1]), 0.0, side * float(entry[2]))),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, stone, float(look.get("saturation", Palette.SATURATION)), 0.0,
				Palette.DETAIL_ROCK), "Rock")
	var roof: Mesh = NatureKit.mesh("hut_roof")
	if roof != null:
		var eaves: float = (side + 0.7) / NatureKit.width_of("hut_roof")
		add_piece(roof, Transform3D(Basis.from_scale(Vector3(eaves, side * 0.45 / NatureKit.height_of("hut_roof"), eaves)), Vector3(0.0, high, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint.lerp(THATCH, 0.75), MapRoof.ROOF_SATURATION, 0.02,
				Palette.DETAIL_THATCH), "Roof")

## A waymark (WAYMARK): a place's other way in from open land, a street or water, which no copy of the place's own model
## marks (FEAT.83 step 8; the user, 2026-10-23: "a small, muted marker instead of the big white place icon"). A leaning,
## tapered standing stone with a smaller stone at its foot, on a low slab of earth, at the front of the footprint, by the
## room it is entered from; inside that room, to one side of its spot, clear of the walk through the way.
func build_waymark(across: float, deep: float) -> void:
	var x: float = minf(across * 0.5 - 0.8, 2.0) if deep < Grid.SIZE * 0.5 else 0.0
	var z: float = 0.0 if deep < Grid.SIZE * 0.5 else -deep * 0.5 + 1.2
	var foot := CylinderMesh.new()
	foot.top_radius = 0.55
	foot.bottom_radius = 0.7
	foot.height = 0.2
	foot.radial_segments = 7
	add_piece(foot, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.8)), Vector3(x, 0.05, z)), plain_material(WAYMARK_FOOT), "Plinth")   # not Placement.FOOT: the stone's own base, part of its bounds
	var stone := CylinderMesh.new()
	stone.top_radius = 0.16
	stone.bottom_radius = 0.3
	stone.height = WAYMARK_HEIGHT
	stone.radial_segments = 5
	stone.rings = 1
	add_piece(stone, Transform3D(Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(1.0, 1.0, 0.7)), Vector3(x, WAYMARK_HEIGHT * 0.5, z)),
		plain_material(WAYMARK_STONE), "Stone")
	var low := CylinderMesh.new()
	low.top_radius = 0.12
	low.bottom_radius = 0.22
	low.height = 0.6
	low.radial_segments = 5
	add_piece(low, Transform3D(Basis(Vector3.FORWARD, 0.25), Vector3(x + 0.45, 0.3, z + 0.15)), plain_material(WAYMARK_STONE.darkened(0.12)), "Stone")

## A hut: planking on four sides and a door in the front under a steep pointed roof of thatch, the
## fantasy town kit's. Smaller than the footprint, as a hut is beside a house.
func build_hut(across: float, deep: float, look: Dictionary) -> void:
	var wall: Mesh = NatureKit.mesh("hut_wall")
	var door: Mesh = NatureKit.mesh("hut_door")
	if wall == null or door == null:
		build_house(across * 0.7, deep * 0.7, look)
		return
	var side: float = clampf(minf(across, deep) * 0.55, 3.0, 6.0)
	var high: float = clampf(side * 0.72, 2.6, 3.4)
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.45) * HUT_WOOD
	var wood: ShaderMaterial = Palette.shade(wall.surface_get_material(0) as StandardMaterial3D, tint, 0.45)
	# A panel is the east face of a unit cell; a quarter turn takes it round to each side, and the
	# one turned to -Z, towards the front room, has the door.
	for quarter: int in range(4):
		var mesh: Mesh = door if quarter == 1 else wall
		add_piece(mesh, Transform3D(Basis(Vector3.UP, quarter * PI * 0.5) * Basis.from_scale(Vector3(side, high, side)), Vector3.ZERO),
			wood, "Wall")
	var roof: Mesh = NatureKit.mesh("hut_roof")
	if roof != null:
		var eaves: float = (side + 0.9) / NatureKit.width_of("hut_roof")
		add_piece(roof, Transform3D(Basis.from_scale(Vector3(eaves, side * 0.8 / NatureKit.height_of("hut_roof"), eaves)), Vector3(0.0, high, 0.0)),
			Palette.shade(roof.surface_get_material(0) as StandardMaterial3D, tint.lerp(THATCH, 0.7), MapRoof.ROOF_SATURATION, 0.02,
				Palette.DETAIL_THATCH), "Roof")

## Whether the room outside the way in (outside_room()) stands in mountain or hill country, where a waymark is a cairn
## between rocks, not a signpost.
func open_air_outside() -> bool:
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var outside: String = outside_room()
	if catalogue == null or not catalogue.rooms.has(outside):
		return false
	return catalogue.layout.terrain_of(outside) in ["MOUNTAINS", "HILLS", "RAPIDS"]

## The marker of an open-air instance (the user, 2026-10-17, review 17: a trail, a ledge, a valley, a waterfall path or a
## glacier is no house): a trail going into a cleft between two rock outcrops, a cairn at its foot and a standing stone,
## from the pieces we have (rustic cairns, outcrops, a menhir, flat stones laid as the trodden way). Small, in the front of
## the footprint whatever its size (a hand sizes the footprint for the rooms, not the marker); the cleft faces -Z.
func build_trail(across: float, deep: float, look: Dictionary) -> void:
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var sat: float = float(look.get("saturation", Palette.SATURATION))
	# On a spot inside a room (7 across) it is a small mark, not a gateway the body walks into: everything scaled by the footprint.
	var k: float = clampf(minf(across, deep) / TRAIL_FULL, 0.4, 1.0)
	var gap: float = clampf(minf(across, deep) * 0.12, 1.4, 2.0) * k
	var reach: float = -clampf(deep * 0.25, 0.0, 2.0) * k
	var jaws: Array[Array] = [["outcrop", -1.0, 3.6, 0.35], ["outcrop_b", 1.0, 3.0, -0.4], ["rock_tall", -1.0, 2.2, 0.2], ["outcrop_c", 1.0, 2.0, -0.2]]
	for i: int in range(jaws.size()):
		var entry: Array = jaws[i]
		var mesh: Mesh = NatureKit.mesh(str(entry[0]))
		if mesh == null:
			continue
		var tall: float = float(entry[2]) * (0.9 if i % 2 == 0 else 1.0) * k
		var s: float = tall / NatureKit.height_of(str(entry[0]))
		var out: float = float(entry[1]) * (gap * 0.5 + tall * 0.18 + (0.7 * k if i >= 2 else 0.0))
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 1.7) * Basis(Vector3.FORWARD, float(entry[3]) * 0.12) * Basis.from_scale(Vector3(s, s, s)),
			Vector3(out, 0.0, reach + ((0.0 if i < 2 else -0.8) + 0.3 * i) * k)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Rock")
	# The trodden way: flat stones laid through the cleft.
	var flat: Mesh = NatureKit.mesh("rock_small_flat")
	if flat != null:
		for step: int in range(4):
			var w: float = 1.1 * k / NatureKit.width_of("rock_small_flat")
			add_piece(flat, Transform3D(Basis(Vector3.UP, step * 1.3) * Basis.from_scale(Vector3(w, 1.0, w)),
				Vector3(0.15 * (step % 2) - 0.1, 0.02, reach + (1.3 - step * 1.1) * k)),
				Palette.shade(flat.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Way")
	# The cairn at the cleft's foot, on its left.
	var cairn: Mesh = NatureKit.mesh("rustic_cairn")
	if cairn != null:
		var c: float = 1.5 * k / NatureKit.height_of("rustic_cairn")
		add_piece(cairn, Transform3D(Basis(Vector3.UP, 0.6) * Basis.from_scale(Vector3.ONE * c), Vector3(-gap * 0.5 - 1.1 * k, 0.0, reach + 2.0 * k)),
			Palette.shade(cairn.surface_get_material(0) as StandardMaterial3D, tint, sat, 0.0, Palette.DETAIL_ROCK), "Cairn")
	var stone: Mesh = NatureKit.mesh("menhir")
	if stone != null:
		var s: float = PATH_STONE * k / NatureKit.height_of("menhir")
		add_piece(stone, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(s * 0.55, s, s * 0.55)),
			Vector3(gap * 0.5 + 1.2 * k, 0.0, reach + 2.2 * k)), Palette.shade(stone.surface_get_material(0) as StandardMaterial3D,
			tint.lerp(Color.WHITE, 0.15), sat, 0.0, Palette.DETAIL_ROCK), "Stone")

## The footprint across which a trail marker is drawn full size (build_trail()); smaller footprints draw it scaled down.
const TRAIL_FULL: float = 16.0

## A forest's way in (MapLayout.ICONS "thicket", LayoutPlacement.forest_entrance()) stands no taller than this: the trees
## of an ordinary wood round it (TerrainDressing.dress_forest(): 3 to 4.6 units by its 0.8).
const THICKET_TALLEST: float = 4.4
## The footprint across which it is drawn full size; a smaller one draws it smaller, as a trail is (TRAIL_FULL).
const THICKET_FULL: float = 16.0
## The colours under the wood's palette: bark, the earth of a bank, the plaster of a ruined cottage's walls.
const BARK := Color(0.56, 0.47, 0.38)
const EARTH := Color(0.58, 0.48, 0.37)
const RUIN_PLASTER := Color(0.66, 0.63, 0.57)
## The bushes a thicket is grown of, and the low green round a mouth among roots.
const THICKET_BRUSH: Array[String] = ["hedge_leaf_wide", "hedge_leaf_b", "hedge_leaf_a", "hedge_leaf_d"]
const THICKET_LOW: Array[String] = ["fern", "hedge_leaf_d", "grass_large", "hedge_leaf_a"]

## A forest's way in (the user, 2026-10-18, MAPEDIT.63: "Needs some forest-instance type of entrance", not a house's door):
## a dark opening low in the growth, its gap towards the front room (-Z), in a ring of growth whose line wanders (no straight
## edge), no taller than the trees round it (THICKET_TALLEST), small at the front of the footprint as a trail is.
## `variant` (LayoutPlacement.forest_variant(), from the rooms' words):
## - thicket: a gap in brambles and bushes between two young trees;
## - fallen_trunk: the same with a fallen trunk laid over the gap, its stump of roots at one end;
## - willows: an opening between slender dark trees leaning in over it, the brush dark under them;
## - web: a web-hung opening between two old trunks;
## - bower: a dark bower of living wood: two trees leaning together, boughs arched over the way in, receding;
## - roots: a tunnel's mouth in the forest floor, low under a bank of earth with an old tree on it, roots over it and
##   splayed either side, ferns round.
## `ruin` puts the broken walls of a cottage behind the growth, glimpsed over it (the Decomposed Cottage).
## Every piece is the nature kit's, through the wood's palette; plain shapes where the kit is not installed.
func build_thicket(across: float, deep: float, look: Dictionary, variant: String, ruin: bool) -> void:
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var sat: float = float(look.get("saturation", Palette.SATURATION))
	var k: float = clampf(minf(across, deep) / THICKET_FULL, 0.4, 1.0)
	var gap: float = clampf(minf(across, deep) * 0.12, 1.4, 2.0) * k
	# Where the gap opens, and the middle of the ring of growth behind it.
	var front: float = -clampf(deep * 0.25, 0.0, 2.0) * k
	var middle := Vector3(0.0, 0.0, front + 1.4 * k)
	# Seeded by the space's stored number (SpaceSchema.seed_of(), FEAT.106), as every look a space seeds.
	var grain: float = float(posmod(look_seed().hash(), 997))
	var dim: bool = variant in ["willows", "web"]
	var leaf: Color = tint * (Color(0.70, 0.72, 0.68) if dim else Color.WHITE)
	var bark: Color = tint * BARK * (Color(0.72, 0.72, 0.72) if dim else Color.WHITE)
	# The dark of the way in, a rounded hollow set low behind the gap, a way to stoop through: lower under a trunk, and
	# lowest at the forest floor.
	var hole := ShapeLibrary.make_sphere(0.5, 1.0, 18, 9, true)
	# Its upper half only: nothing of it under the ground, where a lower floor in front would show it.
	var high: float = (0.75 if variant == "roots" else (1.2 if variant == "fallen_trunk" else 1.6)) * k
	var sunk: float = (0.35 if variant == "roots" else 0.0) * k
	add_piece(hole, Transform3D(Basis.from_scale(Vector3(gap, high * 2.0, 1.1 * k)), Vector3(0.0, -sunk, front + 0.75 * k)),
		OpeningDark.volume(hole, Vector3.BACK, bark), "Opening")
	# The ring of growth: from one side of the gap round the back to the other, its line wandering in and out.
	var low: bool = variant == "roots"
	var reach := Vector2(gap * 0.5 + 1.3 * k, 1.5 * k)
	var opening: float = asin(clampf((gap * 0.5 + 0.45 * k) / reach.x, 0.0, 0.95))
	var count: int = 7 if low or variant == "bower" else 9
	var brush: Array[String] = THICKET_LOW if low else THICKET_BRUSH
	var tallest: float = 0.9 if low else (1.5 if variant in ["thicket", "fallen_trunk"] else 1.2)
	for i: int in range(count):
		var turn: float = -PI * 0.5 + opening + (TAU - 2.0 * opening) * float(i) / float(count - 1)
		var wander: float = 1.0 + 0.16 * sin(grain * 0.37 + i * 2.3)
		var at: Vector3 = middle + Vector3(cos(turn) * reach.x, 0.0, sin(turn) * reach.y) * wander
		var wide: float = (1.2 + 0.5 * absf(sin(grain + i * 1.9))) * k
		# The growth either side of the gap keeps clear of it, however its line wanders.
		if absf(at.x) < gap * 0.5 + wide * 0.6 and at.z < middle.z:
			at.x = signf(at.x if at.x != 0.0 else 1.0) * (gap * 0.5 + wide * 0.6)
		var tall: float = tallest * (0.75 + 0.25 * absf(cos(grain * 0.5 + i * 1.3))) * k
		add_growth(brush[i % brush.size()], at, wide, tall, Basis(Vector3.UP, i * 1.7 + grain), leaf, sat, "Brush")
	match variant:
		"willows":
			var lean: Array[Array] = [["tree_mirk_c", -1.0, 0.45, 0.0, 0.24], ["tree_mirk_d", 1.0, 0.45, 0.1, 0.2],
				["tree_pale_c", -1.0, 1.2, 0.7, 0.16], ["tree_mirk_c", 1.0, 1.15, 0.8, 0.18]]
			for i: int in range(lean.size()):
				var entry: Array = lean[i]
				var side: float = float(entry[1])
				add_growth(str(entry[0]), Vector3(side * (gap * 0.5 + float(entry[2]) * k), 0.0, front + (0.5 + float(entry[3])) * k),
					0.9 * k, (3.9 - 0.3 * i) * k, Basis(Vector3.BACK, side * float(entry[4])) * Basis(Vector3.UP, i * 2.1), leaf, sat, "Tree")
		"web":
			for side: float in [-1.0, 1.0]:
				add_growth("tree_ancient_c" if side < 0.0 else "tree_mirk", Vector3(side * (gap * 0.5 + 0.35 * k), 0.0, front + 0.6 * k),
					1.0 * k, (4.1 if side < 0.0 else 3.8) * k, Basis(Vector3.UP, side * 1.3), leaf, sat, "Tree")
			var silk: ArrayMesh = TerrainDressing.web_mesh()
			var webs: Array[Array] = [[-0.3, 1.5, 0.55, 0.8], [0.32, 1.9, -0.5, 0.7], [0.0, 2.55, 0.15, 1.0]]
			for entry: Array in webs:
				add_piece(silk, Transform3D(Basis(Vector3.BACK, float(entry[2])) * Basis.from_scale(Vector3.ONE * float(entry[3]) * gap * 0.62),
					Vector3(float(entry[0]) * gap, float(entry[1]) * k, front + 0.45 * k)), silk.surface_get_material(0), "Web")
		"bower":
			for side: float in [-1.0, 1.0]:
				add_growth("tree_ancient" if side < 0.0 else "tree_ancient_b", Vector3(side * (gap * 0.5 + 0.7 * k), 0.0, front + 1.0 * k),
					1.4 * k, 3.6 * k, Basis(Vector3.BACK, side * 0.22) * Basis(Vector3.UP, side * 0.9), leaf, sat, "Tree")
			# Boughs twisted together over the way in, three arches going back into the dark.
			for arch: int in range(3):
				var bend: float = gap * 0.5 + (0.35 - 0.08 * arch) * k
				var centre := Vector3(0.05 * (arch - 1), 0.75 * k, front + (0.3 + 0.55 * arch) * k)
				arch_of_logs(centre, bend, bend * 1.35, 0.26 * k, 5, grain + arch, bark, sat, "Bough")
		"roots":
			add_growth("boulder", middle + Vector3(0.0, -0.25 * k, 0.35 * k), gap + 2.6 * k, 1.5 * k, Basis(Vector3.UP, grain), tint * EARTH, sat,
				"Earth", Palette.DETAIL_ROCK)
			add_growth("tree_ancient", middle + Vector3(0.15 * k, 0.6 * k, 0.9 * k), 1.6 * k, 3.6 * k, Basis(Vector3.UP, grain * 0.3), leaf, sat, "Tree")
			arch_of_logs(Vector3(0.0, -0.15 * k, front + 0.7 * k), gap * 0.55, 0.95 * k, 0.22 * k, 4, grain, bark, sat, "Root")
			# Roots splayed out over the floor either side of the mouth, from the bank down into the ground.
			for i: int in range(4):
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var row: float = 0.0 if i < 2 else 1.0
				var out: float = gap * 0.5 + (0.5 + 0.45 * row) * k
				add_log(Vector3(side * out, 0.18 * k, front + (0.9 + 0.35 * row) * k), 1.5 * k, 0.2 * k,
					Basis(Vector3.UP, side * (0.5 + 0.3 * row)) * Basis(Vector3.BACK, side * -0.32), bark, sat, "Root")
		_:
			# A thicket: two young trees behind the gap's sides; a fallen trunk over it where its words say one fell.
			for side: float in [-1.0, 1.0]:
				add_growth("tree_broadleaf_d" if side < 0.0 else "tree_young", middle + Vector3(side * (gap * 0.5 + 1.0 * k), 0.0, 0.6 * k),
					1.6 * k, (3.7 if side < 0.0 else 3.3) * k, Basis(Vector3.UP, grain + side), leaf, sat, "Tree")
			if variant == "fallen_trunk":
				var length: float = gap + 2.8 * k
				add_log(Vector3(0.25 * k, high + 0.3 * k, front + 0.85 * k), length, 0.62 * k, Basis(Vector3.UP, 0.14) * Basis(Vector3.BACK, 0.07),
					bark, sat, "Trunk")
				add_growth("stump", Vector3(-length * 0.5 + 0.1 * k, 0.0, front + 0.6 * k), 1.1 * k, 0.9 * k, Basis(Vector3.UP, grain), bark, sat, "Trunk")
	if ruin:
		# What is left of the cottage behind: two broken stubs of its walls over the growth, leaning a little. Built walls,
		# straight as built things are, their tops broken to two heights.
		var plaster: StandardMaterial3D = plain_material(tint * RUIN_PLASTER)
		var stubs: Array[Array] = [[-0.55, 1.9, 1.5, 0.12], [-0.2, 1.4, 0.7, 0.12], [0.75, 1.3, 1.1, -0.2]]
		for entry: Array in stubs:
			var block := ShapeLibrary.make_box(Vector3(float(entry[2]) * k, float(entry[1]) * k, 0.28 * k))
			add_piece(block, Transform3D(Basis(Vector3.UP, float(entry[3])) * Basis(Vector3.BACK, float(entry[3]) * 0.15),
				middle + Vector3(float(entry[0]) * reach.x, float(entry[1]) * k * 0.5 - 0.1 * k, reach.y * 0.55)), plaster, "Wall")

## A piece of the nature kit `piece` standing at `at` (the middle of its base on the ground there), `wide` across and `tall` high,
## turned by `turn`, each of its surfaces in the wood's palette (`tint`, `saturation`). Where the kit is not installed,
## a plain rounded shape of that size in the tint.
func add_growth(piece: String, at: Vector3, wide: float, tall: float, turn: Basis, tint: Color, saturation: float, label: String,
		detail: int = -1) -> void:
	# A tree of the kit's while the kit-trees trial is on (NatureKit.trial_looks()), the same one for the same place.
	if label == "Tree":
		piece = NatureKit.trial_swap(NatureKit.trial_looks(), piece, absi(("%s|%.2f|%.2f" % [piece, at.x, at.z]).hash()))
	var mesh: Mesh = NatureKit.mesh(piece)
	if mesh == null:
		var blob := ShapeLibrary.make_sphere(0.5, 1.0)
		add_piece(blob, Transform3D(turn * Basis.from_scale(Vector3(wide, tall, wide)), at + Vector3(0.0, tall * 0.5, 0.0)),
			plain_material(tint * Color(0.5, 0.56, 0.42)), label)
		return
	var box: AABB = mesh.get_aabb()
	var stretch := Vector3.ONE * wide / maxf(maxf(box.size.x, box.size.z), 0.001)
	stretch.y = tall / maxf(box.size.y, 0.001)
	add_kit_mesh(mesh, Transform3D(turn * Basis.from_scale(stretch), at - turn * (Vector3(box.get_center().x, box.position.y, box.get_center().z) * stretch)), tint, saturation,
		label, detail)

## A log of the kit `length` long and `thick` through, its middle at `at`, its length along X turned by `turn`; a plain
## round log where the kit is not installed.
func add_log(at: Vector3, length: float, thick: float, turn: Basis, tint: Color, saturation: float, label: String) -> void:
	var piece: String = "log_small" if length > thick * 3.3 else "log"
	var mesh: Mesh = NatureKit.mesh(piece)
	if mesh == null:
		var rod := ShapeLibrary.make_cylinder(0.5, 0.5, 1.0, 10)
		add_piece(rod, Transform3D(turn * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(thick, length, thick)), at),
			plain_material(tint), label)
		return
	var box: AABB = mesh.get_aabb()
	# The kit's log lies along X or along Z; laid along X here.
	var along: Basis = Basis() if box.size.x >= box.size.z else Basis(Vector3.UP, PI * 0.5)
	var native := Vector3(maxf(box.size.x, box.size.z), box.size.y, minf(box.size.x, box.size.z))
	var stretch := Vector3(length / maxf(native.x, 0.001), thick / maxf(native.y, 0.001), thick / maxf(native.z, 0.001))
	var shape: Basis = turn * Basis.from_scale(stretch) * along
	add_kit_mesh(mesh, Transform3D(shape, at - shape * box.get_center()), tint, saturation, label, -1)

## An arch of `segments` logs round `centre` (in the XY plane, facing -Z), `wide` to either side and `high` over it,
## `thick` through, each a little askew so that the arch wanders.
func arch_of_logs(centre: Vector3, wide: float, high: float, thick: float, segments: int, wobble: float, tint: Color, saturation: float,
		label: String) -> void:
	for m: int in range(segments):
		var a: float = PI * float(m) / float(segments)
		var b: float = PI * float(m + 1) / float(segments)
		var from := Vector3(cos(a) * wide, sin(a) * high, 0.0)
		var to := Vector3(cos(b) * wide, sin(b) * high, 0.0)
		var span: Vector3 = to - from
		var tilt: float = atan2(span.y, span.x)
		add_log(centre + (from + to) * 0.5 + Vector3(0.0, 0.0, 0.08 * sin(wobble + m * 2.1)), span.length() * 1.3, thick,
			Basis(Vector3.UP, 0.12 * sin(wobble * 0.7 + m)) * Basis(Vector3.BACK, tilt), tint, saturation, label)

## Each surface of the kit mesh `mesh` as a piece of its own in the wood's palette: a piece carries one material
## (add_piece(), set_faded()), as a model file's meshes do (model_meshes()).
func add_kit_mesh(mesh: Mesh, placement: Transform3D, tint: Color, saturation: float, label: String, detail: int) -> void:
	for surface: int in range(mesh.get_surface_count()):
		add_piece(surface_of(mesh, surface), placement, Palette.shade(mesh.surface_get_material(surface) as StandardMaterial3D, tint, saturation,
			0.0, detail), label)

## One surface of `mesh` as a mesh of its own (the mesh itself where it has one), made at each build as a model file's
## are (model_meshes()): a forest's way in has a few dozen.
static func surface_of(mesh: Mesh, surface: int) -> Mesh:
	if mesh.get_surface_count() == 1:
		return mesh
	var single := ArrayMesh.new()
	single.add_surface_from_arrays(mesh.surface_get_primitive_type(surface), GpuReadback.arrays(mesh, surface))
	return single

## A way on into open country drawn elsewhere -- the downs, a mountainside, a stretch of road -- which
## no building stands for: a signpost beside the way, a cairn at its foot and a standing stone across
## from it, so that it says a road leads on and claims no town.
func build_path(across: float, deep: float, look: Dictionary) -> void:
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color)
	var post: Mesh = NatureKit.mesh("signpost")
	var aside: float = minf(minf(across, deep), Grid.SIZE) * 0.3   # no wider than a cell: never past the ends of the room's side (FIX.531)
	if post != null:
		var s: float = PATH_POST / NatureKit.height_of("signpost")
		add_piece(post, Transform3D(Basis(Vector3.UP, PI * 0.8) * Basis.from_scale(Vector3.ONE * s), Vector3(-aside, 0.0, 0.0)),
			Palette.shade(post.surface_get_material(0) as StandardMaterial3D, tint.lerp(Color.WHITE, 0.3) * HUT_WOOD, 0.35), "Signpost")
	var cairn: Array[Array] = [["rock_small", -0.5, 0.4, 0.9], ["rock_small_a", 0.3, 0.6, 0.8], ["rock_small_c", 0.1, -0.2, 0.7],
		["rock_small", -0.1, 0.1, 1.2]]
	for i: int in range(cairn.size()):
		var entry: Array = cairn[i]
		var mesh: Mesh = NatureKit.mesh(str(entry[0]))
		if mesh == null:
			continue
		var s: float = float(entry[3]) / NatureKit.width_of(str(entry[0]))
		add_piece(mesh, Transform3D(Basis(Vector3.UP, i * 2.1) * Basis.from_scale(Vector3.ONE * s),
			Vector3(-aside + float(entry[1]), (0.35 if i == 3 else 0.0), float(entry[2]) + 0.6)),
			Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint, float(look.get("saturation", Palette.SATURATION)),
				0.0, Palette.DETAIL_ROCK), "Cairn")
	var stone: Mesh = NatureKit.mesh("menhir")
	if stone != null:
		var s: float = PATH_STONE / NatureKit.height_of("menhir")
		add_piece(stone, Transform3D(Basis(Vector3.UP, 0.7) * Basis(Vector3.RIGHT, 0.08) * Basis.from_scale(Vector3(s * 0.55, s, s * 0.55)),
			Vector3(aside, 0.0, 0.4)), Palette.shade(stone.surface_get_material(0) as StandardMaterial3D, tint.lerp(Color.WHITE, 0.15),
			float(look.get("saturation", Palette.SATURATION)), 0.0, Palette.DETAIL_ROCK), "Stone")

## A barrow: a round mound of turf in the ground's own colour and grain, rising out of the land with no rim --
## its foot sunk under the ground round it, under the lowest land of its cells -- and its way in set into its
## face towards the front room: a passage cut in, walled with stone, to a dark doorway under a capstone between
## two jambs, and a broken kerb of stones round its foot. It was a flattened sphere of a paler green lying
## on the land, a disc with a door frame on it: "wtf is this round thing". Within the footprint. On a floor
## that is no land -- a crypt under a temple -- it is a door in a wall.
func build_barrow(across: float, deep: float, look: Dictionary, record: Dictionary = {}) -> void:
	var ground: Dictionary = ground_of(record, look)
	if not bool(ground["land"]):
		build_door(across, deep, look)
		return
	var shape: Dictionary = barrow_shape(across, deep, float(ground["low"]))
	earthen = true
	var radius: float = shape["radius"]
	var sink: float = shape["sink"]
	var door_high: float = shape["door_high"]
	var door_wide: float = shape["door_wide"]
	var face: float = shape["face"]
	var cut: float = shape["cut"]
	var material := ShaderMaterial.new()
	material.shader = MapTerrain.GROUND_SHADER
	material.set_shader_parameter("ground_color", ground["tint"])
	material.set_shader_parameter("terrain_type", int(ground["type"]))
	material.set_shader_parameter("map_origin", ground["origin"])
	var mound: MeshInstance3D = add_piece(mound_mesh(shape), Transform3D.IDENTITY, material, "Mound")
	# See-through as the palette draws it while it stands in the way (set_faded()): the ground's shader has no
	# faded twin of its own.
	mound.set_meta("faded_material", Palette.faded(Palette.shade(null, ground["tint"], 1.0, 0.0, Palette.DETAIL_NONE)))
	var tint: Color = look.get("tint", Palette.COUNTRY)
	var saturation: float = float(look.get("saturation", Palette.SATURATION))
	var stone: ShaderMaterial = Palette.shade(null, tint * BARROW_STONE, saturation, 0.0, Palette.DETAIL_ROCK)
	# The dark of the way in, behind the doorway's face.
	var hollow := ShapeLibrary.make_box(Vector3(door_wide, door_high, 1.4))
	# Its front a little before the turf's face, which drops to the passage's floor there.
	add_piece(hollow, Transform3D(Basis(), Vector3(0.0, door_high * 0.5, face - 0.15 + 0.7)),
		OpeningDark.volume(hollow, Vector3.BACK, tint * BARROW_STONE), "Doorway")
	# Two jambs and a capstone over them, standing a little proud of the turf's face.
	for end: float in [-1.0, 1.0]:
		var jamb := ShapeLibrary.make_box(Vector3(BARROW_JAMB, door_high + 0.15, 0.9))
		add_piece(jamb, Transform3D(Basis(Vector3.UP, end * 0.04), Vector3(end * (door_wide + BARROW_JAMB) * 0.5, (door_high + 0.15) * 0.5 - 0.05,
			face - 0.05)), stone, "Jamb")
	var lintel := ShapeLibrary.make_box(Vector3(door_wide + BARROW_JAMB * 2.0 + 0.5, 0.6, 1.3))
	add_piece(lintel, Transform3D(Basis(Vector3.FORWARD, 0.03), Vector3(0.0, door_high + 0.4, face + 0.05)), stone, "Capstone")
	# The passage's walls, from the doorway out to where the mound runs into the ground, each stone as high
	# as the turf over it, so that the cut through the mound's face is walled and shows no bank of earth.
	var foot: float = -radius * float(shape["foot"])
	var z: float = face
	var k: int = 0
	while z > foot + 0.3:
		var length: float = minf(BARROW_WALL_STONE, z - foot)
		var middle: float = z - length * 0.5
		for end: float in [-1.0, 1.0]:
			var x: float = end * (cut - BARROW_WALL * 0.5)
			# Its top along the turf's fall from the stone's inner end to its outer, a little over it.
			var inner: float = mound_height(shape, Vector2(end * cut, z)) + 0.1
			var outer: float = mound_height(shape, Vector2(end * cut, z - length)) + 0.1
			if maxf(inner, outer) < 0.15:
				continue
			var tilt: float = atan2(inner - outer, length)
			# Deep enough that its foot stays under the floor at either end, however steeply its top falls.
			var tall: float = (inner + outer) * 0.5 + sink + length * 0.5 * absf(sin(tilt))
			var block := ShapeLibrary.make_box(Vector3(BARROW_WALL, tall, length / cos(tilt) - 0.08))
			var top := Vector3(x, (inner + outer) * 0.5, middle)
			var turn := Basis(Vector3.UP, (float((k * 7 + int(end + 1.0)) % 5) - 2.0) * 0.015) * Basis(Vector3.RIGHT, -tilt)
			add_piece(block, Transform3D(turn, top - turn * Vector3(0.0, tall * 0.5, 0.0)), stone, "Passage")
		z -= length
		k += 1
	# A broken kerb of stones round the foot, where the turf meets the ground, but across the passage.
	var ring: float = radius * float(shape["foot"]) + 0.25
	var count: int = maxi(8, roundi(TAU * ring / BARROW_KERB_STEP))
	var rock: Mesh = NatureKit.mesh("rock_small_a")
	for i: int in range(count):
		var angle: float = TAU * (i + 0.5) / count
		var at := Vector3(sin(angle) * ring, 0.0, -cos(angle) * ring)
		if at.z < 0.0 and absf(at.x) < cut + 1.2:
			continue
		var size: float = 1.2 + float((i * 5) % 4) * 0.13
		var turn := Basis(Vector3.UP, -angle + float(i % 3) * 0.3)
		if rock != null:
			var s: float = size / NatureKit.width_of("rock_small_a")
			add_piece(rock, Transform3D(turn * Basis.from_scale(Vector3(s, s * 1.3, s * 0.8)), at + Vector3.DOWN * 0.1),
				Palette.shade(rock.surface_get_material(0) as StandardMaterial3D, tint * BARROW_ROCK, saturation, 0.0, Palette.DETAIL_ROCK), "Kerb")
		else:
			var block := ShapeLibrary.make_box(Vector3(size, size * 0.5, size * 0.6))
			add_piece(block, Transform3D(turn, at + Vector3.UP * size * 0.2), stone, "Kerb")

## A barrow's measures on a footprint `across` by `deep`, with the land under it as low as `low` under the
## footprint's floor: the mound's radius to the end of its sunk skirt, where along it the turf meets the floor
## (`foot`, a share of the radius), how high it rises over the floor and how far its skirt goes under it, the
## door's height and width, where the face of the way in stands (along -Z, towards the front room), and how far out
## from the middle the passage's cut reaches to either side.
static func barrow_shape(across: float, deep: float, low: float = 0.0) -> Dictionary:
	var radius: float = minf(across, deep) * MOUND_SHARE
	var foot: float = radius * MOUND_FOOT
	var door_high: float = clampf(radius * 0.2, 1.6, BARROW_DOOR)
	var rise: float = maxf(foot * MOUND_RISE, door_high + 2.0)
	var sink: float = MOUND_SINK + clampf(-low, 0.0, rise * 0.5)
	var door_wide: float = door_high * 0.55
	var shape: Dictionary = {"radius": radius, "foot": MOUND_FOOT, "rise": rise, "sink": sink, "door_high": door_high,
		"door_wide": door_wide, "cut": door_wide * 0.5 + BARROW_JAMB + BARROW_WALL}
	# The face stands where the turf over the capstone is a little higher than the capstone's top.
	var over: float = (door_high + 1.1 + MOUND_EASE) / (rise + MOUND_EASE)
	shape["face"] = -foot * sqrt(maxf(1.0 - pow(minf(over, 1.0), 1.0 / MOUND_POWER), 0.0))
	return shape

## How high the mound stands at `at` (x, z in the model's frame) over the floor, before its passage is cut: a
## round (1 - t^2)^MOUND_POWER of its height, t the distance out as a share of the radius of its foot, which
## comes down level onto the floor there -- MOUND_EASE under it, so that it goes under the ground round it at
## the gentlest slope and shows no rim -- and a skirt from there on down to its sunk edge.
static func mound_height(shape: Dictionary, at: Vector2) -> float:
	var radius: float = shape["radius"]
	var foot: float = radius * float(shape["foot"])
	var r: float = at.length()
	if r <= foot:
		var t: float = r / foot
		return -MOUND_EASE + (float(shape["rise"]) + MOUND_EASE) * pow(1.0 - t * t, MOUND_POWER)
	var u: float = clampf((r - foot) / maxf(radius - foot, 0.01), 0.0, 1.0)
	return -MOUND_EASE - (float(shape["sink"]) - MOUND_EASE) * u * u * (3.0 - 2.0 * u)

## The mound's surface: a grid over its round, at mound_height(), with the passage cut down to under the floor
## in front of the face, between its walls. The grid has lines along the cut's edges and the face, so that
## both are sharp.
static func mound_mesh(shape: Dictionary) -> ArrayMesh:
	var radius: float = shape["radius"]
	var reach: float = radius + 0.2
	var step: float = maxf(radius / 22.0, 0.35)
	var face: float = shape["face"]
	var cut: float = shape["cut"]
	var bottom: float = -float(shape["sink"])
	var xs: Array[float] = []
	var zs: Array[float] = []
	var n: int = ceili(reach * 2.0 / step)
	for i: int in range(n + 1):
		xs.append(-reach + i * reach * 2.0 / n)
		zs.append(-reach + i * reach * 2.0 / n)
	for x: float in [-cut - 0.05, -cut, cut, cut + 0.05]:
		xs.append(x)
	for z: float in [face - 0.05, face]:
		zs.append(z)
	xs.sort()
	zs.sort()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var index: Dictionary[Vector2i, int] = {}
	var count: int = 0
	for j: int in range(zs.size()):
		for i: int in range(xs.size()):
			var at := Vector2(xs[i], zs[j])
			var y: float = mound_height(shape, at)
			if at.y < face and absf(at.x) < cut + 0.01:
				y = bottom
			tool.set_uv(Vector2(at.x, at.y))
			tool.add_vertex(Vector3(at.x, y, at.y))
			index[Vector2i(i, j)] = count
			count += 1
	for j: int in range(zs.size() - 1):
		for i: int in range(xs.size() - 1):
			# Only the squares of the grid the mound's round reaches into.
			var closest := Vector2(minf(absf(xs[i]), absf(xs[i + 1])) if xs[i] * xs[i + 1] > 0.0 else 0.0,
				minf(absf(zs[j]), absf(zs[j + 1])) if zs[j] * zs[j + 1] > 0.0 else 0.0).length()
			if closest > radius:
				continue
			var a: int = index[Vector2i(i, j)]
			var b: int = index[Vector2i(i + 1, j)]
			var c: int = index[Vector2i(i + 1, j + 1)]
			var d: int = index[Vector2i(i, j + 1)]
			for corner: int in [a, b, c, a, c, d]:
				tool.add_index(corner)
	tool.generate_normals()
	return tool.commit()

## The ground a model stands on, as LocalSpaceRoot.build_ground() lays its footprint's or the room it stands
## inside is floored: its colour, its terrain_type, whether it is land (grass, forest floor, rock) rather than
## paving or water, where it is in the world for the grain, and how low the land of the world lies under the
## footprint's cells below its floor, 0 or less. A field's, level, where the model stands in no space's root.
func ground_of(record: Dictionary, look: Dictionary) -> Dictionary:
	var found: Dictionary = {"tint": Color(str(MapRoomView.COLORS["FIELD"])), "type": 0, "land": true, "origin": Vector2.ZERO, "low": 0.0}
	var root: Node = get_parent()
	var catalogue: MapCatalogue = root.get("catalogue") as MapCatalogue if root != null else null
	var overlay: MapOverlay = root.get("overlay") as MapOverlay if root != null else null
	var outside: String = outside_room()
	if catalogue == null or overlay == null or not catalogue.rooms.has(outside):
		found["tint"] = (look.get("tint", Palette.COUNTRY) as Color) * Color(0.6, 0.66, 0.5)
		return found
	var terrain: String = GroundEdges.ground_terrain(catalogue, record, outside)
	found["tint"] = Color(str(MapRoomView.COLORS.get(terrain, "73796c"))) if GroundEdges.stated_ground(record) \
		else Color(str(overlay.resolve(catalogue, outside).get("ground_color", MapRoomView.COLORS.get(terrain, "73796c"))))
	found["type"] = int(GroundEdges.TYPES.get(terrain, 0))
	found["land"] = int(found["type"]) in GroundEdges.LAND_TYPES and not MapPresentation.is_indoor(catalogue, overlay, outside)
	var layout: MapLayout = catalogue.layout
	var placed: Transform3D = record.get("placement", Transform3D.IDENTITY)
	found["origin"] = Vector2(placed.origin.x, placed.origin.z)
	if bool(record.get("inside", true)) or not layout.has_land() or StringName(str(record.get("parent", MapLayout.WORLD))) != MapLayout.WORLD:
		return found
	# The land of the cells under the footprint, from its floor: the model's foot goes under the lowest.
	var half: Vector2 = LayoutPlacement.fit_units(record, Vector2.ONE * Grid.SIZE) * 0.5
	var low: float = 0.0
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1), Vector2.ZERO]:
		var at: Vector3 = placed * Vector3(corner.x * (half.x - 1.0), 0.0, corner.y * (half.y - 1.0))
		var cell := Vector3i(roundi(at.x / Grid.SIZE), roundi(-at.z / Grid.SIZE), 0)
		low = minf(low, layout.ground.at_cell(cell) - float(record.get("land", 0.0)))
	found["low"] = low
	return found

## The head of a stair, at the stairwell of the room the space is entered from, in the way's own frame
## (RoomWays: its room side -Z, the walls behind it +Z; `stairwell` gives its size, its hole and
## whether it goes up or down): round a way down, a low kerb of dressed stone on its three walled
## sides with a post at either side of its mouth; at the top of a way up, a landing, and no doorway:
## the door into the storey over the room is that room's, which is not drawn here.
func build_stair_head(stairwell: Dictionary, look: Dictionary, place: String = "") -> void:
	var size: Vector2 = stairwell.get("size", Vector2(1.8, 5.0))
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	if str(stairwell.get("way", "down")) == "down" and place in NATURAL_PLACES:
		StoneRing.build(self, hole, look, true)   # a natural place's way down: rough stones round the hole, no dressed kerb (FIX.518)
		return
	var stone: ShaderMaterial = Palette.shade(null, (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * KERB_STONE,
		1.0, 0.0, Palette.DETAIL_ROCK)
	if str(stairwell.get("way", "down")) == "down":
		StoneRing.border(self, hole, stone)   # flush with the ground: a kerb with posts read as blocking the way down
		return
	var back: float = size.y * 0.5
	var landing := ShapeLibrary.make_box(Vector3(size.x + 0.8, 0.3, 1.8))
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, WAY_UP - 0.15, back - 0.7)), stone, "Landing")
	# No doorway over it: the door at the top is the room upstairs', which is not drawn here, and a whole
	# arch stood on the landing in the room below -- "The exit up fully renders its doorway, even though
	# its up there in the other room".

## How tall the little door over a legend's home's way up stands (build_hatch()).
const HATCH_DOOR: float = 2.2

## The way up or down into a legend's home (LayoutPlacement.door_only()) at the stairwell of the room it is entered from:
## over a way down a timber trapdoor's frame round the hole, its leaf propped open against the far edge; at a way up a
## small door, two posts, a lintel and a plank leaf. Timber in the room's palette; nothing else of the home.
func build_hatch(stairwell: Dictionary, look: Dictionary) -> void:
	var size: Vector2 = stairwell.get("size", Vector2(1.8, 1.8))
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	var wood: StandardMaterial3D = plain_material((look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * LANDING_WOOD)
	var leaf_wood: StandardMaterial3D = plain_material((look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.3) * LANDING_WOOD * Color(0.8, 0.76, 0.72))
	if str(stairwell.get("way", "down")) == "down":
		var wide: float = clampf(hole.size.x, 1.0, 2.2)
		var deep: float = clampf(hole.size.y, 1.0, 2.2)
		var middle: Vector2 = hole.get_center()
		for edge: Array in [[Vector3(0.0, 0.0, -deep * 0.5), Vector3(wide + 0.3, 0.12, 0.15)], [Vector3(0.0, 0.0, deep * 0.5), Vector3(wide + 0.3, 0.12, 0.15)],
				[Vector3(-wide * 0.5, 0.0, 0.0), Vector3(0.15, 0.12, deep)], [Vector3(wide * 0.5, 0.0, 0.0), Vector3(0.15, 0.12, deep)]]:
			var board := ShapeLibrary.make_box(edge[1])
			add_piece(board, Transform3D(Basis(), Vector3(middle.x, 0.06, middle.y) + (edge[0] as Vector3)), wood, "Hatch")
		# The leaf, hinged at the far edge and propped open, leaning back over it.
		var leaf := ShapeLibrary.make_box(Vector3(wide, 0.08, deep))
		var hinge := Vector3(middle.x, 0.1, middle.y + deep * 0.5)
		var open := Basis(Vector3.RIGHT, deg_to_rad(-70.0))
		add_piece(leaf, Transform3D(open, hinge + open * Vector3(0.0, 0.0, -deep * 0.5)), leaf_wood, "HatchLeaf")
		return
	var across: float = clampf(size.x, 1.0, 1.6)
	for x: float in [-across * 0.5, across * 0.5]:
		var post := ShapeLibrary.make_box(Vector3(0.16, HATCH_DOOR, 0.16))
		add_piece(post, Transform3D(Basis(), Vector3(x, HATCH_DOOR * 0.5, 0.0)), wood, "Hatch")
	var lintel := ShapeLibrary.make_box(Vector3(across + 0.3, 0.16, 0.2))
	add_piece(lintel, Transform3D(Basis(), Vector3(0.0, HATCH_DOOR, 0.0)), wood, "Hatch")
	var plank := ShapeLibrary.make_box(Vector3(across - 0.12, HATCH_DOOR - 0.1, 0.06))
	add_piece(plank, Transform3D(Basis(), Vector3(0.0, (HATCH_DOOR - 0.1) * 0.5, 0.0)), leaf_wood, "HatchLeaf")

## The kinds of place whose way down is a hole in the land with rough stones round it (StoneRing), not a built head.
const NATURAL_PLACES: Array[String] = ["cave", "mine", "barrow"]

## The rim of a shaft, at the stairwell of the room the space is entered from: round a hole down, a
## ring of rough stones (StoneRing) over a cave, a mine or a barrow and a low kerb of dressed stone
## anywhere else; over a climb up, a landing at the height of the storey over the
## room, timber for a ladder, a rope or a tree and a ledge of rock for a climb over rock.
func build_shaft_rim(stairwell: Dictionary, look: Dictionary, place: String) -> void:
	var size: Vector2 = stairwell.get("size", Vector2(2.0, 2.0))
	var hole: Rect2 = stairwell.get("hole", Rect2(-size / 2.0, size))
	var way_kind: String = str(stairwell.get("kind", ""))
	var natural: bool = place in NATURAL_PLACES or way_kind in ["climb", "hole"]
	var tint: Color = (look.get("tint", Palette.COUNTRY) as Color).lerp(Color.WHITE, 0.25)
	if str(stairwell.get("way", "down")) == "down":
		# Rough stones round a natural place's hole, open toward the room; a flat border of dressed stone anywhere else. Never the castle
		# kit's battlement ring (FIX.518: it stood as a dark crenellated block on a foot of rock, 121446), nothing across the way.
		if natural:
			StoneRing.build(self, hole, look, true)
		else:
			StoneRing.border(self, hole, Palette.shade(null, tint * KERB_STONE, 1.0, 0.0, Palette.DETAIL_ROCK))
		return
	var rock: bool = way_kind == "climb"
	var material: ShaderMaterial = Palette.shade(null, tint * (KERB_ROCK if rock else LANDING_WOOD), 1.0, 0.0, Palette.DETAIL_ROCK)
	var landing := ShapeLibrary.make_box(Vector3(size.x + 1.4, 0.35, size.y + 1.4))
	add_piece(landing, Transform3D(Basis(), Vector3(0.0, WAY_UP - 0.2, 0.0)), material, "Landing")
	if rock:
		return
	# A rail on the landing's three sides away from the room.
	for rail: Array in [[Vector3(size.x + 1.4, 0.12, 0.12), Vector3(0.0, WAY_UP + 0.75, (size.y + 1.4) * 0.5)],
			[Vector3(0.12, 0.12, size.y + 1.4), Vector3(-(size.x + 1.4) * 0.5, WAY_UP + 0.75, 0.0)],
			[Vector3(0.12, 0.12, size.y + 1.4), Vector3((size.x + 1.4) * 0.5, WAY_UP + 0.75, 0.0)]]:
		var bar := ShapeLibrary.make_box(rail[0])
		add_piece(bar, Transform3D(Basis(), rail[1]), material, "Rail")

## The castle kit's wooden door, standing with its face across Z at `at`. In an arch whose opening `opening` is
## (CaveKit.opening(), the arch stretched `wide` times along X), it fills it, jamb to jamb and up to the crown (FIX.261);
## else it stands DOOR_HEIGHT tall.
func add_door(at: Vector3, tint: Color, opening: Dictionary = {}, wide: float = 1.0) -> void:
	var mesh: Mesh = NatureKit.mesh("tower_door")
	if mesh == null:
		return
	var stretch: float = DOOR_HEIGHT / NatureKit.height_of("tower_door")
	var scale := Vector3.ONE * stretch
	var bounds: AABB = mesh.get_aabb()
	if not opening.is_empty() and bounds.size.z > 0.0 and bounds.size.y > 0.0:
		# Turned a quarter, the model's depth (Z) runs across the arch.
		scale = Vector3(stretch, float(opening["top"]) / bounds.size.y, 2.0 * float(opening["half"]) * wide / bounds.size.z)
	add_piece(mesh, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(scale), at),
		Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, tint * Color(0.72, 0.6, 0.48), 0.35), "Door")

func kit_material(mesh: Mesh, look: Dictionary) -> ShaderMaterial:
	return Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, look.get("tint", Palette.COUNTRY),
		float(look.get("saturation", Palette.SATURATION)))

## Shared by every piece of this tint (MaterialLibrary), so never changed afterwards: set_faded() swaps in a copy.
static func plain_material(tint: Color) -> StandardMaterial3D:
	return MaterialLibrary.standard(tint, 0.95)

func add_piece(mesh: Mesh, placement: Transform3D, material: Material, label: String) -> MeshInstance3D:
	var view := MeshInstance3D.new()
	view.name = label
	view.mesh = mesh
	view.transform = placement
	view.material_override = material
	view.set_meta("opaque_material", material)
	# What the piece is, which its node name keeps only while no other piece has it (Godot renames the rest).
	view.set_meta("label", label)
	add_child(view)
	pieces.append(view)
	return view

func refresh_extent() -> void:
	extent = AABB()
	for piece: MeshInstance3D in pieces:
		var box: AABB = piece.transform * piece.mesh.get_aabb()
		extent = box if extent.size == Vector3.ZERO else extent.merge(box)

## See-through, while the model stands between the camera and whoever it follows.
func set_faded(value: bool) -> void:
	if value == faded:
		return
	faded = value
	for piece: MeshInstance3D in pieces:
		var material: Material = piece.get_meta("opaque_material") as Material
		if value and piece.has_meta("faded_material"):
			piece.material_override = piece.get_meta("faded_material") as Material
			continue
		piece.material_override = (Palette.faded(material as ShaderMaterial, FADE_OPACITY) if material is ShaderMaterial else MaterialLibrary.see_through(material, FADE_OPACITY)) if value else material

## Whether the model is in the way of a look from `from` at `to` (the feet): the eye in its box (MARGIN, in its own frame), or
## the line to the body's middle crossing its own triangles (ModelSight.covers(): the box alone took in a body beside it, FIX.624).
func blocks(from: Vector3, to: Vector3) -> bool:
	if pieces.is_empty():
		return false
	var inverse: Transform3D = global_transform.affine_inverse()
	var margin: float = MARGIN / maxf(global_transform.basis.get_scale().x, 0.001)
	var box := AABB(extent.position - Vector3(margin, 0.0, margin), extent.size + Vector3(margin * 2.0, 0.0, margin * 2.0))
	return box.has_point(inverse * from) or (box.intersects_segment(inverse * from, inverse * ModelSight.middle(to)) != null and ModelSight.covers(pieces, from, to))
