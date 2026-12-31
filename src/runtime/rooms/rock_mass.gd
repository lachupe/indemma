class_name RockMass
extends RefCounted
const LapSpy_rock_mass = preload("res://tools/lap_spy.gd")

# The rock a cave drawn in place stands in, seen from outside (LocalSpaceRoot.build_cap()): a rocky hill
# or outcrop with the cave's mouth a dark opening in its face.
#
# It was a box of rock over each cell with the nature kit's flat slab on top ("drawn outside as it it was
# some sort of a building"), then a mound made for the room's own cell alone: over one cell that was a low
# dome, turfed all over and faceted, held flat past the walls and falling at seventy-five degrees where a
# room stands beyond, cut square round the cell and slotted to its mouth -- "this cave looks like some
# kind of artificial bunker". Now:
#   - the rock covers the room's cells and a massif of free cells behind and beside it (build_cap() chooses
#     them), and rises to a crown of eight to ten over the massif, or over the room where it has none, so
#     that the face over the mouth climbs into the hill;
#   - over the room's own cells it keeps clear of the tops of the cave kit's walls (EDGE), and it rounds
#     over the backs of the walls outside them (WALL_BACK, WALL_TOP) with no flat shoulder;
#   - it comes down to the land wherever the land is (the heights build_cap() hands in), in a long flank
#     where nothing stands beyond and in a shorter concave run with boulders at its toe where a room does,
#     whose floor it leaves clear past CLOSE_REACH; the foot wanders with the noise, so that no edge of it
#     follows a cell's;
#   - its mouth is a dark opening in a face of rock at the back of a cleft cut into the hill (mouth_face()):
#     the face stands in front of the kit's rock with a hole in it (MapRoomView), which no longer shows from
#     outside, the opening's outline wanders, the dark behind it (veil()) hides the room, the cleft's sides
#     are the hill's flank turning in, outcrops break out of the brow either side, and a few stones lie at
#     the face's foot, each side unlike the other: no door, no frame, no slot;
#   - it is bare grey-brown rock with turf only in patches on its crown, one smooth-shaded mesh drawn in
#     vertex colours (its normals worked out from its heights), so that it reads as a hill, not facets.
#
# Three looks, chosen from the country the cave is entered from and from its words (style_for()), or all
# of one:
#   knoll  a rounded hill of rock, turfed in patches, a stone or two and some growth on it;
#   crag   higher and steeper, broken into ledges, bare, with broad rocks breaking out along its crown;
#   tor    a lower core, turfed in patches, heaped with the nature kit's boulders and outcrops.
# Every part of it is seeded from the space, so a cave keeps its rock in every build.

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

const STYLES: Array[String] = ["knoll", "crag", "tor"]
## The look every cave takes, over style_for(), for comparing them; "" leaves it to the country.
static var forced: String = ""

## The grid the rock is drawn on: ten steps to a room's side, so the rooms' edges lie on its lines, and
## reaching MARGIN past the rock's cells, as far as a flank may run.
const STEP: float = 1.6
const MARGIN: float = 12.8
## The least the rock stands over the floor anywhere over the room's cells: clear of the tops of the kit's
## walls, which vary_wall() raises to at most 4.37.
const EDGE: float = 4.45
## How far out of a room the backs of its walls reach (1.08), which the rock rounds over before it falls,
## and the least it stands there: the walls stand 4.05 to 4.37, and a sliver of the tallest may show as
## the rock's own.
const WALL_BACK: float = 1.15
const WALL_TOP: float = 4.2
## Where the grid's first ring of points out of a room's edge stands (Field.wall_ring()): on the walls' backs, inside
## WALL_BACK, where sample() holds the rock at WALL_TOP. A point left a STEP out lies past the walls' backs, where a flank
## over a room's floor beyond (FLOOR_REACH) has already fallen, and the faces from the edge to it cut under the walls'
## tops between the two (the knoll's, crag's and tor's crowded side, local_spaces_synthetic_smoke).
const WALL_RING: float = 1.0
## How high the rock stands at a room's edge, and at the edge of the massif, where no wall stands.
const RIM: float = 5.7
const MASSIF_RIM: float = 4.3
## How far out a flank runs where a room stands beyond: over no more of that room's floor than this.
const CLOSE_REACH: float = 4.4
## How far out a flank runs over a room's floor beyond the rock: a small overhang past the room's wall, never into the room
## (the user, 2026-10-18, of the rock lids: "their sizes and creep into neighbour rooms"). It ran CLOSE_REACH, 4.4 of a
## 16-unit room. The mouth's cleft keeps CLOSE_REACH.
const FLOOR_REACH: float = 2.0
## How far at most it wanders out past FLOOR_REACH along the edge (floor_reach()): at 2.0 everywhere the 4.2 of rock over the
## walls' backs fell to the floor within 0.85 units, a vertical face along the cells' straight side, "boxes" (the lids at 745
## and 555, 2026-10-18). Wandering between 2.0 and 3.6 the face leans back at 55 to 70 degrees and its foot follows no line.
const FLOOR_WANDER: float = 1.6
## How high the rock's edge stands where a room's floor lies beyond it (Field.sample()): over the walls' tops (4.05 to 4.37)
## by a little, not RIM's 5.7, which fell to that floor within FLOOR_REACH as a sheer face.
const CLOSE_RIM: float = 4.75
## The least run a face down to a room's floor beyond has for each unit it drops (Field.sample()): 0.42 leans it back to
## about 67 degrees.
const LEAN: float = 0.42
## The steepest a flank's run may bow (flank()'s power): past 1.6 its top stood near vertical over the knee.
const BOW_MOST: float = 1.6
## How far under the land a flank ends, so that no edge of it stands over the ground.
const SINK: float = -0.7
## How much of its run a flank's foot wanders in by, where nothing stands beyond and where a room does, and
## how far the rock's edge rises and falls along it.
## Where a room stands beyond, the foot wandered in by 0.28 of its run and the edge rose and fell by 0.6 until the
## rivers package (2026-09-30): along a row of rooms the rock's brow ran as a straight line along the cells' side, a
## square massif ("the rocky hill massifs have straight square outlines", the user of the South Downs, 104190).
const WANDER: float = 0.45
const CLOSE_WANDER: float = 0.55
const RIM_WANDER: float = 1.3
## How far a free flank's foot swings out and in besides, and how far at most the massif's edge pulls back into
## its cells.
const SWING: float = 1.6
const RECEDE: float = 4.0
## How concave a flank's run is below the walls' backs: 1 is a straight slope, more a steep face whose foot
## flattens into the land.
const CONCAVE: float = 1.5
## How far either side of the line between two cells beyond the rock their flanks' runs blend.
const BLEND: float = 6.0
## How much lower the crown stands a room's width from its peak, and the most the land under a cell of the
## massif may stand off the cave's floor.
const PEAK_FALL: float = 2.4
const MASSIF_GROUND: float = 3.5
## The most cells a massif takes: behind the room, beside it and the corner between, a hill of two by two
## cells with the room in it. More stood as a table of rock.
const MASSIF_CELLS: int = 3
## The mouth (mouth_face()): the cleft cut into the hill in front of the hole, how wide either side of its
## middle its floor is at the cut, how much wider for every unit out, and how far its sides take to rise to
## the flank; where the cut stands -- a line of the grid, just in front of the kit's rock with a hole in it,
## whose face stands 1.23 out of the room -- and how far either side of the middle the rock over it stands
## uncut, which the cleft's sides stay within; and the opening in the face, how wide either side of its middle
## at its foot and how high.
const MOUTH_HALF: float = 1.25
const MOUTH_FLARE: float = 0.55
const CHEEK: float = 1.6
const FACE_OUT: float = STEP
const FACE_HALF: float = STEP * 2.0
const OPENING_HALF: float = 1.1
const OPENING_TOP: float = 3.3
## The least the hill stands at the cut over the kit's rock with a hole in it (4.05 high) and the dark behind
## the opening: the brow over the opening.
const BROW_TOP: float = 4.45
## The dark behind the opening (veil()): how far out of the room it stands, between the kit's rock and the
## face, how wide either side of the middle (the kit's rock is 4 wide) and how high (it stands 4.05).
const VEIL_OUT: float = 1.28
const VEIL_HALF: float = 2.08
const VEIL_TOP: float = 3.9

## Each look's shape: the crown's height over the floor at its peak, how steeply the rock leaves its edge
## (rising inward, falling outward), how far out a flank runs where nothing stands beyond, the rise and fall
## of its surface (broad and fine), the height of its ledges (none but on a crag), how much of its crown is
## turf, and how much higher than RIM it stands at a room's edge.
const SHAPES: Dictionary = {
	"knoll": {"crown": 9.4, "slope": 0.85, "flank": 10.0, "rough": 0.6, "fine": 0.16, "ledge": 0.0, "turf": 0.42, "rim": 0.0},
	"crag": {"crown": 10.0, "slope": 1.2, "flank": 8.2, "rough": 1.1, "fine": 0.3, "ledge": 1.25, "turf": 0.1, "rim": 0.4},
	"tor": {"crown": 8.8, "slope": 0.9, "flank": 9.2, "rough": 0.5, "fine": 0.14, "ledge": 0.0, "turf": 0.32, "rim": -0.2},
}

## The sides as MapRoomView keeps them -- west, north, east, south -- as steps between cells, north
## being +y on the map and -z in the world.
const CELL_STEPS: Array[Vector2i] = [Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1)]

# The words that make a cave's rock a crag or a tor, whatever the country: a cliff, a crag, a rocky slope; a
# tor, boulders, outcrops.
# (the list: data/vocab/room_words.json, "rock_mass.CRAG_WORDS")

## The look for a cave entered from a room of `terrain` whose name and words are `words`: a crag where the
## words say cliff, crag or rocky slope, a tor where they say tor, boulders or outcrops; else a crag in the
## mountains, a tor in the hills, and elsewhere a knoll.
static func style_for(terrain: String, words: String = "") -> String:
	LapSpy_rock_mass.lap("rock_mass:150")
	if not forced.is_empty():
		LapSpy_rock_mass.lap("rock_mass:151")
		return forced
	LapSpy_rock_mass.lap("rock_mass:152")
	var said: String = words.to_lower()
	LapSpy_rock_mass.lap("rock_mass:153")
	if not said.is_empty():
		LapSpy_rock_mass.lap("rock_mass:154")
		if WordLists.rx("rock_mass.CRAG_WORDS").search(said) != null:
			LapSpy_rock_mass.lap("rock_mass:155")
			return "crag"
		LapSpy_rock_mass.lap("rock_mass:156")
		if WordLists.rx("rock_mass.TOR_WORDS").search(said) != null:
			LapSpy_rock_mass.lap("rock_mass:157")
			return "tor"
	LapSpy_rock_mass.lap("rock_mass:158")
	match terrain:
		"MOUNTAINS":
			LapSpy_rock_mass.lap("rock_mass:160")
			return "crag"
		"HILLS":
			LapSpy_rock_mass.lap("rock_mass:162")
			return "tor"
	LapSpy_rock_mass.lap("rock_mass:163")
	return "knoll"

