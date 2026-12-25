class_name RockMass
extends RefCounted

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
## The rock's colour under the country's palette: a muted grey-brown.
const ROCK_TONE := Color(0.62, 0.6, 0.6)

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
	if not forced.is_empty():
		return forced
	var said: String = words.to_lower()
	if not said.is_empty():
		if WordLists.rx("rock_mass.CRAG_WORDS").search(said) != null:
			return "crag"
		if WordLists.rx("rock_mass.TOR_WORDS").search(said) != null:
			return "tor"
	match terrain:
		"MOUNTAINS":
			return "crag"
		"HILLS":
			return "tor"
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
	var rock_colour: Color = look.get("rock_colour", Palette.COUNTRY * ROCK_TONE)
	var turf_colour: Color = look.get("turf_colour", Color(Vocab.ground_colour("FIELD")))
	var heights: PackedStringArray = []
	var keys: Array[Vector2i] = ground.keys()
	keys.sort()
	for cell: Vector2i in keys:
		heights.append("%d,%d:%.2f" % [cell.x, cell.y, ground[cell]])
	var key: String = "%d|%s|%s|%s|%s|%s|%s|%s|%s|%s|%s" % [seed, style, cells, mouths, crowded, massif, floors, ";".join(heights),
		rock_colour.to_html(), turf_colour.to_html(), land.is_valid()]
	if not _made.has(key):
		_made[key] = make(cells, mouths, crowded, seed, style, massif, ground, floors, rock_colour, turf_colour, land)
		_made[key]["material"] = rock_material(_made[key]["base"])
	var made: Dictionary = _made[key]
	var node := MeshInstance3D.new()
	node.name = "RockCap"
	SightLand.mark(node)
	node.mesh = made["rock"]
	# What of it stands over the rooms themselves, up to its crown: what the window asks of it when it
	# fades the rock for being in the way (LocalSpaceRoot.update_lids()), without its flanks or its massif.
	node.set_meta("rooms_box", made["rooms_box"])
	var material: Material = made["material"]
	node.material_override = material
	node.set_meta("opaque_material", material)
	DrawReach.none(node)
	if made["veil"] != null:
		var veil := MeshInstance3D.new()
		veil.name = "Mouth"
		veil.mesh = made["veil"]
		# The opening's dark, fitting the kit rock's hole (OPENING_HALF wide either side, its crown springing under OPENING_TOP).
		var dark: ShaderMaterial = OpeningDark.arch(OPENING_HALF, OPENING_TOP - OPENING_HALF, ROCK_TONE)
		veil.material_override = dark
		veil.set_meta("opaque_material", dark)
		DrawReach.none(veil)
		node.add_child(veil)
	for entry: Array in made["pieces"]:
		var mesh: Mesh = NatureMeshes.mesh(str(entry[0]))
		if mesh == null:
			continue
		var part := MeshInstance3D.new()
		part.name = "Piece"
		part.mesh = mesh
		if bool(entry[2]):
			SightLand.mark(part)
		part.transform = entry[1]
		var piece_material: ShaderMaterial = Palette.shade(mesh.surface_get_material(0) as StandardMaterial3D, look.get("tint", Palette.COUNTRY),
			float(look.get("saturation", Palette.SATURATION)), 0.0, Palette.DETAIL_ROCK if bool(entry[2]) else -1)
		part.material_override = piece_material
		part.set_meta("opaque_material", piece_material)
		DrawReach.none(part)
		node.add_child(part)
	return node

## The rock's own shader (rock_mass.gdshader): the palette's colours with the land's mountain rock as grain and relief.
const SHADER: Shader = Palette.ROCK_SHADER
## The land's own rock pictures (WorldTerrain.MOUNTAIN_MAPS' ms_rock_map and ms_normal_map, the store's mountain pack,
## assets/mountain/README.md), by the shader parameter they go to; kept in _made under MAPS_KEY once read, empty where
## the pack is not installed, when the rock is the palette's flat colour as before (WorldTerrain warns of the pack).
const MAPS: Dictionary[String, String] = {
	"rock_map": "res://assets/mountain/rock_albedo_height.png",
	"rock_normals": "res://assets/mountain/mountain_normals.png",
}
const MAPS_KEY: String = "#mountain maps"
const SHELL_FACES: StringName = &"shell_faces"
const SHELL_SHADER: Shader = Palette.CAVE_TOP_SHADER
const CAVE_STONES: Dictionary[String, String] = {
	"stone_maps": "res://assets/mountain/cave_stones_albedo_height.png",
	"stone_normals": "res://assets/mountain/cave_stones_normals.png",
}
const CAVE_STONE_LAYERS: Array[String] = ["", "ice", "hewn", "earth", "mud", "wood", "bark", "web", "granite", "marble", "basalt",
	"limestone", "chalk", "sandstone", "slate", "obsidian"]