## Builds the rock over `cells`, the room's (x east, y north, in rooms, in the frame the rock is drawn in),
## and `massif`, the free cells beside and behind them it rises over. `mouths` are the sides of the room's
## cells that are a cave's mouth and `crowded` those of any of its cells with a room beyond them, each as
## {"cell": Vector2i, "side": int}; `floors` more cells where a room stands, whose floor it leaves clear
## past CLOSE_REACH; `ground` how high the ground stands in each cell round it off the cave's floor, the
## floor of the room there or the land, 0 where it does not say. `look` holds its colours: "rock_colour" and
## "turf_colour", and the "tint" and "saturation" the pieces on it are drawn in. Returns the rock, whose
## children are the dark in its mouths and the pieces on it.
static func build(cells: Array[Vector2i], mouths: Array[Dictionary], crowded: Array[Dictionary], seed: int,
		style: String, look: Dictionary, massif: Array[Vector2i] = [], ground: Dictionary[Vector2i, float] = {},
		floors: Array[Vector2i] = [], land: Callable = Callable()) -> MeshInstance3D:
	LapSpy_rock_mass.lap("rock_mass:176")
	var rock_colour: Color = look.get("rock_colour", Palette.COUNTRY * RockSkin.TONE)
	LapSpy_rock_mass.lap("rock_mass:177")
	var turf_colour: Color = look.get("turf_colour", Color(Vocab.ground_colour("FIELD")))
	LapSpy_rock_mass.lap("rock_mass:178")
	var heights: PackedStringArray = []
	LapSpy_rock_mass.lap("rock_mass:179")
	var keys: Array[Vector2i] = ground.keys()
	LapSpy_rock_mass.lap("rock_mass:180")
	keys.sort()
	LapSpy_rock_mass.lap("rock_mass:181")
	for cell: Vector2i in keys:
		LapSpy_rock_mass.lap("rock_mass:182")
		heights.append("%d,%d:%.2f" % [cell.x, cell.y, ground[cell]])
	LapSpy_rock_mass.lap("rock_mass:183")
	var key: String = "%d|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [seed, style, cells, mouths, crowded, massif, floors, ";".join(heights),
		rock_colour.to_html(), turf_colour.to_html(), land.is_valid()]
	LapSpy_rock_mass.lap("rock_mass:185")
	if not _made.has(key):
		LapSpy_rock_mass.lap("rock_mass:186")
		_made[key] = make(cells, mouths, crowded, seed, style, massif, ground, floors, rock_colour, turf_colour, land)
		LapSpy_rock_mass.lap("rock_mass:187")
		_made[key]["material"] = RockSkin.material(_made[key]["base"])
	LapSpy_rock_mass.lap("rock_mass:188")
	var made: Dictionary = _made[key]
	LapSpy_rock_mass.lap("rock_mass:189")
	var node := MeshInstance3D.new()
	LapSpy_rock_mass.lap("rock_mass:190")
	node.name = "RockCap"
	LapSpy_rock_mass.lap("rock_mass:191")
	SightLand.mark(node)
	LapSpy_rock_mass.lap("rock_mass:192")
	node.mesh = made["rock"]
	# What of it stands over the rooms themselves, up to its crown: what the window asks of it when it
	# fades the rock for being in the way (LocalSpaceRoot.update_lids()), without its flanks or its massif.
	LapSpy_rock_mass.lap("rock_mass:195")
	node.set_meta("rooms_box", made["rooms_box"])
	LapSpy_rock_mass.lap("rock_mass:196")
	var material: Material = made["material"]
	LapSpy_rock_mass.lap("rock_mass:197")
	node.material_override = material
	LapSpy_rock_mass.lap("rock_mass:198")
	node.set_meta("opaque_material", material)
	LapSpy_rock_mass.lap("rock_mass:199")
	DrawReach.none(node)
	LapSpy_rock_mass.lap("rock_mass:200")
	if made["veil"] != null:
		LapSpy_rock_mass.lap("rock_mass:201")
		var veil := MeshInstance3D.new()
		LapSpy_rock_mass.lap("rock_mass:202")
		veil.name = "Mouth"
		LapSpy_rock_mass.lap("rock_mass:203")
		veil.mesh = made["veil"]
		LapSpy_rock_mass.lap("rock_mass:204")
		var dark: ShaderMaterial = OpeningDark.arch(OPENING_HALF, OPENING_TOP - OPENING_HALF, RockSkin.TONE)
		LapSpy_rock_mass.lap("rock_mass:205")
		veil.material_override = dark
		LapSpy_rock_mass.lap("rock_mass:206")
		veil.set_meta("opaque_material", dark)
		LapSpy_rock_mass.lap("rock_mass:207")
		DrawReach.none(veil)
		LapSpy_rock_mass.lap("rock_mass:208")
		node.add_child(veil)
	LapSpy_rock_mass.lap("rock_mass:209")
	for entry: Array in made["pieces"]:
		LapSpy_rock_mass.lap("rock_mass:210")
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		LapSpy_rock_mass.lap("rock_mass:211")
		if mesh == null:
			LapSpy_rock_mass.lap("rock_mass:212")
			continue
		LapSpy_rock_mass.lap("rock_mass:213")
		var part := MeshInstance3D.new()
		LapSpy_rock_mass.lap("rock_mass:214")
		part.name = "Piece"
		LapSpy_rock_mass.lap("rock_mass:215")
		part.mesh = mesh
		LapSpy_rock_mass.lap("rock_mass:216")
		if bool(entry[2]):
			LapSpy_rock_mass.lap("rock_mass:217")
			SightLand.mark(part)
		LapSpy_rock_mass.lap("rock_mass:218")
		part.transform = entry[1]
		LapSpy_rock_mass.lap("rock_mass:219")
		var piece_material: ShaderMaterial = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, look.get("tint", Palette.COUNTRY),
			float(look.get("saturation", Palette.SATURATION)), 0.0, Palette.DETAIL_ROCK if bool(entry[2]) else -1)
		LapSpy_rock_mass.lap("rock_mass:221")
		part.material_override = piece_material
		LapSpy_rock_mass.lap("rock_mass:222")
		part.set_meta("opaque_material", piece_material)
		LapSpy_rock_mass.lap("rock_mass:223")
		DrawReach.none(part)
		LapSpy_rock_mass.lap("rock_mass:224")
		node.add_child(part)
	LapSpy_rock_mass.lap("rock_mass:225")
	return node

const SHELL_FACES: StringName = &"shell_faces"
const SHELL_SHADER: Shader = Palette.CAVE_TOP_SHADER
const CAVE_STONES: Dictionary[String, String] = {
	"stone_maps": "res://assets/mountain/cave_stones_albedo_height.png",
	"stone_normals": "res://assets/mountain/cave_stones_normals.png",
}
const CAVE_STONE_LAYERS: Array[String] = ["", "ice", "hewn", "earth", "mud", "wood", "bark", "web", "granite", "marble", "basalt",
	"limestone", "chalk", "sandstone", "slate", "obsidian"]
static func loaded(path: String) -> Resource:
	LapSpy_rock_mass.lap("rock_mass:236")
	return load(path) if ResourceLoader.exists(path) else null

static func shell_face(catalogue: MapCatalogue, id: String) -> ShaderMaterial:
	LapSpy_rock_mass.lap("rock_mass:239")
	if catalogue == null:
		LapSpy_rock_mass.lap("rock_mass:240")
		return null
	LapSpy_rock_mass.lap("rock_mass:241")
	var store: TileStore = TileStore.of(catalogue)
	LapSpy_rock_mass.lap("rock_mass:242")
	if not store.owns(id):
		LapSpy_rock_mass.lap("rock_mass:243")
		return null
	LapSpy_rock_mass.lap("rock_mass:244")
	var colour: String = store.rock_of[id]
	LapSpy_rock_mass.lap("rock_mass:245")
	var surface: int = maxi(store.layers.find(store.surface_of.get(id, "")), 0)
	LapSpy_rock_mass.lap("rock_mass:246")
	var key: String = "%s|%d" % [colour, surface]
	LapSpy_rock_mass.lap("rock_mass:247")
	var kept: ShaderMaterial = catalogue.derived_get(SHELL_FACES, key) as ShaderMaterial
	LapSpy_rock_mass.lap("rock_mass:248")
	if kept == null:
		LapSpy_rock_mass.lap("rock_mass:249")
		var made: ShaderMaterial = shell_rock(Color.html(colour), store.layers)
		LapSpy_rock_mass.lap("rock_mass:250")
		made.set_shader_parameter("one_surface", surface)
		LapSpy_rock_mass.lap("rock_mass:251")
		kept = catalogue.derived_keep(SHELL_FACES, key, made) as ShaderMaterial
	LapSpy_rock_mass.lap("rock_mass:252")
	return kept

static func shell_rock(base: Color, layers: Array) -> ShaderMaterial:
	LapSpy_rock_mass.lap("rock_mass:255")
	var made: ShaderMaterial = RockSkin.material(base).duplicate() as ShaderMaterial
	LapSpy_rock_mass.lap("rock_mass:256")
	made.shader = SHELL_SHADER
	LapSpy_rock_mass.lap("rock_mass:257")
	var arrays: Dictionary = stone_arrays(layers)
	LapSpy_rock_mass.lap("rock_mass:258")
	made.set_shader_parameter("rock_textured", not arrays.is_empty())
	LapSpy_rock_mass.lap("rock_mass:259")
	for parameter: String in arrays:
		LapSpy_rock_mass.lap("rock_mass:260")
		made.set_shader_parameter(parameter, arrays[parameter])
	LapSpy_rock_mass.lap("rock_mass:261")
	return made

static func stone_arrays(layers: Array) -> Dictionary:
	LapSpy_rock_mass.lap("rock_mass:264")
	if layers.size() > CAVE_STONE_LAYERS.size():
		LapSpy_rock_mass.lap("rock_mass:265")
		return _flat("the cave file names %d surfaces, the game knows %d" % [layers.size(), CAVE_STONE_LAYERS.size()])
	LapSpy_rock_mass.lap("rock_mass:266")
	for i: int in layers.size():
		LapSpy_rock_mass.lap("rock_mass:267")
		if str(layers[i]) != CAVE_STONE_LAYERS[i]:
			LapSpy_rock_mass.lap("rock_mass:268")
			return _flat("the cave file's surface %d is \"%s\", the game's \"%s\"" % [i, layers[i], CAVE_STONE_LAYERS[i]])
	LapSpy_rock_mass.lap("rock_mass:269")
	var made: Dictionary = {}
	LapSpy_rock_mass.lap("rock_mass:270")
	for parameter: String in CAVE_STONES:
		LapSpy_rock_mass.lap("rock_mass:271")
		var path: String = CAVE_STONES[parameter]
		LapSpy_rock_mass.lap("rock_mass:272")
		var array: TextureLayered = loaded(path) as TextureLayered
		LapSpy_rock_mass.lap("rock_mass:273")
		if array == null:
			LapSpy_rock_mass.lap("rock_mass:274")
			return _flat("%s is not imported (tools/store.sh pull, then an import)" % path)
		LapSpy_rock_mass.lap("rock_mass:275")
		if array.get_layers() < layers.size():
			LapSpy_rock_mass.lap("rock_mass:276")
			return _flat("%s holds %d surfaces, the cave file names %d (pull and import again)" % [path, array.get_layers(), layers.size()])
		LapSpy_rock_mass.lap("rock_mass:277")
		made[parameter] = array
	LapSpy_rock_mass.lap("rock_mass:278")
	return made


static func _flat(why: String) -> Dictionary:
	LapSpy_rock_mass.lap("rock_mass:282")
	push_warning("RockMass: the caves are drawn in flat colour: " + why)
	LapSpy_rock_mass.lap("rock_mass:283")
	return {}

## The rocks made so far, by what they were made from: a cave's rock is the same in every build, and
## making one costs some milliseconds on the main thread as the window brings it in.
static var _made: Dictionary[String, Dictionary] = {}

## The meshes of a rock and where the pieces on it stand, as {"rock": ArrayMesh, "veil": ArrayMesh or null,
## "base": the colour its material is tinted, "pieces": [[piece, Transform3D, stone]], "rooms_box": AABB}.
## See build().
static func make(cells: Array[Vector2i], mouths: Array[Dictionary], crowded: Array[Dictionary], seed: int,
		style: String, massif: Array[Vector2i], ground: Dictionary[Vector2i, float], floors: Array[Vector2i],
		rock_colour: Color, turf_colour: Color, land: Callable = Callable()) -> Dictionary:
	LapSpy_rock_mass.lap("rock_mass:295")
	var shape: Dictionary = SHAPES.get(style, SHAPES["knoll"])
	LapSpy_rock_mass.lap("rock_mass:296")
	var field := Field.new()
	LapSpy_rock_mass.lap("rock_mass:297")
	field.land = land
	LapSpy_rock_mass.lap("rock_mass:298")
	field.setup(cells, mouths, crowded, massif, ground, floors, shape, seed)
	LapSpy_rock_mass.lap("rock_mass:299")
	var low := Vector2(INF, INF)
	LapSpy_rock_mass.lap("rock_mass:300")
	var high := Vector2(-INF, -INF)
	LapSpy_rock_mass.lap("rock_mass:301")
	for cell: Vector2i in field.inside:
		LapSpy_rock_mass.lap("rock_mass:302")
		var middle: Vector2 = centre(cell)
		LapSpy_rock_mass.lap("rock_mass:303")
		low = low.min(middle - Vector2.ONE * Grid.SIZE * 0.5)
		LapSpy_rock_mass.lap("rock_mass:304")
		high = high.max(middle + Vector2.ONE * Grid.SIZE * 0.5)
	LapSpy_rock_mass.lap("rock_mass:305")
	low -= Vector2.ONE * MARGIN
	LapSpy_rock_mass.lap("rock_mass:306")
	high += Vector2.ONE * MARGIN
	LapSpy_rock_mass.lap("rock_mass:307")
	var columns: int = roundi((high.x - low.x) / STEP)
	LapSpy_rock_mass.lap("rock_mass:308")
	var rows: int = roundi((high.y - low.y) / STEP)
	LapSpy_rock_mass.lap("rock_mass:309")
	var count: int = (columns + 1) * (rows + 1)
	LapSpy_rock_mass.lap("rock_mass:310")
	var points := PackedVector3Array()
	LapSpy_rock_mass.lap("rock_mass:311")
	points.resize(count)
	LapSpy_rock_mass.lap("rock_mass:312")
	var above := PackedFloat32Array()
	LapSpy_rock_mass.lap("rock_mass:313")
	above.resize(count)
	LapSpy_rock_mass.lap("rock_mass:314")
	var turfy := PackedFloat32Array()
	LapSpy_rock_mass.lap("rock_mass:315")
	turfy.resize(count)
	LapSpy_rock_mass.lap("rock_mass:316")
	var foot := PackedFloat32Array()
	LapSpy_rock_mass.lap("rock_mass:317")
	foot.resize(count)
	LapSpy_rock_mass.lap("rock_mass:318")
	var tones := PackedFloat32Array()
	LapSpy_rock_mass.lap("rock_mass:319")
	tones.resize(count)
	LapSpy_rock_mass.lap("rock_mass:320")
	var shadow := PackedFloat32Array()
	LapSpy_rock_mass.lap("rock_mass:321")
	shadow.resize(count)
	# How far from the rock's edge each point lies, and whether over another room's floor: for the pieces.
	LapSpy_rock_mass.lap("rock_mass:323")
	var depths := PackedFloat32Array()
	LapSpy_rock_mass.lap("rock_mass:324")
	depths.resize(count)
	LapSpy_rock_mass.lap("rock_mass:325")
	var floored := PackedByteArray()
	LapSpy_rock_mass.lap("rock_mass:326")
	floored.resize(count)
	LapSpy_rock_mass.lap("rock_mass:327")
	var over_rooms: float = EDGE
	LapSpy_rock_mass.lap("rock_mass:328")
	for j: int in range(rows + 1):
		LapSpy_rock_mass.lap("rock_mass:329")
		for i: int in range(columns + 1):
			LapSpy_rock_mass.lap("rock_mass:330")
			var at := Vector2(low.x + i * STEP, low.y + j * STEP)
			# Inner points wander, so the faces are not a grid; the edges of the grid and the mouths' clefts
			# stay straight. The first ring of points out of a room's edge stands on the backs of its walls instead
			# (WALL_RING), so that the faces between it and the edge keep the walls covered.
			LapSpy_rock_mass.lap("rock_mass:334")
			if i > 0 and j > 0 and i < columns and j < rows and not field.near_mouth(at):
				LapSpy_rock_mass.lap("rock_mass:335")
				var ring: Vector2 = field.wall_ring(at)
				LapSpy_rock_mass.lap("rock_mass:336")
				if ring != at:
					LapSpy_rock_mass.lap("rock_mass:337")
					at = ring
				else:
					LapSpy_rock_mass.lap("rock_mass:339")
					at += Vector2(RoomCeiling.lattice(seed + 11, i, j), RoomCeiling.lattice(seed + 13, i, j)) * STEP * 0.28
			LapSpy_rock_mass.lap("rock_mass:340")
			field.sample(at)
			LapSpy_rock_mass.lap("rock_mass:341")
			var k: int = j * (columns + 1) + i
			LapSpy_rock_mass.lap("rock_mass:342")
			points[k] = Vector3(at.x, field.h, at.y)
			LapSpy_rock_mass.lap("rock_mass:343")
			above[k] = field.h - (field.g + SINK)
			LapSpy_rock_mass.lap("rock_mass:344")
			turfy[k] = field.turf
			LapSpy_rock_mass.lap("rock_mass:345")
			foot[k] = field.foot
			LapSpy_rock_mass.lap("rock_mass:346")
			tones[k] = field.tone
			LapSpy_rock_mass.lap("rock_mass:347")
			shadow[k] = field.shade
			LapSpy_rock_mass.lap("rock_mass:348")
			depths[k] = field.depth
			LapSpy_rock_mass.lap("rock_mass:349")
			floored[k] = 1 if field.over_floor else 0
			LapSpy_rock_mass.lap("rock_mass:350")
			if field.room_distance <= 0.0:
				LapSpy_rock_mass.lap("rock_mass:351")
				over_rooms = maxf(over_rooms, field.h)
	# The normals from the heights, so that the rock is shaded smooth, and the colours: rock, turf in
	# patches on the crown where it lies flat enough, the land's at the foot of a free flank.
	LapSpy_rock_mass.lap("rock_mass:354")
	var base: Color = Color(maxf(rock_colour.r, turf_colour.r), maxf(rock_colour.g, turf_colour.g), maxf(rock_colour.b, turf_colour.b))
	LapSpy_rock_mass.lap("rock_mass:355")
	var rock_ratio: Color = ratio(rock_colour, base)
	LapSpy_rock_mass.lap("rock_mass:356")
	var turf_ratio: Color = ratio(turf_colour, base)
	LapSpy_rock_mass.lap("rock_mass:357")
	var normals := PackedVector3Array()
	LapSpy_rock_mass.lap("rock_mass:358")
	normals.resize(count)
	LapSpy_rock_mass.lap("rock_mass:359")
	var colours := PackedColorArray()
	LapSpy_rock_mass.lap("rock_mass:360")
	colours.resize(count)
	LapSpy_rock_mass.lap("rock_mass:361")
	for j: int in range(rows + 1):
		LapSpy_rock_mass.lap("rock_mass:362")
		for i: int in range(columns + 1):
			LapSpy_rock_mass.lap("rock_mass:363")
			var k: int = j * (columns + 1) + i
			LapSpy_rock_mass.lap("rock_mass:364")
			var west: Vector3 = points[k - 1] if i > 0 else points[k]
			LapSpy_rock_mass.lap("rock_mass:365")
			var east: Vector3 = points[k + 1] if i < columns else points[k]
			LapSpy_rock_mass.lap("rock_mass:366")
			var north: Vector3 = points[k - columns - 1] if j > 0 else points[k]
			LapSpy_rock_mass.lap("rock_mass:367")
			var south: Vector3 = points[k + columns + 1] if j < rows else points[k]
			LapSpy_rock_mass.lap("rock_mass:368")
			var normal: Vector3 = (south - north).cross(east - west).normalized()
			LapSpy_rock_mass.lap("rock_mass:369")
			if normal.y < 0.0:
				LapSpy_rock_mass.lap("rock_mass:370")
				normal = -normal
			LapSpy_rock_mass.lap("rock_mass:371")
			normals[k] = normal
			LapSpy_rock_mass.lap("rock_mass:372")
			var flat: float = smoothstep(0.8, 0.93, normal.y)
			LapSpy_rock_mass.lap("rock_mass:373")
			var grass: float = clampf(turfy[k] * flat + foot[k] * smoothstep(0.55, 0.85, normal.y), 0.0, 1.0)
			# Steep rock a little darker than rock lying back, and patches warmer and cooler.
			# Darker low on a face, where it meets the ground, than high on it.
			LapSpy_rock_mass.lap("rock_mass:376")
			var shade: float = lerpf(0.92, 1.0, normal.y * normal.y) * (1.0 + 0.08 * tones[k]) * shadow[k] \
				* lerpf(0.9, 1.0, smoothstep(0.0, 3.0, above[k]))
			LapSpy_rock_mass.lap("rock_mass:378")
			var colour: Color = rock_ratio.lerp(turf_ratio, grass) * Color(1.0 + 0.03 * tones[k], 1.0, 1.0 - 0.03 * tones[k])
			LapSpy_rock_mass.lap("rock_mass:379")
			colours[k] = encoded(colour, shade)
	LapSpy_rock_mass.lap("rock_mass:380")
	var indices := PackedInt32Array()
	LapSpy_rock_mass.lap("rock_mass:381")
	for j: int in range(rows):
		LapSpy_rock_mass.lap("rock_mass:382")
		for i: int in range(columns):
			LapSpy_rock_mass.lap("rock_mass:383")
			var a: int = j * (columns + 1) + i
			LapSpy_rock_mass.lap("rock_mass:384")
			var b: int = a + 1
			LapSpy_rock_mass.lap("rock_mass:385")
			var c: int = a + columns + 2
			LapSpy_rock_mass.lap("rock_mass:386")
			var e: int = a + columns + 1
			LapSpy_rock_mass.lap("rock_mass:387")
			var halves: Array = [PackedInt32Array([a, b, c]), PackedInt32Array([a, c, e])] if (i + j) % 2 == 0 \
				else [PackedInt32Array([a, b, e]), PackedInt32Array([b, c, e])]
			LapSpy_rock_mass.lap("rock_mass:389")
			for tri: PackedInt32Array in halves:
				# Nothing that lies wholly under the land, and nothing in front of a mouth's hole.
				LapSpy_rock_mass.lap("rock_mass:391")
				if above[tri[0]] <= 0.02 and above[tri[1]] <= 0.02 and above[tri[2]] <= 0.02:
					LapSpy_rock_mass.lap("rock_mass:392")
					continue
				LapSpy_rock_mass.lap("rock_mass:393")
				var middle: Vector3 = (points[tri[0]] + points[tri[1]] + points[tri[2]]) / 3.0
				LapSpy_rock_mass.lap("rock_mass:394")
				if field.cleft_at(Vector2(middle.x, middle.z)):
					LapSpy_rock_mass.lap("rock_mass:395")
					continue
				# Seen from over it, a face whose corners run clockwise is its front.
				LapSpy_rock_mass.lap("rock_mass:397")
				indices.append_array(tri)
	LapSpy_rock_mass.lap("rock_mass:398")
	for mouth: Dictionary in field.mouths:
		LapSpy_rock_mass.lap("rock_mass:399")
		mouth_face(field, mouth, points, normals, colours, indices, rock_ratio, seed)
	LapSpy_rock_mass.lap("rock_mass:400")
	var arrays: Array = []
	LapSpy_rock_mass.lap("rock_mass:401")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_rock_mass.lap("rock_mass:402")
	arrays[Mesh.ARRAY_VERTEX] = points
	LapSpy_rock_mass.lap("rock_mass:403")
	arrays[Mesh.ARRAY_NORMAL] = normals
	LapSpy_rock_mass.lap("rock_mass:404")
	arrays[Mesh.ARRAY_COLOR] = colours
	LapSpy_rock_mass.lap("rock_mass:405")
	arrays[Mesh.ARRAY_INDEX] = indices
	LapSpy_rock_mass.lap("rock_mass:406")
	var rock := ArrayMesh.new()
	LapSpy_rock_mass.lap("rock_mass:407")
	GpuReadback.add_held(rock, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_rock_mass.lap("rock_mass:408")
	var room_low := Vector2(INF, INF)
	LapSpy_rock_mass.lap("rock_mass:409")
	var room_high := Vector2(-INF, -INF)
	LapSpy_rock_mass.lap("rock_mass:410")
	for cell: Vector2i in field.rooms:
		LapSpy_rock_mass.lap("rock_mass:411")
		room_low = room_low.min(centre(cell) - Vector2.ONE * Grid.SIZE * 0.5)
		LapSpy_rock_mass.lap("rock_mass:412")
		room_high = room_high.max(centre(cell) + Vector2.ONE * Grid.SIZE * 0.5)
	LapSpy_rock_mass.lap("rock_mass:413")
	var over := AABB(Vector3(room_low.x, 0.0, room_low.y), Vector3(room_high.x - room_low.x, over_rooms, room_high.y - room_low.y))
	LapSpy_rock_mass.lap("rock_mass:414")
	return {"rock": rock, "veil": veil(field), "base": base, "rooms_box": over,
		"pieces": dress(field, style, seed, points, above, normals, depths, floored, columns, rows)}

## What a colour is of another, channel by channel in the linear light the shader works in, no more than 1:
## what turns a material tinted `base` into `colour`, before encoded() makes it a vertex colour.
static func ratio(colour: Color, base: Color) -> Color:
	LapSpy_rock_mass.lap("rock_mass:420")
	var mine: Color = colour.srgb_to_linear()
	LapSpy_rock_mass.lap("rock_mass:421")
	var theirs: Color = base.srgb_to_linear()
	LapSpy_rock_mass.lap("rock_mass:422")
	return Color(clampf(mine.r / maxf(theirs.r, 0.001), 0.0, 1.0), clampf(mine.g / maxf(theirs.g, 0.001), 0.0, 1.0),
		clampf(mine.b / maxf(theirs.b, 0.001), 0.0, 1.0))

## The vertex colour for a linear `ratio` of the material's tint, shaded by `shade`: the renderer reads a
## vertex's colour as sRGB, as it reads the tint (an off-screen check drew a grey of 0.5 alike either way).
static func encoded(ratio_: Color, shade: float) -> Color:
	LapSpy_rock_mass.lap("rock_mass:428")
	return Color(clampf(ratio_.r * shade, 0.0, 1.0), clampf(ratio_.g * shade, 0.0, 1.0), clampf(ratio_.b * shade, 0.0, 1.0)).linear_to_srgb()

## A cell's middle, in the units of the frame it stands in.
static func centre(cell: Vector2i) -> Vector2:
	LapSpy_rock_mass.lap("rock_mass:432")
	return Vector2(cell.x, -cell.y) * Grid.SIZE

## The height of a flank `t` out from the rock's edge, over a run of `reach`, from `rim` at the edge, leaving
## it at `slope` (the rise inside going on down), to under the ground `ground`: rounding over the backs of
## the walls (to WALL_BACK), and then a concave run whose foot flattens into the land. It keeps to WALL_TOP over
## the walls' backs as much as `walls` says (1 on a room's own edge, 0 at the massif's), and the run below is
## the steeper for it.
static func flank(t: float, reach: float, rim: float, slope: float, ground: float, walls: float) -> float:
	LapSpy_rock_mass.lap("rock_mass:440")
	var sunk: float = ground + SINK
	LapSpy_rock_mass.lap("rock_mass:441")
	if t >= reach:
		LapSpy_rock_mass.lap("rock_mass:442")
		return sunk
	LapSpy_rock_mass.lap("rock_mass:443")
	var drop: float = rim - sunk
	LapSpy_rock_mass.lap("rock_mass:444")
	if drop < 0.3:
		LapSpy_rock_mass.lap("rock_mass:445")
		return lerpf(rim, sunk, smoothstep(0.0, 1.0, t / reach))
	LapSpy_rock_mass.lap("rock_mass:446")
	var knee: float = minf(WALL_BACK, reach * 0.4)
	LapSpy_rock_mass.lap("rock_mass:447")
	var run: float = reach - knee
	# How sharply the top rounds over, so that its slope at the knee meets the concave run below.
	LapSpy_rock_mass.lap("rock_mass:449")
	var bend: float = (CONCAVE * (drop - slope * knee) / run - slope) / (2.0 * knee + CONCAVE * knee * knee / run)
	LapSpy_rock_mass.lap("rock_mass:450")
	bend = maxf(bend, 0.0)
	LapSpy_rock_mass.lap("rock_mass:451")
	bend = lerpf(bend, minf(bend, maxf((rim - slope * knee - WALL_TOP) / (knee * knee), 0.0)), clampf(walls, 0.0, 1.0))
	LapSpy_rock_mass.lap("rock_mass:452")
	if t <= knee:
		LapSpy_rock_mass.lap("rock_mass:453")
		return rim - slope * t - bend * t * t
	LapSpy_rock_mass.lap("rock_mass:454")
	var at_knee: float = rim - slope * knee - bend * knee * knee
	LapSpy_rock_mass.lap("rock_mass:455")
	var steep: float = slope + 2.0 * bend * knee
	LapSpy_rock_mass.lap("rock_mass:456")
	var power: float = clampf(steep * run / maxf(at_knee - sunk, 0.01), 0.6, BOW_MOST)
	LapSpy_rock_mass.lap("rock_mass:457")
	return sunk + (at_knee - sunk) * pow(1.0 - (t - knee) / run, power)

## The face of rock at the back of a mouth's cleft, with the way in an opening in it. The cleft is a cut in the
## hill at FACE_OUT, a line of the grid just in front of the kit's rock with a hole in it (which stands 1.23 out
## of the room, the dark behind the opening, veil(), between the two): behind the cut the hill stands as it
## would uncut, from the rock's edge over the room down to the cut; in front of it the grid has the cleft,
## its floor under the ground and its sides the hill's flank turning in; and the face fills the cut between
## the two, from the cleft's floor and sides up to the hill, so that it meets both along their own edges.
## Bumpy, never behind the dark, darker round the opening, whose outline wanders smoothly: wider at its foot,
## off the middle a little, no arch of a door. Added to the rock's arrays.
static func mouth_face(field: Field, mouth: Dictionary, points: PackedVector3Array, normals: PackedVector3Array,
		colours: PackedColorArray, indices: PackedInt32Array, rock: Color, seed: int) -> void:
	LapSpy_rock_mass.lap("rock_mass:469")
	var middle: Vector2 = mouth["middle"]
	LapSpy_rock_mass.lap("rock_mass:470")
	var out: Vector2 = mouth["normal"]
	LapSpy_rock_mass.lap("rock_mass:471")
	var along: Vector2 = mouth["along"]
	LapSpy_rock_mass.lap("rock_mass:472")
	var out3 := Vector3(out.x, 0.0, out.y)
	LapSpy_rock_mass.lap("rock_mass:473")
	var columns: int = roundi(FACE_HALF * 2.0 / 0.4)
	# The grid's own heights on the room's edge and on the cut, a step of the grid apart, which the rock over
	# the face and the face meet: straight between them, as the grid's faces run.
	LapSpy_rock_mass.lap("rock_mass:476")
	var grid_steps: int = roundi(FACE_HALF * 2.0 / STEP)
	LapSpy_rock_mass.lap("rock_mass:477")
	var back: PackedFloat32Array = []
	LapSpy_rock_mass.lap("rock_mass:478")
	var cut: PackedFloat32Array = []
	LapSpy_rock_mass.lap("rock_mass:479")
	for n: int in range(grid_steps + 1):
		LapSpy_rock_mass.lap("rock_mass:480")
		var a: float = -FACE_HALF + STEP * n
		LapSpy_rock_mass.lap("rock_mass:481")
		field.sample(middle + along * a)
		LapSpy_rock_mass.lap("rock_mass:482")
		back.append(field.h)
		LapSpy_rock_mass.lap("rock_mass:483")
		field.sample(middle + along * a + out * FACE_OUT)
		LapSpy_rock_mass.lap("rock_mass:484")
		cut.append(field.h)
	LapSpy_rock_mass.lap("rock_mass:485")
	var lerped := func(values: PackedFloat32Array, a: float) -> float:
		LapSpy_rock_mass.lap("rock_mass:486")
		var t: float = clampf((a + FACE_HALF) / STEP, 0.0, grid_steps)
		LapSpy_rock_mass.lap("rock_mass:487")
		var n: int = mini(floori(t), grid_steps - 1)
		LapSpy_rock_mass.lap("rock_mass:488")
		return lerpf(values[n], values[n + 1], t - n)
	# The hill as it would stand uncut at the face: where the rock over the face comes down to.
	LapSpy_rock_mass.lap("rock_mass:490")
	var tops: PackedFloat32Array = []
	LapSpy_rock_mass.lap("rock_mass:491")
	field.carving = false
	LapSpy_rock_mass.lap("rock_mass:492")
	for k: int in range(columns + 1):
		LapSpy_rock_mass.lap("rock_mass:493")
		var a: float = -FACE_HALF + 0.4 * k
		LapSpy_rock_mass.lap("rock_mass:494")
		field.sample(middle + along * a + out * FACE_OUT)
		# Over the kit's rock and the dark the hill stands at least BROW_TOP at the cut, however steeply the flank
		# falls on either side: a brow over the opening, which comes down to the flank at the cut's ends.
		LapSpy_rock_mass.lap("rock_mass:497")
		var brow: float = (BROW_TOP + 0.35 * RoomCeiling.noise(seed + 61, a, 0.0, 1.3) + 0.3 * cos(a / FACE_HALF * PI * 0.5)) \
			* (1.0 - smoothstep(FACE_HALF - 1.0, FACE_HALF, absf(a)))
		LapSpy_rock_mass.lap("rock_mass:499")
		tops.append(maxf(field.h, brow) if k > 0 and k < columns else float(lerped.call(cut, a)))
	LapSpy_rock_mass.lap("rock_mass:500")
	field.carving = true
	# The rock over the face, from the room's edge to the cut.
	LapSpy_rock_mass.lap("rock_mass:502")
	var over: int = points.size()
	LapSpy_rock_mass.lap("rock_mass:503")
	for k: int in range(columns + 1):
		LapSpy_rock_mass.lap("rock_mass:504")
		var a: float = -FACE_HALF + 0.4 * k
		LapSpy_rock_mass.lap("rock_mass:505")
		var rear: Vector2 = middle + along * a
		LapSpy_rock_mass.lap("rock_mass:506")
		var front: Vector2 = rear + out * FACE_OUT
		LapSpy_rock_mass.lap("rock_mass:507")
		points.append(Vector3(rear.x, float(lerped.call(back, a)), rear.y))
		LapSpy_rock_mass.lap("rock_mass:508")
		points.append(Vector3(front.x, tops[k], front.y))
		LapSpy_rock_mass.lap("rock_mass:509")
		var fall: float = (float(lerped.call(back, a)) - tops[k]) / FACE_OUT
		LapSpy_rock_mass.lap("rock_mass:510")
		for i: int in range(2):
			LapSpy_rock_mass.lap("rock_mass:511")
			normals.append((Vector3.UP + out3 * fall).normalized())
			LapSpy_rock_mass.lap("rock_mass:512")
			colours.append(encoded(rock, 0.9))
	LapSpy_rock_mass.lap("rock_mass:513")
	for k: int in range(columns):
		LapSpy_rock_mass.lap("rock_mass:514")
		var a: int = over + k * 2
		LapSpy_rock_mass.lap("rock_mass:515")
		quad_facing(points, indices, a, a + 2, a + 3, a + 1, Vector3.UP + out3 * 0.2)
	# The face: its outer edge from the foot of the opening along the cleft's floor and side to one end of the
	# cut, back along the hill's line over the cut to its other end, and down the other side to the opening's
	# other foot; the opening's outline the same way round, from that foot over its top to its other foot.
	LapSpy_rock_mass.lap("rock_mass:519")
	var outline: Array[Vector2] = []
	LapSpy_rock_mass.lap("rock_mass:520")
	for k: int in range(columns + 1):
		LapSpy_rock_mass.lap("rock_mass:521")
		outline.append(Vector2(-FACE_HALF + 0.4 * k, tops[k]))
	LapSpy_rock_mass.lap("rock_mass:522")
	var floor_line := func(a: float) -> float:
		LapSpy_rock_mass.lap("rock_mass:523")
		return float(lerped.call(cut, a))
	LapSpy_rock_mass.lap("rock_mass:524")
	var aside: float = RoomCeiling.lattice(seed + 57, 0, 0) * 0.14
	LapSpy_rock_mass.lap("rock_mass:525")
	var foot_right: float = aside + OPENING_HALF
	LapSpy_rock_mass.lap("rock_mass:526")
	var foot_left: float = aside - OPENING_HALF
	LapSpy_rock_mass.lap("rock_mass:527")
	var edge: Array[Vector2] = []
	LapSpy_rock_mass.lap("rock_mass:528")
	var a_run: float = foot_right
	LapSpy_rock_mass.lap("rock_mass:529")
	while a_run < FACE_HALF - 0.01:
		LapSpy_rock_mass.lap("rock_mass:530")
		edge.append(Vector2(a_run, float(floor_line.call(a_run))))
		LapSpy_rock_mass.lap("rock_mass:531")
		a_run = minf(a_run + 0.4, FACE_HALF)
	LapSpy_rock_mass.lap("rock_mass:532")
	for k: int in range(columns, -1, -1):
		LapSpy_rock_mass.lap("rock_mass:533")
		edge.append(outline[k])
	LapSpy_rock_mass.lap("rock_mass:534")
	a_run = -FACE_HALF + 0.4
	LapSpy_rock_mass.lap("rock_mass:535")
	while a_run < foot_left - 0.01:
		LapSpy_rock_mass.lap("rock_mass:536")
		edge.append(Vector2(a_run, float(floor_line.call(a_run))))
		LapSpy_rock_mass.lap("rock_mass:537")
		a_run += 0.4
	LapSpy_rock_mass.lap("rock_mass:538")
	edge.append(Vector2(foot_left, float(floor_line.call(foot_left))))
	# The opening, by as many points as the edge, spaced by angle; its outline wanders with a few smooth waves.
	LapSpy_rock_mass.lap("rock_mass:540")
	var phases: Array[float] = []
	LapSpy_rock_mass.lap("rock_mass:541")
	for n: int in range(4):
		LapSpy_rock_mass.lap("rock_mass:542")
		phases.append((RoomCeiling.lattice(seed + 59, n, 0) + 1.0) * PI)
	LapSpy_rock_mass.lap("rock_mass:543")
	var hole: Array[Vector2] = []
	LapSpy_rock_mass.lap("rock_mass:544")
	var count: int = edge.size()
	LapSpy_rock_mass.lap("rock_mass:545")
	var lean: float = RoomCeiling.lattice(seed + 63, 0, 0) * 0.3
	LapSpy_rock_mass.lap("rock_mass:546")
	for k: int in range(count):
		LapSpy_rock_mass.lap("rock_mass:547")
		var angle: float = PI * k / (count - 1)
		LapSpy_rock_mass.lap("rock_mass:548")
		var wave: float = 0.1 * sin(angle * 2.0 + phases[0]) + 0.06 * sin(angle * 5.0 + phases[1])
		LapSpy_rock_mass.lap("rock_mass:549")
		var rise: float = 0.07 * sin(angle * 3.0 + phases[2]) + 0.04 * sin(angle * 7.0 + phases[3])
		LapSpy_rock_mass.lap("rock_mass:550")
		var foot: float = minf(float(floor_line.call(aside + OPENING_HALF * cos(angle))), 0.0) - 0.3
		LapSpy_rock_mass.lap("rock_mass:551")
		var opening := Vector2(aside + lean * sin(angle) + OPENING_HALF * cos(angle) * (1.0 + wave) * lerpf(1.0, 0.9, sin(angle)),
			foot + (OPENING_TOP * (1.0 + rise) - foot) * pow(sin(angle), 0.5))
		# Always under the face's edge, where the hill over it stands low.
		LapSpy_rock_mass.lap("rock_mass:554")
		opening.y = minf(opening.y, (edge[k] as Vector2).y - 0.4) if k > 0 and k < count - 1 else opening.y
		LapSpy_rock_mass.lap("rock_mass:555")
		hole.append(opening)
	LapSpy_rock_mass.lap("rock_mass:556")
	var rows: int = 4
	LapSpy_rock_mass.lap("rock_mass:557")
	var start: int = points.size()
	LapSpy_rock_mass.lap("rock_mass:558")
	var ring: Array[Vector3] = []
	LapSpy_rock_mass.lap("rock_mass:559")
	for k: int in range(count):
		LapSpy_rock_mass.lap("rock_mass:560")
		for row: int in range(rows + 1):
			LapSpy_rock_mass.lap("rock_mass:561")
			var t: float = float(row) / rows
			LapSpy_rock_mass.lap("rock_mass:562")
			var place: Vector2 = (hole[k] as Vector2).lerp(edge[k], t)
			# Bumps out of the cut, never back into the dark behind it, and none on its outer edge.
			LapSpy_rock_mass.lap("rock_mass:564")
			var bump: float = (RoomCeiling.lattice(seed + 55, k, row) * 0.5 + 0.5) * 0.4 * sin(t * PI) + (0.12 if row == 0 else 0.0)
			LapSpy_rock_mass.lap("rock_mass:565")
			var on: Vector2 = middle + along * place.x + out * (FACE_OUT + bump)
			LapSpy_rock_mass.lap("rock_mass:566")
			ring.append(Vector3(on.x, place.y, on.y))
	LapSpy_rock_mass.lap("rock_mass:567")
	for k: int in range(count):
		LapSpy_rock_mass.lap("rock_mass:568")
		for row: int in range(rows + 1):
			LapSpy_rock_mass.lap("rock_mass:569")
			var at: int = k * (rows + 1) + row
			LapSpy_rock_mass.lap("rock_mass:570")
			var across: Vector3 = ring[mini(k + 1, count - 1) * (rows + 1) + row] - ring[maxi(k - 1, 0) * (rows + 1) + row]
			LapSpy_rock_mass.lap("rock_mass:571")
			var outward: Vector3 = ring[k * (rows + 1) + mini(row + 1, rows)] - ring[k * (rows + 1) + maxi(row - 1, 0)]
			LapSpy_rock_mass.lap("rock_mass:572")
			var normal: Vector3 = across.cross(outward).normalized()
			LapSpy_rock_mass.lap("rock_mass:573")
			if normal.dot(out3) < 0.0:
				LapSpy_rock_mass.lap("rock_mass:574")
				normal = -normal
			LapSpy_rock_mass.lap("rock_mass:575")
			points.append(ring[at])
			LapSpy_rock_mass.lap("rock_mass:576")
			normals.append((normal + out3 * 0.5).normalized() if normal.length_squared() > 0.5 else out3)
			LapSpy_rock_mass.lap("rock_mass:577")
			colours.append(encoded(rock, lerpf(0.52, 0.84, smoothstep(0.0, 0.7, float(row) / rows))))
	LapSpy_rock_mass.lap("rock_mass:578")
	for k: int in range(count - 1):
		LapSpy_rock_mass.lap("rock_mass:579")
		for row: int in range(rows):
			LapSpy_rock_mass.lap("rock_mass:580")
			var a: int = start + k * (rows + 1) + row
			LapSpy_rock_mass.lap("rock_mass:581")
			var b: int = start + (k + 1) * (rows + 1) + row
			LapSpy_rock_mass.lap("rock_mass:582")
			quad_facing(points, indices, a, b, b + 1, a + 1, out3)

## Two triangles of the quad a b c d, turned to be seen from the side `toward` points to: Godot draws a face
## whose corners run clockwise as seen as its front.
static func quad_facing(points: PackedVector3Array, indices: PackedInt32Array, a: int, b: int, c: int, d: int, toward: Vector3) -> void:
	LapSpy_rock_mass.lap("rock_mass:587")
	var cross: Vector3 = (points[b] - points[a]).cross(points[c] - points[a])
	LapSpy_rock_mass.lap("rock_mass:588")
	if cross.dot(toward) > 0.0:
		LapSpy_rock_mass.lap("rock_mass:589")
		indices.append_array(PackedInt32Array([a, c, b, a, d, c]))
	else:
		LapSpy_rock_mass.lap("rock_mass:591")
		indices.append_array(PackedInt32Array([a, b, c, a, c, d]))

## The dark behind each mouth's opening: a sheet across the cleft just in front of the kit's rock with a hole
## in it and behind the face (mouth_face()), as wide as the kit's rock and as tall, so that the opening shows
## only darkness and nothing of the arch. Null where the rock has no mouth.
static func veil(field: Field) -> ArrayMesh:
	LapSpy_rock_mass.lap("rock_mass:597")
	if field.mouths.is_empty():
		LapSpy_rock_mass.lap("rock_mass:598")
		return null
	LapSpy_rock_mass.lap("rock_mass:599")
	var points := PackedVector3Array()
	LapSpy_rock_mass.lap("rock_mass:600")
	var uvs := PackedVector2Array()
	LapSpy_rock_mass.lap("rock_mass:601")
	var indices := PackedInt32Array()
	LapSpy_rock_mass.lap("rock_mass:602")
	for mouth: Dictionary in field.mouths:
		LapSpy_rock_mass.lap("rock_mass:603")
		var middle: Vector2 = mouth["middle"]
		LapSpy_rock_mass.lap("rock_mass:604")
		var out: Vector2 = mouth["normal"]
		LapSpy_rock_mass.lap("rock_mass:605")
		var along: Vector2 = mouth["along"]
		LapSpy_rock_mass.lap("rock_mass:606")
		var plane: Vector2 = middle + out * VEIL_OUT
		# Down under the ground in front of the mouth, where that stands lower than the cave's floor.
		LapSpy_rock_mass.lap("rock_mass:608")
		field.sample(middle + out * FACE_OUT)
		LapSpy_rock_mass.lap("rock_mass:609")
		var foot: float = minf(-0.4, field.g - 0.5)
		LapSpy_rock_mass.lap("rock_mass:610")
		var start: int = points.size()
		LapSpy_rock_mass.lap("rock_mass:611")
		for corner: Vector2 in [Vector2(-VEIL_HALF, foot), Vector2(VEIL_HALF, foot), Vector2(VEIL_HALF, VEIL_TOP), Vector2(-VEIL_HALF, VEIL_TOP)]:
			LapSpy_rock_mass.lap("rock_mass:612")
			var at: Vector2 = plane + along * corner.x
			LapSpy_rock_mass.lap("rock_mass:613")
			points.append(Vector3(at.x, corner.y, at.y))
			# In the opening's own units, across from its middle and up from the floor (OpeningDark.arch()).
			LapSpy_rock_mass.lap("rock_mass:615")
			uvs.append(corner)
		LapSpy_rock_mass.lap("rock_mass:616")
		indices.append_array(PackedInt32Array([start, start + 1, start + 2, start, start + 2, start + 3]))
	LapSpy_rock_mass.lap("rock_mass:617")
	var arrays: Array = []
	LapSpy_rock_mass.lap("rock_mass:618")
	arrays.resize(Mesh.ARRAY_MAX)
	LapSpy_rock_mass.lap("rock_mass:619")
	arrays[Mesh.ARRAY_VERTEX] = points
	LapSpy_rock_mass.lap("rock_mass:620")
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	LapSpy_rock_mass.lap("rock_mass:621")
	arrays[Mesh.ARRAY_INDEX] = indices
	LapSpy_rock_mass.lap("rock_mass:622")
	var mesh := ArrayMesh.new()
	LapSpy_rock_mass.lap("rock_mass:623")
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	LapSpy_rock_mass.lap("rock_mass:624")
	return mesh

## The pieces on the rock, as [piece, Transform3D, stone]: by its look, on its crown and its slopes; boulders
## along the toe of a flank where a room stands beyond, in place of a wall; a few stones at the foot of a free
## flank; and the rocks round each mouth's hole (mouth_rocks()).
static func dress(field: Field, style: String, seed: int, points: PackedVector3Array, above: PackedFloat32Array,
		normals: PackedVector3Array, depths: PackedFloat32Array, floored: PackedByteArray, columns: int, rows: int) -> Array[Array]:
	LapSpy_rock_mass.lap("rock_mass:631")
	var placed: Array[Array] = []
	LapSpy_rock_mass.lap("rock_mass:632")
	if not NatureKit.available():
		LapSpy_rock_mass.lap("rock_mass:633")
		return placed
	LapSpy_rock_mass.lap("rock_mass:634")
	var rng := RandomNumberGenerator.new()
	LapSpy_rock_mass.lap("rock_mass:635")
	rng.seed = seed
	LapSpy_rock_mass.lap("rock_mass:636")
	var crown: Array[Vector3] = []
	LapSpy_rock_mass.lap("rock_mass:637")
	var slope: Array[Vector3] = []
	LapSpy_rock_mass.lap("rock_mass:638")
	var foot: Array[Vector3] = []
	LapSpy_rock_mass.lap("rock_mass:639")
	var grid: int = (columns + 1) * (rows + 1)
	LapSpy_rock_mass.lap("rock_mass:640")
	var top: float = -INF
	LapSpy_rock_mass.lap("rock_mass:641")
	for index: int in range(grid):
		LapSpy_rock_mass.lap("rock_mass:642")
		top = maxf(top, points[index].y)
	LapSpy_rock_mass.lap("rock_mass:643")
	for index: int in range(grid):
		LapSpy_rock_mass.lap("rock_mass:644")
		var at: Vector3 = points[index]
		LapSpy_rock_mass.lap("rock_mass:645")
		var i: int = index % (columns + 1)
		LapSpy_rock_mass.lap("rock_mass:646")
		var j: int = index / (columns + 1)
		LapSpy_rock_mass.lap("rock_mass:647")
		if i < 2 or j < 2 or i > columns - 2 or j > rows - 2:
			LapSpy_rock_mass.lap("rock_mass:648")
			continue
		LapSpy_rock_mass.lap("rock_mass:649")
		if field.by_mouth(Vector2(at.x, at.z), 3.5):
			LapSpy_rock_mass.lap("rock_mass:650")
			continue
		LapSpy_rock_mass.lap("rock_mass:651")
		if at.y > top - 1.8:
			LapSpy_rock_mass.lap("rock_mass:652")
			crown.append(at)
		elif at.y > EDGE and normals[index].y > 0.6:
			LapSpy_rock_mass.lap("rock_mass:654")
			slope.append(at)
		elif above[index] > 0.5 and above[index] < 1.6 and depths[index] > 1.0 and floored[index] == 0 and normals[index].y > 0.7:
			LapSpy_rock_mass.lap("rock_mass:656")
			foot.append(at)
	# [piece, where, size]
	LapSpy_rock_mass.lap("rock_mass:658")
	var wanted: Array[Array] = []
	LapSpy_rock_mass.lap("rock_mass:659")
	match style:
		"crag":
			LapSpy_rock_mass.lap("rock_mass:661")
			for n: int in range(rng.randi_range(5, 8)):
				LapSpy_rock_mass.lap("rock_mass:662")
				wanted.append([["outcrop", "outcrop_b", "rock_c", "rock_f", "boulder"][rng.randi() % 5],
					"crown" if rng.randf() < 0.6 else "slope", rng.randf_range(2.4, 4.2)])
		"tor":
			# Heaps of broad boulders, an outcrop here and there: stacked, not standing on end.
			LapSpy_rock_mass.lap("rock_mass:666")
			for n: int in range(rng.randi_range(9, 13)):
				LapSpy_rock_mass.lap("rock_mass:667")
				wanted.append([["boulder", "rock_f", "boulder", "rock_c", "outcrop"][rng.randi() % 5],
					"crown" if rng.randf() < 0.6 else "slope", rng.randf_range(2.6, 4.8)])
		_:
			LapSpy_rock_mass.lap("rock_mass:670")
			for n: int in range(rng.randi_range(4, 6)):
				LapSpy_rock_mass.lap("rock_mass:671")
				wanted.append([["grass_large", "fern", "bush_small"][rng.randi() % 3], "crown" if rng.randf() < 0.6 else "slope",
					rng.randf_range(0.8, 1.2)])
			LapSpy_rock_mass.lap("rock_mass:673")
			for n: int in range(rng.randi_range(2, 3)):
				LapSpy_rock_mass.lap("rock_mass:674")
				wanted.append([["rock_c", "rock_f", "boulder", "outcrop_b"][rng.randi() % 4], "crown" if rng.randf() < 0.5 else "slope",
					rng.randf_range(1.4, 2.6)])
	LapSpy_rock_mass.lap("rock_mass:676")
	for n: int in range(rng.randi_range(2, 4)):
		LapSpy_rock_mass.lap("rock_mass:677")
		wanted.append([["boulder", "rock", "rock_f", "rock_small", "rock_c"][rng.randi() % 5], "foot", rng.randf_range(0.9, 2.0)])
	LapSpy_rock_mass.lap("rock_mass:678")
	for entry: Array in wanted:
		LapSpy_rock_mass.lap("rock_mass:679")
		var pool: Array[Vector3] = crown
		LapSpy_rock_mass.lap("rock_mass:680")
		match str(entry[1]):
			"slope":
				LapSpy_rock_mass.lap("rock_mass:682")
				pool = slope
			"foot":
				LapSpy_rock_mass.lap("rock_mass:684")
				pool = foot
		LapSpy_rock_mass.lap("rock_mass:685")
		if pool.is_empty() and str(entry[1]) in ["crown", "slope"]:
			LapSpy_rock_mass.lap("rock_mass:686")
			pool = crown if not crown.is_empty() else slope
		LapSpy_rock_mass.lap("rock_mass:687")
		if pool.is_empty():
			LapSpy_rock_mass.lap("rock_mass:688")
			continue
		LapSpy_rock_mass.lap("rock_mass:689")
		var piece: String = entry[0]
		LapSpy_rock_mass.lap("rock_mass:690")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_rock_mass.lap("rock_mass:691")
		if mesh == null:
			LapSpy_rock_mass.lap("rock_mass:692")
			continue
		LapSpy_rock_mass.lap("rock_mass:693")
		var at: Vector3 = pool[rng.randi() % pool.size()]
		LapSpy_rock_mass.lap("rock_mass:694")
		var stone: bool = not piece in ["grass_large", "fern", "bush_small", "grass"]
		LapSpy_rock_mass.lap("rock_mass:695")
		var size: float = float(entry[2])
		LapSpy_rock_mass.lap("rock_mass:696")
		var grown: float = size / NatureKit.width_of(piece)
		LapSpy_rock_mass.lap("rock_mass:697")
		var scale := Vector3(grown, grown * (rng.randf_range(0.75, 1.1) if stone else 1.0), grown * rng.randf_range(0.8, 1.2))
		LapSpy_rock_mass.lap("rock_mass:698")
		var turn := Vector3(rng.randf_range(-0.15, 0.15) if stone else 0.0, rng.randf_range(0.0, TAU),
			rng.randf_range(-0.15, 0.15) if stone else 0.0)
		# Bedded in the rock rather than set on it, a tor's stones less deeply: they stand on it.
		LapSpy_rock_mass.lap("rock_mass:701")
		var spot: Vector3 = at + Vector3.DOWN * (size * ((0.14 if style == "tor" else 0.3) if stone else 0.05))
		LapSpy_rock_mass.lap("rock_mass:702")
		placed.append([piece, Transform3D(Basis.from_euler(turn) * Basis.from_scale(scale), spot), stone])
	LapSpy_rock_mass.lap("rock_mass:703")
	placed.append_array(toe_rocks(field, rng))
	LapSpy_rock_mass.lap("rock_mass:704")
	for mouth: Dictionary in field.mouths:
		LapSpy_rock_mass.lap("rock_mass:705")
		placed.append_array(mouth_rocks(field, mouth, rng))
	LapSpy_rock_mass.lap("rock_mass:706")
	return placed

## Boulders along the toe of each flank where a room stands beyond, a few to a room's side, bedded in the
## foot of the flank on that room's floor: the face comes down into a spill of rock rather than meeting the
## floor along a line, and nothing of it reads as a wall. None in front of a mouth.
static func toe_rocks(field: Field, rng: RandomNumberGenerator) -> Array[Array]:
	LapSpy_rock_mass.lap("rock_mass:712")
	var placed: Array[Array] = []
	LapSpy_rock_mass.lap("rock_mass:713")
	for segment: Dictionary in field.close_edges:
		LapSpy_rock_mass.lap("rock_mass:714")
		var from: Vector2 = segment["from"]
		LapSpy_rock_mass.lap("rock_mass:715")
		var to: Vector2 = segment["to"]
		LapSpy_rock_mass.lap("rock_mass:716")
		var normal: Vector2 = segment["normal"]
		LapSpy_rock_mass.lap("rock_mass:717")
		var along: float = rng.randf_range(0.3, 2.0)
		LapSpy_rock_mass.lap("rock_mass:718")
		while along < Grid.SIZE - 0.3:
			LapSpy_rock_mass.lap("rock_mass:719")
			var piece: String = ["boulder", "rock_f", "boulder", "rock_c", "rock"][rng.randi() % 5]
			LapSpy_rock_mass.lap("rock_mass:720")
			var size: float = rng.randf_range(1.8, 3.4)
			LapSpy_rock_mass.lap("rock_mass:721")
			var on: Vector2 = from.lerp(to, along / Grid.SIZE)
			LapSpy_rock_mass.lap("rock_mass:722")
			along += rng.randf_range(2.6, 4.4)
			# At the toe where the face comes down to the floor there, wherever it wanders to.
			LapSpy_rock_mass.lap("rock_mass:724")
			var out: float = CLOSE_REACH * 0.7
			LapSpy_rock_mass.lap("rock_mass:725")
			for step: int in range(12):
				LapSpy_rock_mass.lap("rock_mass:726")
				field.sample(on + normal * (0.6 + step * 0.35))
				LapSpy_rock_mass.lap("rock_mass:727")
				if field.h - field.g < 1.1:
					LapSpy_rock_mass.lap("rock_mass:728")
					out = 0.6 + step * 0.35
					LapSpy_rock_mass.lap("rock_mass:729")
					break
			LapSpy_rock_mass.lap("rock_mass:730")
			var at: Vector2 = on + normal * (out + rng.randf_range(-0.2, 0.5))
			LapSpy_rock_mass.lap("rock_mass:731")
			if field.by_mouth(at, 1.2):
				LapSpy_rock_mass.lap("rock_mass:732")
				continue
			LapSpy_rock_mass.lap("rock_mass:733")
			var mesh: Mesh = NatureMeshes.mesh(piece)
			LapSpy_rock_mass.lap("rock_mass:734")
			if mesh == null:
				LapSpy_rock_mass.lap("rock_mass:735")
				continue
			LapSpy_rock_mass.lap("rock_mass:736")
			field.sample(at)
			LapSpy_rock_mass.lap("rock_mass:737")
			var grown: float = size / NatureKit.width_of(piece)
			LapSpy_rock_mass.lap("rock_mass:738")
			var scale := Vector3(grown, grown * rng.randf_range(0.7, 1.05), grown * rng.randf_range(0.8, 1.2))
			LapSpy_rock_mass.lap("rock_mass:739")
			var turn := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2)))
			LapSpy_rock_mass.lap("rock_mass:740")
			placed.append([piece, Transform3D(turn * Basis.from_scale(scale), Vector3(at.x, field.g - size * 0.18, at.y)), true])
	LapSpy_rock_mass.lap("rock_mass:741")
	return placed