## B9 (caves/b9-ice-hewn-textures; the user, 2026-11-30, the CC0 picks): the pictures of a stone other than the land's rock, the same two
## parameters, packed as the land's (assets/mountain/README.md, tools/pack_cave_stone.py): ambientCG Ice001 for "ice", Rock050 for "hewn"
## (rock cut by hand); a stone whose pictures are not installed falls back to the land's rock. The cave shell reads every cave surface
## from its own texture arrays instead (CAVE_STONES, FEAT.453).
const STONE_MAPS: Dictionary[String, Dictionary] = {
	"ice": {"rock_map": "res://assets/mountain/ice_albedo_height.png", "rock_normals": "res://assets/mountain/ice_normals.png"},
	"hewn": {"rock_map": "res://assets/mountain/hewn_albedo_height.png", "rock_normals": "res://assets/mountain/hewn_normals.png"},
}

## The material of a rock tinted `base`: the palette material's parameters, so that its see-through twin
## (Palette.faded()) is the same colour, on rock_mass.gdshader, textured where the mountain pack is installed; in `stone`'s
## pictures (STONE_MAPS) where it names one that is installed, else the land's rock.
static func rock_material(base: Color, stone: String = "") -> ShaderMaterial:
	var palette: ShaderMaterial = Palette.shade(null, base, 1.0, 0.0, Palette.DETAIL_ROCK)
	var maps: Dictionary = maps_of(stone)
	if maps.is_empty() and not stone.is_empty():
		maps = maps_of("")
	# A copy of the palette material, its parameters and all, on the rock's shader.
	var material: ShaderMaterial = palette.duplicate() as ShaderMaterial
	material.shader = SHADER
	material.set_shader_parameter("rock_textured", not maps.is_empty())
	if not maps.is_empty():
		for parameter: String in maps:
			material.set_shader_parameter(parameter, maps[parameter])
	return material

static func pictures() -> PackedStringArray:
	var out := PackedStringArray(MAPS.values())
	for maps: Dictionary in STONE_MAPS.values():
		out.append_array(PackedStringArray(maps.values()))
	return out

## The pictures of `stone` (STONE_MAPS; "" the land's rock, MAPS) by shader parameter, read once; empty where any is not installed.
static func maps_of(stone: String) -> Dictionary:
	var key: String = MAPS_KEY + (" " + stone if not stone.is_empty() else "")
	if not _made.has(key):
		var paths: Dictionary = STONE_MAPS.get(stone, {}) if not stone.is_empty() else MAPS
		var read: Dictionary = {}
		for parameter: String in paths:
			var texture: Texture2D = loaded(paths[parameter]) as Texture2D
			if texture == null:
				read.clear()
				break
			read[parameter] = texture
		_made[key] = read
	return _made[key]

static func loaded(path: String) -> Resource:
	return load(path) if ResourceLoader.exists(path) else null

static func shell_face(catalogue: MapCatalogue, id: String) -> ShaderMaterial:
	if catalogue == null:
		return null
	var store: TileStore = TileStore.of(catalogue)
	if not store.owns(id):
		return null
	var colour: String = store.rock_of[id]
	var surface: int = maxi(store.layers.find(store.surface_of.get(id, "")), 0)
	var key: String = "%s|%d" % [colour, surface]
	var kept: ShaderMaterial = catalogue.derived_get(SHELL_FACES, key) as ShaderMaterial
	if kept == null:
		var made: ShaderMaterial = shell_rock(Color.html(colour), store.layers)
		made.set_shader_parameter("one_surface", surface)
		kept = catalogue.derived_keep(SHELL_FACES, key, made) as ShaderMaterial
	return kept

static func shell_rock(base: Color, layers: Array) -> ShaderMaterial:
	var made: ShaderMaterial = RockMass.rock_material(base).duplicate() as ShaderMaterial
	made.shader = SHELL_SHADER
	var arrays: Dictionary = stone_arrays(layers)
	made.set_shader_parameter("rock_textured", not arrays.is_empty())
	for parameter: String in arrays:
		made.set_shader_parameter(parameter, arrays[parameter])
	return made

static func stone_arrays(layers: Array) -> Dictionary:
	if layers.size() > CAVE_STONE_LAYERS.size():
		return _flat("the cave file names %d surfaces, the game knows %d" % [layers.size(), CAVE_STONE_LAYERS.size()])
	for i: int in layers.size():
		if str(layers[i]) != CAVE_STONE_LAYERS[i]:
			return _flat("the cave file's surface %d is \"%s\", the game's \"%s\"" % [i, layers[i], CAVE_STONE_LAYERS[i]])
	var made: Dictionary = {}
	for parameter: String in CAVE_STONES:
		var path: String = CAVE_STONES[parameter]
		var array: TextureLayered = loaded(path) as TextureLayered
		if array == null:
			return _flat("%s is not imported (tools/store.sh pull, then an import)" % path)
		if array.get_layers() < layers.size():
			return _flat("%s holds %d surfaces, the cave file names %d (pull and import again)" % [path, array.get_layers(), layers.size()])
		made[parameter] = array
	return made


static func _flat(why: String) -> Dictionary:
	push_warning("RockMass: the caves are drawn in flat colour: " + why)
	return {}

## rock_material() of `base`, made once and shared (BarrierRocks' one material: one batch key, one see-through twin).
static func shared_material(base: Color, stone: String = "") -> ShaderMaterial:
	var key: String = "#shared " + base.to_html() + (" " + stone if not stone.is_empty() else "")
	if not _made.has(key):
		_made[key] = {"material": rock_material(base, stone)}
	return _made[key]["material"]