## A few stones fallen at the foot of a mouth's face, each side unlike the other so that nothing about the way
## in is a doorway: on one side a broad rock against the face beside the opening and a boulder further out, on
## the other a small stone at the opening's foot and a rock along the cleft's side.
static func mouth_rocks(field: Field, mouth: Dictionary, rng: RandomNumberGenerator) -> Array[Array]:
	LapSpy_rock_mass.lap("rock_mass:747")
	var placed: Array[Array] = []
	LapSpy_rock_mass.lap("rock_mass:748")
	var middle: Vector2 = mouth["middle"]
	LapSpy_rock_mass.lap("rock_mass:749")
	var out: Vector2 = mouth["normal"]
	LapSpy_rock_mass.lap("rock_mass:750")
	var along: Vector2 = mouth["along"]
	# The pieces' own frame, right-handed: their broad side along the mouth's edge, their front out of it.
	LapSpy_rock_mass.lap("rock_mass:752")
	var facing := Basis(Vector3(out.y, 0.0, -out.x), Vector3.UP, Vector3(out.x, 0.0, out.y))
	LapSpy_rock_mass.lap("rock_mass:753")
	var hand: float = -1.0 if rng.randf() < 0.5 else 1.0
	# [piece, width, height, depth, out, inner edge across from the opening's middle]
	LapSpy_rock_mass.lap("rock_mass:755")
	var parts: Array[Array] = [
		["rock_f", 2.2, 1.7, 1.9, FACE_OUT + 0.9, (OPENING_HALF + 0.1) * hand],
		["boulder", 1.9, 1.5, 1.7, FACE_OUT + 2.6, (OPENING_HALF + 1.2) * hand],
		["rock_c", 0.8, 0.5, 0.8, FACE_OUT + 0.5, -(OPENING_HALF - 0.35) * hand],
		["rock", 1.6, 1.1, 1.4, FACE_OUT + 3.4 + rng.randf_range(0.0, 0.8), -(OPENING_HALF + 1.6) * hand],
	]
	LapSpy_rock_mass.lap("rock_mass:761")
	for part: Array in parts:
		LapSpy_rock_mass.lap("rock_mass:762")
		var piece: String = part[0]
		LapSpy_rock_mass.lap("rock_mass:763")
		var mesh: Mesh = NatureMeshes.mesh(piece)
		LapSpy_rock_mass.lap("rock_mass:764")
		if mesh == null:
			LapSpy_rock_mass.lap("rock_mass:765")
			continue
		LapSpy_rock_mass.lap("rock_mass:766")
		var wide: float = float(part[1]) * rng.randf_range(0.9, 1.1)
		LapSpy_rock_mass.lap("rock_mass:767")
		var tall: float = float(part[2]) * rng.randf_range(0.9, 1.1)
		LapSpy_rock_mass.lap("rock_mass:768")
		var inner: float = float(part[5])
		LapSpy_rock_mass.lap("rock_mass:769")
		var spot: Vector2 = middle + out * float(part[4]) + along * (inner + signf(inner) * wide * 0.5)
		LapSpy_rock_mass.lap("rock_mass:770")
		field.sample(spot)
		LapSpy_rock_mass.lap("rock_mass:771")
		var scale := Vector3(wide / NatureKit.width_of(piece), tall / NatureKit.height_of(piece), float(part[3]) / NatureKit.depth_of(piece))
		LapSpy_rock_mass.lap("rock_mass:772")
		var turn := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12))
		LapSpy_rock_mass.lap("rock_mass:773")
		placed.append([piece, Transform3D(facing * turn * Basis.from_scale(scale), Vector3(spot.x, field.g - tall * 0.15, spot.y)), true])
	# Outcrops breaking out of the hill's brow either side of the cleft, up on the rock rather than standing on
	# the ground beside the opening, where they stood as the jambs of a door: a big one on one side and a smaller
	# one further off on the other.
	LapSpy_rock_mass.lap("rock_mass:777")
	for side: float in [hand, -hand]:
		LapSpy_rock_mass.lap("rock_mass:778")
		var piece: String = "outcrop" if side == hand else "outcrop_b"
		LapSpy_rock_mass.lap("rock_mass:779")
		var crag: Mesh = NatureMeshes.mesh(piece)
		LapSpy_rock_mass.lap("rock_mass:780")
		if crag == null:
			LapSpy_rock_mass.lap("rock_mass:781")
			continue
		LapSpy_rock_mass.lap("rock_mass:782")
		var big: bool = side == hand
		LapSpy_rock_mass.lap("rock_mass:783")
		var on: Vector2 = middle + along * side * (FACE_HALF + (1.2 if big else 2.6)) - out * rng.randf_range(0.6, 1.4)
		LapSpy_rock_mass.lap("rock_mass:784")
		field.sample(on)
		LapSpy_rock_mass.lap("rock_mass:785")
		var tall: float = rng.randf_range(2.6, 3.4) if big else rng.randf_range(1.8, 2.4)
		LapSpy_rock_mass.lap("rock_mass:786")
		var wide: float = tall * rng.randf_range(0.8, 1.0)
		LapSpy_rock_mass.lap("rock_mass:787")
		var scale := Vector3(wide / NatureKit.width_of(piece), tall / NatureKit.height_of(piece), wide * 0.8 / NatureKit.depth_of(piece))
		LapSpy_rock_mass.lap("rock_mass:788")
		placed.append([piece, Transform3D(facing * Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)) * Basis(Vector3.BACK, side * 0.12)
			* Basis.from_scale(scale), Vector3(on.x, field.h - tall * 0.3, on.y)), true])
	# A broad stone bedded in the rock over the face, off to the side the opening leans from, breaking its line.
	LapSpy_rock_mass.lap("rock_mass:791")
	var stone: Mesh = NatureMeshes.mesh("rock_f")
	LapSpy_rock_mass.lap("rock_mass:792")
	if stone != null:
		LapSpy_rock_mass.lap("rock_mass:793")
		var on: Vector2 = middle + out * (FACE_OUT * 0.45) + along * (-1.3 * hand)
		LapSpy_rock_mass.lap("rock_mass:794")
		field.carving = false
		LapSpy_rock_mass.lap("rock_mass:795")
		field.sample(on)
		LapSpy_rock_mass.lap("rock_mass:796")
		field.carving = true
		LapSpy_rock_mass.lap("rock_mass:797")
		var scale := Vector3(2.4 / NatureKit.width_of("rock_f"), 1.3 / NatureKit.height_of("rock_f"), 1.9 / NatureKit.depth_of("rock_f"))
		LapSpy_rock_mass.lap("rock_mass:798")
		placed.append(["rock_f", Transform3D(facing * Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)) * Basis.from_scale(scale),
			Vector3(on.x, maxf(field.h, BROW_TOP) - 0.45, on.y)), true])
	LapSpy_rock_mass.lap("rock_mass:800")
	return placed

## The rock's shape: its cells, the land round it and its mouths, and what it is at a point (sample()).
class Field:
	extends RefCounted

	var rooms: Dictionary[Vector2i, bool] = {}
	var massif: Dictionary[Vector2i, bool] = {}
	var inside: Dictionary[Vector2i, bool] = {}
	var floors: Dictionary[Vector2i, bool] = {}
	## How far out a flank runs over each cell beyond the rock.
	var reaches: Dictionary[Vector2i, float] = {}
	## The rock's edges with a room beyond, as {"from", "to", "normal"}, along whose toe boulders lie.
	var close_edges: Array[Dictionary] = []
	var ground: Dictionary[Vector2i, float] = {}
	## Each mouth as {"middle", "normal", "along"}: the middle of its edge, out of the room, and along it.
	var mouths: Array[Dictionary] = []
	var shape: Dictionary = {}
	## Where the crown is highest, and how much lower it stands a room's width from there.
	var peak := Vector2.ZERO
	var fall: float = PEAK_FALL
	var broad := FastNoiseLite.new()
	var fine := FastNoiseLite.new()
	var wander := FastNoiseLite.new()
	var patches := FastNoiseLite.new()
	var edge := FastNoiseLite.new()

	## Whether sample() cuts the mouths' clefts: the rock over a mouth's face is the hill as it would stand uncut.
	var carving: bool = true
	## The land as it is drawn at a point of the rock's frame, off the cave's floor (build()'s `land`): the flanks come down to
	## it, not to the heights between the cells' middles, which stood a few units off it on a slope or by a cut and left the
	## rock's foot hanging over the land as a fringe of a wall (the lids at 555, 2026-10-18). Unset, `ground` is read.
	var land: Callable = Callable()
	# What sample() found.
	var h: float = 0.0
	var g: float = 0.0
	## How far the point lies from the rock's edge, less than nothing inside it.
	var depth: float = 0.0
	## How far from the room's cells, 0 over them.
	var room_distance: float = 0.0
	var over_floor: bool = false
	var turf: float = 0.0
	var foot: float = 0.0
	var tone: float = 0.0
	var shade: float = 1.0

	func setup(cells: Array[Vector2i], mouth_sides: Array[Dictionary], crowded: Array[Dictionary], extra: Array[Vector2i],
			heights: Dictionary[Vector2i, float], stood: Array[Vector2i], look: Dictionary, seed: int) -> void:
		shape = look
		ground = heights
		for cell: Vector2i in cells:
			rooms[cell] = true
			inside[cell] = true
		for cell: Vector2i in extra:
			if not rooms.has(cell):
				massif[cell] = true
				inside[cell] = true
		for entry: Dictionary in crowded:
			var beyond: Vector2i = (entry.get("cell", Vector2i.ZERO) as Vector2i) + CELL_STEPS[int(entry.get("side", 0))]
			if not inside.has(beyond):
				floors[beyond] = true
		for cell: Vector2i in stood:
			if not inside.has(cell):
				floors[cell] = true
		for cell: Vector2i in inside:
			for dy: int in range(-1, 2):
				for dx: int in range(-1, 2):
					var near := Vector2i(cell.x + dx, cell.y + dy)
					if not inside.has(near):
						# A free flank runs further out over one cell than over the next, so that its foot swings in and
						# out along the rock as well as wandering.
						reaches[near] = FLOOR_REACH + FLOOR_WANDER * 0.5 if floors.has(near) \
							else float(shape["flank"]) * (0.74 + 0.26 * (RoomCeiling.lattice(seed + 71, near.x, near.y) * 0.5 + 0.5))
			for side: int in range(4):
				var beyond: Vector2i = cell + CELL_STEPS[side]
				if floors.has(beyond):
					var normal := Vector2(CELL_STEPS[side].x, -CELL_STEPS[side].y)
					var on: Vector2 = RockMass.centre(cell) + normal * Grid.SIZE * 0.5
					var tangent := Vector2(-normal.y, normal.x) * Grid.SIZE * 0.5
					close_edges.append({"from": on - tangent, "to": on + tangent, "normal": normal})
		for entry: Dictionary in mouth_sides:
			var cell: Vector2i = entry.get("cell", Vector2i.ZERO)
			if not rooms.has(cell):
				continue
			var step: Vector2i = CELL_STEPS[int(entry.get("side", 0))]
			var normal := Vector2(step.x, -step.y)
			mouths.append({"middle": RockMass.centre(cell) + normal * Grid.SIZE * 0.5, "normal": normal,
				"along": Vector2(-normal.y, normal.x)})
		# The crown over the massif's middle, or over the rooms' pushed back from their mouths.
		var total := Vector2.ZERO
		for cell: Vector2i in (massif if not massif.is_empty() else rooms):
			total += RockMass.centre(cell)
		peak = total / maxf((massif if not massif.is_empty() else rooms).size(), 1.0)
		if massif.is_empty():
			for mouth: Dictionary in mouths:
				peak -= (mouth["normal"] as Vector2) * Grid.SIZE * 0.2 / mouths.size()
			fall = PEAK_FALL * 0.8
		for noise: FastNoiseLite in [broad, fine, wander, patches, edge]:
			noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			noise.fractal_type = FastNoiseLite.FRACTAL_NONE
		broad.seed = seed
		broad.frequency = 1.0 / 5.5
		fine.seed = seed + 1
		fine.frequency = 1.0 / 1.9
		wander.seed = seed + 2
		wander.frequency = 1.0 / 5.0
		patches.seed = seed + 3
		patches.frequency = 1.0 / 4.2
		edge.seed = seed + 4
		edge.frequency = 1.0 / 6.0

	## Whether a point lies within `reach` of a mouth's cleft, in front of the room's edge.
	func by_mouth(at: Vector2, reach: float) -> bool:
		for mouth: Dictionary in mouths:
			var place: Vector2 = frame(at, mouth)
			if place.x > -reach * 0.5 and place.x < CLOSE_REACH + reach and absf(place.y) < MOUTH_HALF + MOUTH_FLARE * maxf(place.x, 0.0) + reach:
				return true
		return false

	## Whether a point is near enough a mouth that the grid keeps it where it is.
	## Where a grid point of the first ring out of a room's edge (within 1.25 STEP of a room's cells, not over them) stands
	## instead: WALL_RING out from the nearest point of those cells, the way it lies. Any other point as it is.
	func wall_ring(at: Vector2) -> Vector2:
		var half: float = Grid.SIZE * 0.5
		var cx: int = roundi(at.x / Grid.SIZE)
		var cy: int = roundi(-at.y / Grid.SIZE)
		var nearest := Vector2.ZERO
		var best: float = INF
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var cell := Vector2i(cx + dx, cy + dy)
				if not rooms.has(cell):
					continue
				var middle: Vector2 = RockMass.centre(cell)
				var on := Vector2(clampf(at.x, middle.x - half, middle.x + half), clampf(at.y, middle.y - half, middle.y + half))
				var away: float = at.distance_to(on)
				if away < best:
					best = away
					nearest = on
		if best <= 0.0 or best > STEP * 1.25:
			return at
		return nearest + (at - nearest) / best * WALL_RING

	func near_mouth(at: Vector2) -> bool:
		for mouth: Dictionary in mouths:
			var place: Vector2 = frame(at, mouth)
			if place.x > -2.0 and place.x < CLOSE_REACH + 1.0 and absf(place.y) < MOUTH_HALF + CHEEK + 2.0:
				return true
		return false

	## Whether a point lies where a mouth's face and the rock over it stand in for the grid (mouth_face()): out of
	## the room's edge as far as the face, across the cleft.
	func cleft_at(at: Vector2) -> bool:
		for mouth: Dictionary in mouths:
			var place: Vector2 = frame(at, mouth)
			if place.x > 0.02 and place.x < FACE_OUT - 0.02 and absf(place.y) < FACE_HALF - 0.02:
				return true
		return false

	## A point's place against a mouth's edge: how far out of it and how far along it from its middle.
	static func frame(at: Vector2, mouth: Dictionary) -> Vector2:
		var off: Vector2 = at - (mouth["middle"] as Vector2)
		return Vector2(off.dot(mouth["normal"]), off.dot(mouth["along"]))

	## How far a flank runs over a room's floor beyond the rock at `at`: FLOOR_REACH and up to FLOOR_WANDER more, wandering
	## along the edge with the noise, so that the face leans back and its foot follows no line of the cells.
	func floor_reach(at: Vector2) -> float:
		return FLOOR_REACH + FLOOR_WANDER * (wander.get_noise_2d(at.x * 1.3 + 211.0, at.y * 1.3 - 57.0) * 0.5 + 0.5)

	## How high the ground stands at a point off the cave's floor: between the cells' middles, and no higher
	## than a room's floor over its cell.
	func ground_at(at: Vector2) -> float:
		if land.is_valid():
			var drawn: float = float(land.call(at.x, at.y))
			var cell := Vector2i(roundi(at.x / Grid.SIZE), roundi(-at.y / Grid.SIZE))
			if floors.has(cell) and ground.has(cell):
				drawn = minf(drawn, ground[cell])
			return drawn
		if ground.is_empty():
			return 0.0
		var fx: float = at.x / Grid.SIZE
		var fy: float = -at.y / Grid.SIZE
		var x0: int = floori(fx)
		var y0: int = floori(fy)
		var tx: float = fx - x0
		var ty: float = fy - y0
		var height: float = lerpf(lerpf(ground.get(Vector2i(x0, y0), 0.0), ground.get(Vector2i(x0 + 1, y0), 0.0), tx),
			lerpf(ground.get(Vector2i(x0, y0 + 1), 0.0), ground.get(Vector2i(x0 + 1, y0 + 1), 0.0), tx), ty)
		var own := Vector2i(roundi(fx), roundi(fy))
		if floors.has(own) and ground.has(own):
			height = minf(height, ground[own])
		return height

	## The rock at a point, in the members above: its height over the cave's floor and the ground's there,
	## how far it lies from the rock's edge and the room's cells, whether it lies over another room's floor
	## or in a mouth's cleft, and how it is coloured there.
	func sample(at: Vector2) -> void:
		var half: float = Grid.SIZE * 0.5
		var cx: int = roundi(at.x / Grid.SIZE)
		var cy: int = roundi(-at.y / Grid.SIZE)
		var outside: float = INF
		var within: float = Grid.SIZE
		room_distance = INF
		var reach_sum: float = 0.0
		var close_sum: float = 0.0
		var weights: float = 0.0
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var cell := Vector2i(cx + dx, cy + dy)
				var ox: float = maxf(absf(at.x - cell.x * Grid.SIZE) - half, 0.0)
				var oz: float = maxf(absf(at.y + cell.y * Grid.SIZE) - half, 0.0)
				var away: float = sqrt(ox * ox + oz * oz)
				if inside.has(cell):
					outside = minf(outside, away)
					if rooms.has(cell):
						room_distance = minf(room_distance, away)
				else:
					within = minf(within, away)
					if reaches.has(cell):
						var weight: float = 1.0 - smoothstep(0.0, BLEND, away)
						reach_sum += weight * reaches[cell]
						close_sum += weight if floors.has(cell) else 0.0
						weights += weight
		var own := Vector2i(cx, cy)
		depth = -within if inside.has(own) else outside
		over_floor = floors.has(own)
		g = ground_at(at)
		var crown: float = float(shape["crown"])
		# How far the rock's edge nearest the point lies from the room's cells: none on a room's own edge, where its
		# walls stand behind. Measured at the edge, not at the point, so that a flank is one profile all the way down.
		var edge_room: float = maxf(room_distance - maxf(depth, 0.0), 0.0)
		var near_rooms: float = 1.0 - smoothstep(1.0, 7.0, edge_room)
		var walled: float = 1.0 - smoothstep(0.3, 1.5, edge_room)
		# The massif's own edges pull back into its cells, more here and less there, so that the hill over the free
		# cells is round and wandering rather than their square; the room's edges stay where its walls are, and
		# the massif's middle keeps its crown.
		var pulled: float = RECEDE * smoothstep(2.0, 8.0, edge_room) * (1.0 - smoothstep(2.0, 8.0, -depth)) \
			* (0.5 + 0.5 * wander.get_noise_2d(at.y * 0.8 - 37.0, at.x * 0.8))
		depth += pulled
		# The rock's edge stands higher over the rooms' walls than at the massif's, and rises and falls along it.
		var rim: float = lerpf(MASSIF_RIM, RIM, near_rooms) + float(shape["rim"]) + edge.get_noise_2d(at.x, at.y) * RIM_WANDER
		# Where a room's floor lies beyond, the edge stands lower, no more than keeps the walls' tops covered (CLOSE_RIM), so
		# that the short flank down to that floor leans back rather than standing as a box's side.
		var near_floor: float = close_sum / weights if weights > 0.0 else 0.0
		rim = lerpf(rim, minf(rim, CLOSE_RIM + edge.get_noise_2d(at.y, at.x) * 0.4), near_floor)
		var rough: float = broad.get_noise_2d(at.x, at.y)
		tone = rough
		# The crown highest at the peak and lower away from it, a dome rather than a table.
		var peak_here: float = crown - fall * at.distance_squared_to(peak) / (Grid.SIZE * Grid.SIZE) \
			+ rough * float(shape["rough"]) * 0.8
		var relief: float = maxf(peak_here - rim, 0.8)
		# How steeply the rock leaves its edge: inward it rises at this and rounds over to the crown, outward it
		# goes on down, so that the edge is no shoulder. Over the walls' backs no steeper than keeps them covered.
		var slope: float = float(shape["slope"])
		slope = lerpf(slope, minf(slope, maxf((rim - WALL_TOP) / WALL_BACK, 0.2)), walled)
		var grain: float = rough * float(shape["rough"]) + fine.get_noise_2d(at.x, at.y) * float(shape["fine"])
		if depth <= 0.0:
			var e: float = minf(-depth, 2.0 * relief / slope)
			h = rim + slope * e - slope * slope / (4.0 * relief) * e * e + grain * smoothstep(0.0, 2.4, -depth)
		else:
			var reach: float = reach_sum / weights if weights > 0.0 else float(shape["flank"])
			# How much a room stands beyond here, rather than open land.
			var close: float = close_sum / weights if weights > 0.0 else 0.0
			var shorten: float = lerpf(WANDER, CLOSE_WANDER, close)
			reach *= 1.0 - shorten * (wander.get_noise_2d(at.x, at.y) * 0.5 + 0.5)
			# The flank below the walls' backs swings out and in as well, so that its foot follows no line of the cells,
			# less where a room stands beyond: no more than keeps it falling all the way down.
			var swing: float = SWING * (1.0 - 0.6 * close) * edge.get_noise_2d(at.y * 0.7 + 91.0, at.x * 0.7) \
				* smoothstep(WALL_BACK, WALL_BACK + 3.0, depth)
			h = RockMass.flank(maxf(depth - swing, 0.0), reach, rim, slope, g, walled)
			# Over another room's floor the rock keeps to a close flank, whatever the flank round the corner does.
			if over_floor:
				# A floor far under the rock's edge takes a longer run, so that the face down to it leans back as far
				# as LEAN (its run per unit of drop) whatever the drop, up to CLOSE_REACH plus a little.
				var lean_reach: float = minf(WALL_BACK + LEAN * maxf(rim - (g + SINK), 0.0), CLOSE_REACH + 1.0)
				h = minf(h, RockMass.flank(depth, maxf(floor_reach(at), lean_reach), rim, slope, g, walled))
			var height: float = clampf((h - (g + SINK)) / 3.0, 0.0, 1.0)
			h += grain * 0.6 * height * smoothstep(0.0, WALL_BACK * 2.0, depth)
		var ledge: float = float(shape["ledge"])
		if ledge > 0.0 and h > g + 0.3:
			# Ledges: the height held flat for most of a step and then climbing to the next.
			var steps: float = (h - g) / ledge
			h = g + (floorf(steps) + smoothstep(0.62, 1.0, steps - floorf(steps))) * ledge
		# Clear of the walls over the room's cells and over the backs of the walls round them.
		if room_distance <= 0.0:
			h = maxf(h, EDGE)
		elif room_distance < WALL_BACK:
			h = maxf(h, WALL_TOP)
		# The cleft in front of each mouth: the hill's flank turning in to the hole, its floor under the ground.
		shade = 1.0
		for mouth: Dictionary in mouths:
			var place: Vector2 = frame(at, mouth)
			if place.x < -3.0 or place.x > CLOSE_REACH + 6.0:
				continue
			var open: float = MOUTH_HALF + MOUTH_FLARE * maxf(place.x - FACE_OUT, 0.0)
			var carve: float = (1.0 - smoothstep(open, open + CHEEK, absf(place.y))) * (1.0 if place.x >= FACE_OUT - 0.01 else 0.0)
			if carve > 0.0 and carving:
				h = lerpf(h, g + SINK - 0.5, carve)
			# Darker in the cleft and round the hole.
			var from_hole: float = Vector2(maxf(place.x, 0.0), maxf(absf(place.y) - MOUTH_HALF, 0.0)).length()
			shade = minf(shade, lerpf(0.62, 1.0, smoothstep(0.0, 5.0, from_hole)))
		h = maxf(h, g + SINK - 0.5)
		# Turf in patches where the rock is high and lies back; the land's own at the foot of a free flank.
		var patch: float = patches.get_noise_2d(at.x, at.y) * 0.5 + 0.5
		var share: float = float(shape["turf"])
		turf = smoothstep(1.0 - share - 0.08, 1.0 - share + 0.08, patch) * smoothstep(rim - 0.6, rim + 0.8, h)
		foot = 0.0 if over_floor else (1.0 - smoothstep(0.2, 1.4, h - g)) * smoothstep(0.0, 2.0, depth)