## The rocks made so far, by what they were made from: a cave's rock is the same in every build, and
## making one costs some milliseconds on the main thread as the window brings it in.
static var _made: Dictionary[String, Dictionary] = {}

## The meshes of a rock and where the pieces on it stand, as {"rock": ArrayMesh, "veil": ArrayMesh or null,
## "base": the colour its material is tinted, "pieces": [[piece, Transform3D, stone]], "rooms_box": AABB}.
## See build().
static func make(cells: Array[Vector2i], mouths: Array[Dictionary], crowded: Array[Dictionary], seed: int,
		style: String, massif: Array[Vector2i], ground: Dictionary[Vector2i, float], floors: Array[Vector2i],
		rock_colour: Color, turf_colour: Color, land: Callable = Callable()) -> Dictionary:
	var shape: Dictionary = SHAPES.get(style, SHAPES["knoll"])
	var field := Field.new()
	field.land = land
	field.setup(cells, mouths, crowded, massif, ground, floors, shape, seed)
	var low := Vector2(INF, INF)
	var high := Vector2(-INF, -INF)
	for cell: Vector2i in field.inside:
		var middle: Vector2 = centre(cell)
		low = low.min(middle - Vector2.ONE * Grid.SIZE * 0.5)
		high = high.max(middle + Vector2.ONE * Grid.SIZE * 0.5)
	low -= Vector2.ONE * MARGIN
	high += Vector2.ONE * MARGIN
	var columns: int = roundi((high.x - low.x) / STEP)
	var rows: int = roundi((high.y - low.y) / STEP)
	var count: int = (columns + 1) * (rows + 1)
	var points := PackedVector3Array()
	points.resize(count)
	var above := PackedFloat32Array()
	above.resize(count)
	var turfy := PackedFloat32Array()
	turfy.resize(count)
	var foot := PackedFloat32Array()
	foot.resize(count)
	var tones := PackedFloat32Array()
	tones.resize(count)
	var shadow := PackedFloat32Array()
	shadow.resize(count)
	# How far from the rock's edge each point lies, and whether over another room's floor: for the pieces.
	var depths := PackedFloat32Array()
	depths.resize(count)
	var floored := PackedByteArray()
	floored.resize(count)
	var over_rooms: float = EDGE
	for j: int in range(rows + 1):
		for i: int in range(columns + 1):
			var at := Vector2(low.x + i * STEP, low.y + j * STEP)
			# Inner points wander, so the faces are not a grid; the edges of the grid and the mouths' clefts
			# stay straight. The first ring of points out of a room's edge stands on the backs of its walls instead
			# (WALL_RING), so that the faces between it and the edge keep the walls covered.
			if i > 0 and j > 0 and i < columns and j < rows and not field.near_mouth(at):
				var ring: Vector2 = field.wall_ring(at)
				if ring != at:
					at = ring
				else:
					at += Vector2(RoomCeiling.lattice(seed + 11, i, j), RoomCeiling.lattice(seed + 13, i, j)) * STEP * 0.28
			field.sample(at)
			var k: int = j * (columns + 1) + i
			points[k] = Vector3(at.x, field.h, at.y)
			above[k] = field.h - (field.g + SINK)
			turfy[k] = field.turf
			foot[k] = field.foot
			tones[k] = field.tone
			shadow[k] = field.shade
			depths[k] = field.depth
			floored[k] = 1 if field.over_floor else 0
			if field.room_distance <= 0.0:
				over_rooms = maxf(over_rooms, field.h)
	# The normals from the heights, so that the rock is shaded smooth, and the colours: rock, turf in
	# patches on the crown where it lies flat enough, the land's at the foot of a free flank.
	var base: Color = Color(maxf(rock_colour.r, turf_colour.r), maxf(rock_colour.g, turf_colour.g), maxf(rock_colour.b, turf_colour.b))
	var rock_ratio: Color = ratio(rock_colour, base)
	var turf_ratio: Color = ratio(turf_colour, base)
	var normals := PackedVector3Array()
	normals.resize(count)
	var colours := PackedColorArray()
	colours.resize(count)
	for j: int in range(rows + 1):
		for i: int in range(columns + 1):
			var k: int = j * (columns + 1) + i
			var west: Vector3 = points[k - 1] if i > 0 else points[k]
			var east: Vector3 = points[k + 1] if i < columns else points[k]
			var north: Vector3 = points[k - columns - 1] if j > 0 else points[k]
			var south: Vector3 = points[k + columns + 1] if j < rows else points[k]
			var normal: Vector3 = (south - north).cross(east - west).normalized()
			if normal.y < 0.0:
				normal = -normal
			normals[k] = normal
			var flat: float = smoothstep(0.8, 0.93, normal.y)
			var grass: float = clampf(turfy[k] * flat + foot[k] * smoothstep(0.55, 0.85, normal.y), 0.0, 1.0)
			# Steep rock a little darker than rock lying back, and patches warmer and cooler.
			# Darker low on a face, where it meets the ground, than high on it.
			var shade: float = lerpf(0.92, 1.0, normal.y * normal.y) * (1.0 + 0.08 * tones[k]) * shadow[k] \
				* lerpf(0.9, 1.0, smoothstep(0.0, 3.0, above[k]))
			var colour: Color = rock_ratio.lerp(turf_ratio, grass) * Color(1.0 + 0.03 * tones[k], 1.0, 1.0 - 0.03 * tones[k])
			colours[k] = encoded(colour, shade)
	var indices := PackedInt32Array()
	for j: int in range(rows):
		for i: int in range(columns):
			var a: int = j * (columns + 1) + i
			var b: int = a + 1
			var c: int = a + columns + 2
			var e: int = a + columns + 1
			var halves: Array = [PackedInt32Array([a, b, c]), PackedInt32Array([a, c, e])] if (i + j) % 2 == 0 \
				else [PackedInt32Array([a, b, e]), PackedInt32Array([b, c, e])]
			for tri: PackedInt32Array in halves:
				# Nothing that lies wholly under the land, and nothing in front of a mouth's hole.
				if above[tri[0]] <= 0.02 and above[tri[1]] <= 0.02 and above[tri[2]] <= 0.02:
					continue
				var middle: Vector3 = (points[tri[0]] + points[tri[1]] + points[tri[2]]) / 3.0
				if field.cleft_at(Vector2(middle.x, middle.z)):
					continue
				# Seen from over it, a face whose corners run clockwise is its front.
				indices.append_array(tri)
	for mouth: Dictionary in field.mouths:
		mouth_face(field, mouth, points, normals, colours, indices, rock_ratio, seed)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colours
	arrays[Mesh.ARRAY_INDEX] = indices
	var rock := ArrayMesh.new()
	GpuReadback.add_held(rock, Mesh.PRIMITIVE_TRIANGLES, arrays)
	var room_low := Vector2(INF, INF)
	var room_high := Vector2(-INF, -INF)
	for cell: Vector2i in field.rooms:
		room_low = room_low.min(centre(cell) - Vector2.ONE * Grid.SIZE * 0.5)
		room_high = room_high.max(centre(cell) + Vector2.ONE * Grid.SIZE * 0.5)
	var over := AABB(Vector3(room_low.x, 0.0, room_low.y), Vector3(room_high.x - room_low.x, over_rooms, room_high.y - room_low.y))
	return {"rock": rock, "veil": veil(field), "base": base, "rooms_box": over,
		"pieces": dress(field, style, seed, points, above, normals, depths, floored, columns, rows)}

## What a colour is of another, channel by channel in the linear light the shader works in, no more than 1:
## what turns a material tinted `base` into `colour`, before encoded() makes it a vertex colour.
static func ratio(colour: Color, base: Color) -> Color:
	var mine: Color = colour.srgb_to_linear()
	var theirs: Color = base.srgb_to_linear()
	return Color(clampf(mine.r / maxf(theirs.r, 0.001), 0.0, 1.0), clampf(mine.g / maxf(theirs.g, 0.001), 0.0, 1.0),
		clampf(mine.b / maxf(theirs.b, 0.001), 0.0, 1.0))

## The vertex colour for a linear `ratio` of the material's tint, shaded by `shade`: the renderer reads a
## vertex's colour as sRGB, as it reads the tint (an off-screen check drew a grey of 0.5 alike either way).
static func encoded(ratio_: Color, shade: float) -> Color:
	return Color(clampf(ratio_.r * shade, 0.0, 1.0), clampf(ratio_.g * shade, 0.0, 1.0), clampf(ratio_.b * shade, 0.0, 1.0)).linear_to_srgb()

## A cell's middle, in the units of the frame it stands in.
static func centre(cell: Vector2i) -> Vector2:
	return Vector2(cell.x, -cell.y) * Grid.SIZE

## The height of a flank `t` out from the rock's edge, over a run of `reach`, from `rim` at the edge, leaving
## it at `slope` (the rise inside going on down), to under the ground `ground`: rounding over the backs of
## the walls (to WALL_BACK), and then a concave run whose foot flattens into the land. It keeps to WALL_TOP over
## the walls' backs as much as `walls` says (1 on a room's own edge, 0 at the massif's), and the run below is
## the steeper for it.
static func flank(t: float, reach: float, rim: float, slope: float, ground: float, walls: float) -> float:
	var sunk: float = ground + SINK
	if t >= reach:
		return sunk
	var drop: float = rim - sunk
	if drop < 0.3:
		return lerpf(rim, sunk, smoothstep(0.0, 1.0, t / reach))
	var knee: float = minf(WALL_BACK, reach * 0.4)
	var run: float = reach - knee
	# How sharply the top rounds over, so that its slope at the knee meets the concave run below.
	var bend: float = (CONCAVE * (drop - slope * knee) / run - slope) / (2.0 * knee + CONCAVE * knee * knee / run)
	bend = maxf(bend, 0.0)
	bend = lerpf(bend, minf(bend, maxf((rim - slope * knee - WALL_TOP) / (knee * knee), 0.0)), clampf(walls, 0.0, 1.0))
	if t <= knee:
		return rim - slope * t - bend * t * t
	var at_knee: float = rim - slope * knee - bend * knee * knee
	var steep: float = slope + 2.0 * bend * knee
	var power: float = clampf(steep * run / maxf(at_knee - sunk, 0.01), 0.6, BOW_MOST)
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
	var middle: Vector2 = mouth["middle"]
	var out: Vector2 = mouth["normal"]
	var along: Vector2 = mouth["along"]
	var out3 := Vector3(out.x, 0.0, out.y)
	var columns: int = roundi(FACE_HALF * 2.0 / 0.4)
	# The grid's own heights on the room's edge and on the cut, a step of the grid apart, which the rock over
	# the face and the face meet: straight between them, as the grid's faces run.
	var grid_steps: int = roundi(FACE_HALF * 2.0 / STEP)
	var back: PackedFloat32Array = []
	var cut: PackedFloat32Array = []
	for n: int in range(grid_steps + 1):
		var a: float = -FACE_HALF + STEP * n
		field.sample(middle + along * a)
		back.append(field.h)
		field.sample(middle + along * a + out * FACE_OUT)
		cut.append(field.h)
	var lerped := func(values: PackedFloat32Array, a: float) -> float:
		var t: float = clampf((a + FACE_HALF) / STEP, 0.0, grid_steps)
		var n: int = mini(floori(t), grid_steps - 1)
		return lerpf(values[n], values[n + 1], t - n)
	# The hill as it would stand uncut at the face: where the rock over the face comes down to.
	var tops: PackedFloat32Array = []
	field.carving = false
	for k: int in range(columns + 1):
		var a: float = -FACE_HALF + 0.4 * k
		field.sample(middle + along * a + out * FACE_OUT)
		# Over the kit's rock and the dark the hill stands at least BROW_TOP at the cut, however steeply the flank
		# falls on either side: a brow over the opening, which comes down to the flank at the cut's ends.
		var brow: float = (BROW_TOP + 0.35 * RoomCeiling.noise(seed + 61, a, 0.0, 1.3) + 0.3 * cos(a / FACE_HALF * PI * 0.5)) \
			* (1.0 - smoothstep(FACE_HALF - 1.0, FACE_HALF, absf(a)))
		tops.append(maxf(field.h, brow) if k > 0 and k < columns else float(lerped.call(cut, a)))
	field.carving = true
	# The rock over the face, from the room's edge to the cut.
	var over: int = points.size()
	for k: int in range(columns + 1):
		var a: float = -FACE_HALF + 0.4 * k
		var rear: Vector2 = middle + along * a
		var front: Vector2 = rear + out * FACE_OUT
		points.append(Vector3(rear.x, float(lerped.call(back, a)), rear.y))
		points.append(Vector3(front.x, tops[k], front.y))
		var fall: float = (float(lerped.call(back, a)) - tops[k]) / FACE_OUT
		for i: int in range(2):
			normals.append((Vector3.UP + out3 * fall).normalized())
			colours.append(encoded(rock, 0.9))
	for k: int in range(columns):
		var a: int = over + k * 2
		quad_facing(points, indices, a, a + 2, a + 3, a + 1, Vector3.UP + out3 * 0.2)
	# The face: its outer edge from the foot of the opening along the cleft's floor and side to one end of the
	# cut, back along the hill's line over the cut to its other end, and down the other side to the opening's
	# other foot; the opening's outline the same way round, from that foot over its top to its other foot.
	var outline: Array[Vector2] = []
	for k: int in range(columns + 1):
		outline.append(Vector2(-FACE_HALF + 0.4 * k, tops[k]))
	var floor_line := func(a: float) -> float:
		return float(lerped.call(cut, a))
	var aside: float = RoomCeiling.lattice(seed + 57, 0, 0) * 0.14
	var foot_right: float = aside + OPENING_HALF
	var foot_left: float = aside - OPENING_HALF
	var edge: Array[Vector2] = []
	var a_run: float = foot_right
	while a_run < FACE_HALF - 0.01:
		edge.append(Vector2(a_run, float(floor_line.call(a_run))))
		a_run = minf(a_run + 0.4, FACE_HALF)
	for k: int in range(columns, -1, -1):
		edge.append(outline[k])
	a_run = -FACE_HALF + 0.4
	while a_run < foot_left - 0.01:
		edge.append(Vector2(a_run, float(floor_line.call(a_run))))
		a_run += 0.4
	edge.append(Vector2(foot_left, float(floor_line.call(foot_left))))
	# The opening, by as many points as the edge, spaced by angle; its outline wanders with a few smooth waves.
	var phases: Array[float] = []
	for n: int in range(4):
		phases.append((RoomCeiling.lattice(seed + 59, n, 0) + 1.0) * PI)
	var hole: Array[Vector2] = []
	var count: int = edge.size()
	var lean: float = RoomCeiling.lattice(seed + 63, 0, 0) * 0.3
	for k: int in range(count):
		var angle: float = PI * k / (count - 1)
		var wave: float = 0.1 * sin(angle * 2.0 + phases[0]) + 0.06 * sin(angle * 5.0 + phases[1])
		var rise: float = 0.07 * sin(angle * 3.0 + phases[2]) + 0.04 * sin(angle * 7.0 + phases[3])
		var foot: float = minf(float(floor_line.call(aside + OPENING_HALF * cos(angle))), 0.0) - 0.3
		var opening := Vector2(aside + lean * sin(angle) + OPENING_HALF * cos(angle) * (1.0 + wave) * lerpf(1.0, 0.9, sin(angle)),
			foot + (OPENING_TOP * (1.0 + rise) - foot) * pow(sin(angle), 0.5))
		# Always under the face's edge, where the hill over it stands low.
		opening.y = minf(opening.y, (edge[k] as Vector2).y - 0.4) if k > 0 and k < count - 1 else opening.y
		hole.append(opening)
	var rows: int = 4
	var start: int = points.size()
	var ring: Array[Vector3] = []
	for k: int in range(count):
		for row: int in range(rows + 1):
			var t: float = float(row) / rows
			var place: Vector2 = (hole[k] as Vector2).lerp(edge[k], t)
			# Bumps out of the cut, never back into the dark behind it, and none on its outer edge.
			var bump: float = (RoomCeiling.lattice(seed + 55, k, row) * 0.5 + 0.5) * 0.4 * sin(t * PI) + (0.12 if row == 0 else 0.0)
			var on: Vector2 = middle + along * place.x + out * (FACE_OUT + bump)
			ring.append(Vector3(on.x, place.y, on.y))
	for k: int in range(count):
		for row: int in range(rows + 1):
			var at: int = k * (rows + 1) + row
			var across: Vector3 = ring[mini(k + 1, count - 1) * (rows + 1) + row] - ring[maxi(k - 1, 0) * (rows + 1) + row]
			var outward: Vector3 = ring[k * (rows + 1) + mini(row + 1, rows)] - ring[k * (rows + 1) + maxi(row - 1, 0)]
			var normal: Vector3 = across.cross(outward).normalized()
			if normal.dot(out3) < 0.0:
				normal = -normal
			points.append(ring[at])
			normals.append((normal + out3 * 0.5).normalized() if normal.length_squared() > 0.5 else out3)
			colours.append(encoded(rock, lerpf(0.52, 0.84, smoothstep(0.0, 0.7, float(row) / rows))))
	for k: int in range(count - 1):
		for row: int in range(rows):
			var a: int = start + k * (rows + 1) + row
			var b: int = start + (k + 1) * (rows + 1) + row
			quad_facing(points, indices, a, b, b + 1, a + 1, out3)

## Two triangles of the quad a b c d, turned to be seen from the side `toward` points to: Godot draws a face
## whose corners run clockwise as seen as its front.
static func quad_facing(points: PackedVector3Array, indices: PackedInt32Array, a: int, b: int, c: int, d: int, toward: Vector3) -> void:
	var cross: Vector3 = (points[b] - points[a]).cross(points[c] - points[a])
	if cross.dot(toward) > 0.0:
		indices.append_array(PackedInt32Array([a, c, b, a, d, c]))
	else:
		indices.append_array(PackedInt32Array([a, b, c, a, c, d]))

## The dark behind each mouth's opening: a sheet across the cleft just in front of the kit's rock with a hole
## in it and behind the face (mouth_face()), as wide as the kit's rock and as tall, so that the opening shows
## only darkness and nothing of the arch. Null where the rock has no mouth.
static func veil(field: Field) -> ArrayMesh:
	if field.mouths.is_empty():
		return null
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for mouth: Dictionary in field.mouths:
		var middle: Vector2 = mouth["middle"]
		var out: Vector2 = mouth["normal"]
		var along: Vector2 = mouth["along"]
		var plane: Vector2 = middle + out * VEIL_OUT
		# Down under the ground in front of the mouth, where that stands lower than the cave's floor.
		field.sample(middle + out * FACE_OUT)
		var foot: float = minf(-0.4, field.g - 0.5)
		var start: int = points.size()
		for corner: Vector2 in [Vector2(-VEIL_HALF, foot), Vector2(VEIL_HALF, foot), Vector2(VEIL_HALF, VEIL_TOP), Vector2(-VEIL_HALF, VEIL_TOP)]:
			var at: Vector2 = plane + along * corner.x
			points.append(Vector3(at.x, corner.y, at.y))
			# In the opening's own units, across from its middle and up from the floor (OpeningDark.arch()).
			uvs.append(corner)
		indices.append_array(PackedInt32Array([start, start + 1, start + 2, start, start + 2, start + 3]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh

## The pieces on the rock, as [piece, Transform3D, stone]: by its look, on its crown and its slopes; boulders
## along the toe of a flank where a room stands beyond, in place of a wall; a few stones at the foot of a free
## flank; and the rocks round each mouth's hole (mouth_rocks()).
static func dress(field: Field, style: String, seed: int, points: PackedVector3Array, above: PackedFloat32Array,
		normals: PackedVector3Array, depths: PackedFloat32Array, floored: PackedByteArray, columns: int, rows: int) -> Array[Array]:
	var placed: Array[Array] = []
	if not NatureKit.available():
		return placed
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var crown: Array[Vector3] = []
	var slope: Array[Vector3] = []
	var foot: Array[Vector3] = []
	var grid: int = (columns + 1) * (rows + 1)
	var top: float = -INF
	for index: int in range(grid):
		top = maxf(top, points[index].y)
	for index: int in range(grid):
		var at: Vector3 = points[index]
		var i: int = index % (columns + 1)
		var j: int = index / (columns + 1)
		if i < 2 or j < 2 or i > columns - 2 or j > rows - 2:
			continue
		if field.by_mouth(Vector2(at.x, at.z), 3.5):
			continue
		if at.y > top - 1.8:
			crown.append(at)
		elif at.y > EDGE and normals[index].y > 0.6:
			slope.append(at)
		elif above[index] > 0.5 and above[index] < 1.6 and depths[index] > 1.0 and floored[index] == 0 and normals[index].y > 0.7:
			foot.append(at)
	# [piece, where, size]
	var wanted: Array[Array] = []
	match style:
		"crag":
			for n: int in range(rng.randi_range(5, 8)):
				wanted.append([["outcrop", "outcrop_b", "rock_c", "rock_f", "boulder"][rng.randi() % 5],
					"crown" if rng.randf() < 0.6 else "slope", rng.randf_range(2.4, 4.2)])
		"tor":
			# Heaps of broad boulders, an outcrop here and there: stacked, not standing on end.
			for n: int in range(rng.randi_range(9, 13)):
				wanted.append([["boulder", "rock_f", "boulder", "rock_c", "outcrop"][rng.randi() % 5],
					"crown" if rng.randf() < 0.6 else "slope", rng.randf_range(2.6, 4.8)])
		_:
			for n: int in range(rng.randi_range(4, 6)):
				wanted.append([["grass_large", "fern", "bush_small"][rng.randi() % 3], "crown" if rng.randf() < 0.6 else "slope",
					rng.randf_range(0.8, 1.2)])
			for n: int in range(rng.randi_range(2, 3)):
				wanted.append([["rock_c", "rock_f", "boulder", "outcrop_b"][rng.randi() % 4], "crown" if rng.randf() < 0.5 else "slope",
					rng.randf_range(1.4, 2.6)])
	for n: int in range(rng.randi_range(2, 4)):
		wanted.append([["boulder", "rock", "rock_f", "rock_small", "rock_c"][rng.randi() % 5], "foot", rng.randf_range(0.9, 2.0)])
	for entry: Array in wanted:
		var pool: Array[Vector3] = crown
		match str(entry[1]):
			"slope":
				pool = slope
			"foot":
				pool = foot
		if pool.is_empty() and str(entry[1]) in ["crown", "slope"]:
			pool = crown if not crown.is_empty() else slope
		if pool.is_empty():
			continue
		var piece: String = entry[0]
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			continue
		var at: Vector3 = pool[rng.randi() % pool.size()]
		var stone: bool = not piece in ["grass_large", "fern", "bush_small", "grass"]
		var size: float = float(entry[2])
		var grown: float = size / NatureKit.width_of(piece)
		var scale := Vector3(grown, grown * (rng.randf_range(0.75, 1.1) if stone else 1.0), grown * rng.randf_range(0.8, 1.2))
		var turn := Vector3(rng.randf_range(-0.15, 0.15) if stone else 0.0, rng.randf_range(0.0, TAU),
			rng.randf_range(-0.15, 0.15) if stone else 0.0)
		# Bedded in the rock rather than set on it, a tor's stones less deeply: they stand on it.
		var spot: Vector3 = at + Vector3.DOWN * (size * ((0.14 if style == "tor" else 0.3) if stone else 0.05))
		placed.append([piece, Transform3D(Basis.from_euler(turn) * Basis.from_scale(scale), spot), stone])
	placed.append_array(toe_rocks(field, rng))
	for mouth: Dictionary in field.mouths:
		placed.append_array(mouth_rocks(field, mouth, rng))
	return placed

## Boulders along the toe of each flank where a room stands beyond, a few to a room's side, bedded in the
## foot of the flank on that room's floor: the face comes down into a spill of rock rather than meeting the
## floor along a line, and nothing of it reads as a wall. None in front of a mouth.
static func toe_rocks(field: Field, rng: RandomNumberGenerator) -> Array[Array]:
	var placed: Array[Array] = []
	for segment: Dictionary in field.close_edges:
		var from: Vector2 = segment["from"]
		var to: Vector2 = segment["to"]
		var normal: Vector2 = segment["normal"]
		var along: float = rng.randf_range(0.3, 2.0)
		while along < Grid.SIZE - 0.3:
			var piece: String = ["boulder", "rock_f", "boulder", "rock_c", "rock"][rng.randi() % 5]
			var size: float = rng.randf_range(1.8, 3.4)
			var on: Vector2 = from.lerp(to, along / Grid.SIZE)
			along += rng.randf_range(2.6, 4.4)
			# At the toe where the face comes down to the floor there, wherever it wanders to.
			var out: float = CLOSE_REACH * 0.7
			for step: int in range(12):
				field.sample(on + normal * (0.6 + step * 0.35))
				if field.h - field.g < 1.1:
					out = 0.6 + step * 0.35
					break
			var at: Vector2 = on + normal * (out + rng.randf_range(-0.2, 0.5))
			if field.by_mouth(at, 1.2):
				continue
			var mesh: Mesh = NatureMeshes.mesh(piece)
			if mesh == null:
				continue
			field.sample(at)
			var grown: float = size / NatureKit.width_of(piece)
			var scale := Vector3(grown, grown * rng.randf_range(0.7, 1.05), grown * rng.randf_range(0.8, 1.2))
			var turn := Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf_range(0.0, TAU), rng.randf_range(-0.2, 0.2)))
			placed.append([piece, Transform3D(turn * Basis.from_scale(scale), Vector3(at.x, field.g - size * 0.18, at.y)), true])
	return placed

## A few stones fallen at the foot of a mouth's face, each side unlike the other so that nothing about the way
## in is a doorway: on one side a broad rock against the face beside the opening and a boulder further out, on
## the other a small stone at the opening's foot and a rock along the cleft's side.
static func mouth_rocks(field: Field, mouth: Dictionary, rng: RandomNumberGenerator) -> Array[Array]:
	var placed: Array[Array] = []
	var middle: Vector2 = mouth["middle"]
	var out: Vector2 = mouth["normal"]
	var along: Vector2 = mouth["along"]
	# The pieces' own frame, right-handed: their broad side along the mouth's edge, their front out of it.
	var facing := Basis(Vector3(out.y, 0.0, -out.x), Vector3.UP, Vector3(out.x, 0.0, out.y))
	var hand: float = -1.0 if rng.randf() < 0.5 else 1.0
	# [piece, width, height, depth, out, inner edge across from the opening's middle]
	var parts: Array[Array] = [
		["rock_f", 2.2, 1.7, 1.9, FACE_OUT + 0.9, (OPENING_HALF + 0.1) * hand],
		["boulder", 1.9, 1.5, 1.7, FACE_OUT + 2.6, (OPENING_HALF + 1.2) * hand],
		["rock_c", 0.8, 0.5, 0.8, FACE_OUT + 0.5, -(OPENING_HALF - 0.35) * hand],
		["rock", 1.6, 1.1, 1.4, FACE_OUT + 3.4 + rng.randf_range(0.0, 0.8), -(OPENING_HALF + 1.6) * hand],
	]
	for part: Array in parts:
		var piece: String = part[0]
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			continue
		var wide: float = float(part[1]) * rng.randf_range(0.9, 1.1)
		var tall: float = float(part[2]) * rng.randf_range(0.9, 1.1)
		var inner: float = float(part[5])
		var spot: Vector2 = middle + out * float(part[4]) + along * (inner + signf(inner) * wide * 0.5)
		field.sample(spot)
		var scale := Vector3(wide / NatureKit.width_of(piece), tall / NatureKit.height_of(piece), float(part[3]) / NatureKit.depth_of(piece))
		var turn := Basis(Vector3.UP, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12))
		placed.append([piece, Transform3D(facing * turn * Basis.from_scale(scale), Vector3(spot.x, field.g - tall * 0.15, spot.y)), true])
	# Outcrops breaking out of the hill's brow either side of the cleft, up on the rock rather than standing on
	# the ground beside the opening, where they stood as the jambs of a door: a big one on one side and a smaller
	# one further off on the other.
	for side: float in [hand, -hand]:
		var piece: String = "outcrop" if side == hand else "outcrop_b"
		var crag: Mesh = NatureMeshes.mesh(piece)
		if crag == null:
			continue
		var big: bool = side == hand
		var on: Vector2 = middle + along * side * (FACE_HALF + (1.2 if big else 2.6)) - out * rng.randf_range(0.6, 1.4)
		field.sample(on)
		var tall: float = rng.randf_range(2.6, 3.4) if big else rng.randf_range(1.8, 2.4)
		var wide: float = tall * rng.randf_range(0.8, 1.0)
		var scale := Vector3(wide / NatureKit.width_of(piece), tall / NatureKit.height_of(piece), wide * 0.8 / NatureKit.depth_of(piece))
		placed.append([piece, Transform3D(facing * Basis(Vector3.UP, rng.randf_range(-0.6, 0.6)) * Basis(Vector3.BACK, side * 0.12)
			* Basis.from_scale(scale), Vector3(on.x, field.h - tall * 0.3, on.y)), true])
	# A broad stone bedded in the rock over the face, off to the side the opening leans from, breaking its line.
	var stone: Mesh = NatureMeshes.mesh("rock_f")
	if stone != null:
		var on: Vector2 = middle + out * (FACE_OUT * 0.45) + along * (-1.3 * hand)
		field.carving = false
		field.sample(on)
		field.carving = true
		var scale := Vector3(2.4 / NatureKit.width_of("rock_f"), 1.3 / NatureKit.height_of("rock_f"), 1.9 / NatureKit.depth_of("rock_f"))
		placed.append(["rock_f", Transform3D(facing * Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)) * Basis.from_scale(scale),
			Vector3(on.x, maxf(field.h, BROW_TOP) - 0.45, on.y)), true])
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
