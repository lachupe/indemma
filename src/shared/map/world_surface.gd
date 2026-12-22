extends RefCounted

# The world surface baked by tools/world_bake.py (docs/current/ground-and-ways.md, "The land on screen"): Arda laid under MUME's
# rooms, bent to MMapper's own cells. Heights over a box around the rooms, two texels a cell, in
# world units above the sea; the ground's colour, and what the land is -- forest, marsh, water,
# roads -- at two texels a cell too. The land and the sea between
# and around the rooms are drawn from it (WorldTerrain), and the distant map's tiles and the
# horizon stand on its heights (shaders/world_surface.gdshaderinc).
#
# Loaded on the map loader's thread: the images are made there, and the textures on the main
# thread by textures(). Nothing here touches the scene. Without the files the surface is simply
# not loaded, and everything drawn from it stays as it was before it existed.

const SCHEMA: int = 1
## The fine grid's points to a cell, across and down (SPEC section 1).
const FINE_PER_CELL: int = 8
const DEFAULT_HEIGHT_FINE: String = "height_fine.bin"
const DEFAULT_SURFACE_MASK: String = "surface_mask.bin"
const DEFAULT_WATER_DOC: String = "water.json"
const DEFAULT_WATER_RUNS: String = "water.bin"
const DEFAULT_WATER_SHEET: String = "water_sheet.bin"
const DEFAULT_FACES: String = "faces.bin"
const DEFAULT_COVER: String = "cover.bin"
const DEFAULT_CUTS: String = "cuts.bin"
const WORLD_FILE_SLOTS: Array = [
	["height", "file", ""],
	["ground", "file", ""],
	["classes", "file", ""],
	["height_fine", "file", DEFAULT_HEIGHT_FINE],
	["land_cells", "file", LandCellFacts.FILE],
]
const SURFACE_FILE_SLOTS: Array = [
	["mask", "file", DEFAULT_SURFACE_MASK],
	["water", "file", DEFAULT_WATER_DOC],
	["water", "runs", DEFAULT_WATER_RUNS],
	["water_sheet", "file", DEFAULT_WATER_SHEET],
	["faces", "file", DEFAULT_FACES],
	["cover", "file", DEFAULT_COVER],
	["cuts", "file", DEFAULT_CUTS],
]

static func _slot_default(slots: Array, section: String, key: String = "file") -> String:
	for row: Variant in slots:
		if str(row[0]) == section and str(row[1]) == key:
			return str(row[2])
	return ""

static func _spec_file(spec: Variant, key: String = "file", fallback: String = "") -> String:
	if not spec is Dictionary:
		return ""
	return str((spec as Dictionary).get(key, fallback))

static func _section_file(container: Dictionary, slots: Array, section: String, key: String = "file") -> String:
	return _spec_file(container.get(section), key, _slot_default(slots, section, key))

var loaded: bool = false
var error: String = ""
## The one folder every file of this surface was read from (BakeFolder: a bake is one folder): world.json's.
var bake_dir: String = ""
## The heights.json the floors were read from (BakeFolder.heights_path(bake_dir)), "" before load_fine(); the story's own
## (HeightStory.read()) is the same file.
var heights_path: String = ""
## world.json as read: what was baked, from what, and how well it fits.
var info: Dictionary = {}
## The box, in MMapper cells, inclusive.
var west: int = 0
var east: int = 0
var south: int = 0
var north: int = 0
## Cells across and down.
var width: int = 0
var height: int = 0
## Height texels to a cell, across and down.
var texels: int = 1
## The heights as drawn: the baked ones (`baked`): the grid is the drawn land (SPEC section 2), no floor is stamped into
## them. What the land's shader, LandHeight and the probes read.
var heights: Image
## The heights as baked (height.bin), which the layout stands its rooms on (height_at()); null on a surface made up
## in a test, which sets `heights` alone.
var baked: Image
## Counts the times show_classes() handed the shaders a new image of the classes.
var shown_version: int = 0
## ground.bin's picture (the bake's ground colour), read only with `preview_ground` set before load_file(); null otherwise.
var ground: Image
var preview_ground: bool = false
## The fine grid (data/world/height_fine.bin, docs/tasks/archive/height-field/SPEC.md section 1): FINE_PER_CELL points a cell,
## float16, the one height every reader reads. load_file() refuses a bake without it.
var fine: Image
## world.json's "height_fine" as read, and heights.json's "rooms" ({id: {"floor", "sides", "storey", ...}}) beside it.
var fine_info: Dictionary = {}
var room_heights: Dictionary = {}
var space_heights: Dictionary = {}
## heights.json's "fixed" ({id: {"floor", "kind"}}: the floors of rooms the grid does not hold, a bridge's deck). A room of water has one
## level, its reach's (water_level_of()); heights.json has no second `water`.
var room_fixed: Dictionary = {}
## Why the fine grid is not loaded when world.json names one, "" otherwise or when it does not name one.
var fine_error: String = ""
## The ownership (R2, design/render.md section 1): which cells' ground is the solved surface, one byte a cell of the box
## (1 owned), north to south; empty where nothing is owned. `owned_source` says where it came from: "data" (world.json's
## `surface.mask`, the bake's own) or "off" (none: a bake with no mask). `surface_info` is world.json's
## `surface` as read, `plates` surface.json's plates ({room id: {"f", "c", "rim", "tilt", ...}}, see RoomGround), empty without.
var owned: PackedByteArray = PackedByteArray()
var owned_source: String = "off"
var owned_cells: int = 0
var surface_info: Dictionary = {}
var plates: Dictionary = {}
## The special places' gems the bake drew (FEAT.287, surface.json `sockets`, bake/sockets/socket_bed.py and socket_fit.py): every row with `drawn`
## true ({"id", "gem", "piece", "centre" [x, y] cells, "turn" degrees counter clockwise, "level" its bed, "base", "sink", "floor", "rooms"
## {id: place}, "floors" {id: floor}}), and by each of its rooms (socket_of()). A row the fit check failed is not here: it is not drawn.
var sockets: Array[Dictionary] = []
var _socket_rooms: Dictionary[String, Dictionary] = {}
## The rows of the gems that FAILED the fit check and keep the place's old drawing (`fallback` "old", the bake's one switch:
## bake/sockets/socket_fit.py FAILED_KEEPS_OLD), by each of their rooms (failed_socket_of(): GemStand stands the model as the old hand line did).
var _failed_rooms: Dictionary[String, Dictionary] = {}
## Room id -> the models on its own floor (`sockets.floor`, floor_gems_of()).
var _floor_rooms: Dictionary = {}
var side_banks: WorldRows = null
## The cliffs of the solved surface (world.json `surface.cuts`, cuts.bin): R8, one byte a fine point, bit 0 a cut to the east, bit 1
## to the south; null where the bake wrote none or it does not fit the fine grid. GroundHeight splits the quads they cross.
var cuts: Image = null
## The hand's massifs as the bake drew them (massifs.json beside world.json, tools/massifs.py, FEAT.71): room id -> its massif's
## style ("sheer", "stepped", "spires"). Their land is plateaus parted by cut faces; the drawers leave their boulders off. Empty
## where the bake drew none.
var massif_rooms: Dictionary[String, String] = {}
## What the land is: forest in red, marsh in green, water in blue (the sea and lakes 1, rivers
## about 0.78), roads in alpha.
var classes: Image
## The classes as drawn: `classes` until WorldTerrain shows the land of its layout with the footprints of the miniatures
## standing on it laid with their own ground (show_classes(), SettledLand.drawn_classes()). What the land's shader and LandHeight
## read; class_at() and the layout keep the baked `classes`.
var shown_classes: Image
var height_texture: ImageTexture
var ground_texture: ImageTexture
var classes_texture: ImageTexture
## The sea apart from the lakes (FEAT.54, tools/sea_mask.py's sea_mask.bin beside world.json): 255 on the sea's water,
## 0 on lakes and land, a texel each of the classes'; null where the file is missing or does not match them (the shader
## then takes all the water for the sea, as before).
var sea_mask: Image
var sea_mask_texture: ImageTexture
## The faces' families (world.json `surface.faces`, faces.bin, FEAT.91 packages 6 and 8, bake/planes/face_kinds.py): RG8, two texels a
## cell, R the share of soft faces among a texel's faces, G its family and variant (32 * family + 8 * variant + 4, + 1 on an abrupt face; families
## clay, sandstone, ice, cut bank, chalk), read texel by texel by the shader (face_kind_at()); nearest, never filtered.
## Only the texture is kept (6.6 MB on the GPU): the image is dropped once handed over (textures()). Null for a bake without.
var faces_texture: ImageTexture
var _faces: Image = null
var cover_cells: Array[Image] = []
## Whether sea_mask.json was made from this classes.bin (its classes_sha256); false when it was not, or is missing.
var sea_mask_current: bool = false
var land_cells: LandCellFacts = null
## How long the files took to read, for the notes and the tests.
var load_ms: int = 0
## Whether faces.bin was read (the image until textures() hands it to the GPU, then the texture).
func has_faces() -> bool:
	return _faces != null or faces_texture != null

## Why an optional file world.json names could not be used (faces.bin, cuts.bin, the sea mask, the fine grid's size), one line each;
## the surface loads without it. Empty where every file read.
var notes: Array[String] = []

## Reads world.json (BakeFolder.folder()'s when `path` is "") and every file it names, all from its folder. False, with `error`
## set, if anything is missing or does not match.
func load_file(path: String = "") -> bool:
	var started: int = Time.get_ticks_msec()
	loaded = false
	notes = []
	if path.is_empty():
		path = BakeFolder.world_path()
	if not WorldPack.exists(path):
		error = "No world surface at %s (tools/world_bake.py makes it)" % path
		return false
	var parsed: Variant = BakeFolder.read_world(path)
	if not parsed is Dictionary or int(parsed.get("schema", 0)) != SCHEMA:
		error = "%s is not a world surface of schema %d" % [path, SCHEMA]
		return false
	info = parsed
	var box: Dictionary = info.get("box", {})
	west = int(box.get("west", 0))
	east = int(box.get("east", -1))
	south = int(box.get("south", 0))
	north = int(box.get("north", -1))
	width = east - west + 1
	height = north - south + 1
	var folder: String = path.get_base_dir()
	bake_dir = folder
	var spec: Dictionary = info.get("height", {})
	texels = maxi(int(spec.get("texels_per_room", 1)), 1)
	if width <= 0 or height <= 0 or int(spec.get("width", 0)) != width * texels or int(spec.get("height", 0)) != height * texels:
		error = "%s: the height image does not cover the box" % path
		return false
	var height_bytes: PackedByteArray = inflate(folder.path_join(_section_file(info, WORLD_FILE_SLOTS, "height")), width * texels * height * texels * 2)
	if height_bytes.is_empty():
		return false
	baked = Image.create_from_data(width * texels, height * texels, false, Image.FORMAT_RH, height_bytes)
	heights = baked
	# ground.bin is a picture for people (world.json readers ["preview"]); no shader samples it, so the game neither requires nor decodes it.
	ground = null
	if preview_ground:
		var ground_read: Dictionary = BakedFile.read(folder, info.get("ground", {}), BakedFile.RGB8, _slot_default(WORLD_FILE_SLOTS, "ground"))
		if ground_read["image"] == null:
			note(str(ground_read["reason"]))
		else:
			ground = ground_read["image"]
			ground.generate_mipmaps()
	var class_spec: Dictionary = info.get("classes", {})
	if not class_spec.is_empty():
		var class_width: int = int(class_spec.get("width", 0))
		var class_height: int = int(class_spec.get("height", 0))
		var class_path: String = folder.path_join(_section_file(info, WORLD_FILE_SLOTS, "classes"))
		var class_bytes: PackedByteArray = inflate(class_path, class_width * class_height * 4)
		if class_bytes.is_empty():
			return false
		classes = Image.create_from_data(class_width, class_height, false, Image.FORMAT_RGBA8, class_bytes)
		classes.generate_mipmaps()
		load_sea_mask(folder, class_path, class_width, class_height)
	# The bake's land is the fine grid with the land's own detail in it (BAKE.15): a folder without them is refused, as a schema
	# mismatch is, never read as the coarse heights with noise of the client's own.
	if not detail_baked():
		error = "%s: height.detail_baked is not set (a bake from before the height field; tools/world_bake.py makes it)" % path
		return false
	if not load_fine(folder):
		error = "%s: no fine grid (%s)" % [path, fine_error if not fine_error.is_empty() else "world.json names no height_fine"]
		return false
	load_ownership(folder)
	if not load_land_cells(folder):
		return false
	if not load_side_banks(folder):
		return false
	load_water(folder)
	load_ms = Time.get_ticks_msec() - started
	loaded = true
	return true

## The ownership (owned, owned_source): world.json's `surface.mask`, "data"; none
## ("off") only for a bake with no mask. Cells outside the box are never owned. One ground (2026-10-17, part D): there is
## no switch back to the old pieces.
func load_ownership(folder: String) -> void:
	owned = PackedByteArray()
	owned_source = "off"
	owned_cells = 0
	plates = {}
	sockets.clear()
	_socket_rooms.clear()
	_failed_rooms.clear()
	cuts = null
	massif_rooms = {}
	surface_info = info.get("surface", {}) if info.get("surface") is Dictionary else {}
	if width <= 0 or height <= 0:
		return
	var cells: int = width * height
	owned.resize(cells)
	var mask: Variant = surface_info.get("mask")
	if mask is Dictionary and int((mask as Dictionary).get("width", 0)) == width and int((mask as Dictionary).get("height", 0)) == height:
		var bytes: PackedByteArray = inflate(folder.path_join(_section_file(surface_info, SURFACE_FILE_SLOTS, "mask")), (cells + 7) / 8)
		if not bytes.is_empty():
			for index: int in range(cells):
				if (bytes[index >> 3] >> (index & 7)) & 1 == 1:
					owned[index] = 1
			owned_source = "data"
	if owned_source != "data":
		push_error("WorldSurface: %s has no usable surface mask (a world baked before the surface bake): rebake it; nothing is owned" % folder)
		owned = PackedByteArray()
		return
	for value: int in owned:
		owned_cells += value
	if owned_cells == 0:
		owned = PackedByteArray()
		owned_source = "off"
		return
	load_cuts(folder)
	load_massifs(folder)
	load_faces(folder)
	load_cover(folder)
	# The plates the bake wrote (surface.json), for the slots to be clipped to (RoomGround).
	var document: String = str(surface_info.get("document", ""))
	if not document.is_empty() and WorldPack.exists(folder.path_join(document)):
		var parsed: Variant = WorldPack.read(folder.path_join(document))
		if parsed is Dictionary and (parsed as Dictionary).get("plates") is Dictionary:
			plates = (parsed as Dictionary)["plates"]
		if parsed is Dictionary:
			read_sockets((parsed as Dictionary).get("sockets"))

## Takes surface.json's `sockets` ({"list": [row]}): the rows drawn (sockets), by room (socket_of()).
func read_sockets(document: Variant) -> void:
	sockets.clear()
	_socket_rooms.clear()
	_failed_rooms.clear()
	_floor_rooms.clear()
	if not document is Dictionary or not (document as Dictionary).get("list") is Array:
		return
	for row: Variant in (document as Dictionary)["list"]:
		if not row is Dictionary:
			continue
		if not bool((row as Dictionary).get("laid", false)) or not bool((row as Dictionary).get("drawn", false)):
			if str((row as Dictionary).get("fallback", "")) == "old":
				for id: Variant in ((row as Dictionary).get("rooms", {}) as Dictionary):
					_failed_rooms[str(id)] = row as Dictionary
			continue
		sockets.append(row as Dictionary)
		for id: Variant in ((row as Dictionary).get("rooms", {}) as Dictionary):
			_socket_rooms[str(id)] = row as Dictionary
	for row: Variant in (document as Dictionary).get("floor", []):
		if row is Dictionary and bool((row as Dictionary).get("drawn", false)):
			for id: Variant in ((row as Dictionary).get("rooms", {}) as Dictionary):
				if not _floor_rooms.has(str(id)):
					_floor_rooms[str(id)] = []
				(_floor_rooms[str(id)] as Array).append(row)

## Whether a model on room `id`'s own floor is itself the room's way `direction` (the row's `is_way`, bake/sockets/socket_bed.py floor_row()): the
## tower is the way up, so no ladder or stair is drawn beside it, only the arrow (the user, 2026-11-23).
func floor_gem_is_way(id: String, direction: String) -> bool:
	for row: Variant in floor_gems_of(id):
		if str((row as Dictionary).get("is_way", "")) == direction:
			return true
	return false

## The models standing on room `id`'s own floor (surface.json `sockets.floor`, bake/sockets/socket_bed.py floor_row(): no bed), [] for none.
func floor_gems_of(id: String) -> Array:
	return _floor_rooms.get(id, [])

## The drawn gem room `id` has a place on ({} for none).
func socket_of(id: String) -> Dictionary:
	return _socket_rooms.get(id, {})

## The failed gem room `id` has a place on that keeps the place's old drawing ({} for none, or a drawn one).
func failed_socket_of(id: String) -> Dictionary:
	return _failed_rooms.get(id, {})

## The drawn gem that is local space `space`'s outside (its row's `space` or one of its `also`: an instance front, a miniature; one model may
## be the outside of two places, Fornost's town and its Old Castle), {} for none.
func socket_of_space(space: String) -> Dictionary:
	for row: Dictionary in sockets:
		if str(row.get("space", "")) == space or space in (row.get("also", []) as Array):
			return row
	return {}

## The floor of a room ATOP a drawn gem (its `floors`: the bed and the gem's floor over its sunk base, the bake's); NAN for any other room.
func atop_floor(id: String) -> float:
	var row: Dictionary = socket_of(id)
	if row.is_empty() or str((row.get("rooms", {}) as Dictionary).get(id, "")) != "atop" or not (row.get("floors", {}) as Dictionary).has(id):
		return NAN
	return float(row["floors"][id])

## The water of the solved surface (tools/water_bake.py, the user's rule of 2026-10-18: water held in the room's middle, joined to a
## neighbour only where that one is water, a short shore elsewhere): world.json `surface.water` names water.json (the reaches, the
## steps, which reach each room of water is) and water.bin (deflated int32 runs [row, first column, length, reach] of the fine grid's
## points: the mask). Empty where the bake wrote none.
##   water_levels   the level of each reach by its id (index 0 unused)
##   water_rooms    room id -> reach id
##   water_waded    room id -> true for the rooms of water the game wades, not swims (water.json `waded`: MapTerrain.waded(), their bed
##                  carved at wading depth by the bake): their figures stand on the bed (DrawnGround.swum_level())
##   water_steps    water.json's steps
##   water_marsh    by reach id: 1 where the reach is a marsh's (water.json `marsh`: most of its rooms a marsh's by their words,
##                  bake/water/marsh.py), drawn shallow and green (FEAT.93)
##   water_sea      by reach id: 1 where the reach is the sea's water (water.json `sea`: at the sea's level, water_bake.sea_reaches(),
##                  FIX.271), drawn as the sea (GroundKinds.SEA_COLOUR, its calm waves), not as a lake
##   water_chunks   Vector2i(column / WATER_CHUNK, row / WATER_CHUNK) -> the runs in that chunk, 4 ints each [row, first, length, reach],
##                  cut at the chunk's columns
var water_levels: PackedFloat32Array = PackedFloat32Array()
var water_flows: PackedVector2Array = PackedVector2Array()
var water_marsh: PackedByteArray = PackedByteArray()
var water_sea: PackedByteArray = PackedByteArray()
var water_rooms: Dictionary = {}
var water_waded: Dictionary = {}
## water.json's "decks" ({room: the deck's top}): the planks of a dock or pier beside its water, or of a pier that is a room of water, which
## the bake stands over that water (bake/water/water_bake.py DOCK_OVER, pier_decks()); the land under them is the shore and the bed (FIX.481). The room's floor (GroundHeight.baked_floor()).
var water_decks: Dictionary = {}
var water_steps: Array = []
var water_chunks: Dictionary = {}
const WATER_CHUNK: int = 64
func load_water(folder: String) -> void:
	water_levels = PackedFloat32Array()
	water_flows = PackedVector2Array()
	water_marsh = PackedByteArray()
	water_sea = PackedByteArray()
	water_rooms = {}
	water_waded = {}
	water_decks = {}
	water_steps = []
	water_chunks = {}
	water_falls = []
	_reach_dense = {}
	_sheet_dense = {}
	_sheet_group = PackedInt32Array()
	_sheet_parted = {}
	var spec: Variant = surface_info.get("water")
	if not spec is Dictionary:
		return
	var doc_path: String = folder.path_join(_section_file(surface_info, SURFACE_FILE_SLOTS, "water", "file"))
	if not WorldPack.exists(doc_path):
		return
	var parsed: Variant = WorldPack.read(doc_path)
	if not parsed is Dictionary:
		return
	var doc: Dictionary = parsed
	var reaches: Array = doc.get("reaches", [])
	water_levels.resize(reaches.size() + 1)
	water_flows.resize(reaches.size() + 1)
	water_marsh.resize(reaches.size() + 1)
	water_sea.resize(reaches.size() + 1)
	for reach: Variant in reaches:
		var id: int = int((reach as Dictionary).get("id", 0))
		if id <= 0 or id > reaches.size():
			continue
		water_levels[id] = float((reach as Dictionary).get("level", 0.0))
		var flow: Array = (reach as Dictionary).get("flow", [0.0, 0.0])
		water_flows[id] = Vector2(float(flow[0]), float(flow[1]))
		water_marsh[id] = 1 if bool((reach as Dictionary).get("marsh", false)) else 0
		water_sea[id] = 1 if bool((reach as Dictionary).get("sea", false)) else 0
	for room: Variant in (doc.get("rooms", {}) as Dictionary):
		water_rooms[str(room)] = int(doc["rooms"][room])
	for room: Variant in (doc.get("waded", []) as Array):
		water_waded[str(room)] = true
	for room: Variant in (doc.get("decks", {}) as Dictionary):
		water_decks[str(room)] = float(doc["decks"][room])
	water_steps = doc.get("steps", [])
	water_falls = doc.get("falls", [])
	_sheet_group = WaterSheet.groups(reaches.size(), water_steps)
	_sheet_parted = WaterSheet.apart(water_steps)
	var count: int = int((spec as Dictionary).get("runs_count", 0))
	var bytes: PackedByteArray = inflate(folder.path_join(_section_file(surface_info, SURFACE_FILE_SLOTS, "water", "runs")), count * 16) if count > 0 else PackedByteArray()
	if bytes.is_empty():
		return
	var runs: PackedInt32Array = bytes.to_int32_array()
	for k: int in range(0, runs.size(), 4):
		var row: int = runs[k]
		var first: int = runs[k + 1]
		var last: int = first + runs[k + 2]
		while first < last:
			var chunk_end: int = (first / WATER_CHUNK + 1) * WATER_CHUNK
			var end: int = mini(last, chunk_end)
			var key := Vector2i(first / WATER_CHUNK, row / WATER_CHUNK)
			var list: PackedInt32Array = water_chunks.get(key, PackedInt32Array())
			list.append_array(PackedInt32Array([row, first, end - first, runs[k + 3]]))
			water_chunks[key] = list
			first = end
	_fill_reach_dense()
	var sheet_spec: Variant = surface_info.get("water_sheet")
	if sheet_spec is Dictionary:
		load_water_sheet(folder, sheet_spec as Dictionary)
	else:
		note("world.json names no water_sheet.bin: the water is drawn flat at its reaches' levels (rebake the world)")

## The highest level of the water points (water.bin) in columns i0..i1 and rows j0..j1 of the fine grid (inclusive), NAN where none.
func water_level_in(i0: int, i1: int, j0: int, j1: int) -> float:
	var best: float = NAN
	for cy: int in range(floori(float(j0) / WATER_CHUNK), floori(float(j1) / WATER_CHUNK) + 1):
		for cx: int in range(floori(float(i0) / WATER_CHUNK), floori(float(i1) / WATER_CHUNK) + 1):
			var runs: PackedInt32Array = water_chunks.get(Vector2i(cx, cy), PackedInt32Array())
			for k: int in range(0, runs.size(), 4):
				if runs[k] < j0 or runs[k] > j1 or runs[k + 1] > i1 or runs[k + 1] + runs[k + 2] - 1 < i0:
					continue
				var reach: int = runs[k + 3]
				if reach > 0 and reach < water_levels.size() and (is_nan(best) or water_levels[reach] > best):
					best = water_levels[reach]
	return best

## The level of a room of water's reach (water.json), NAN where it is not one.
func water_level_of(id: String) -> float:
	var reach: int = int(water_rooms.get(id, 0))
	return water_levels[reach] if reach > 0 and reach < water_levels.size() else NAN

## The water's sheet at fine point (i, j) (fractional), between the four points round it of the reach `reach` and those its water runs
## into, from water_sheet.bin (the bake's one sheet, bake/water/water_verdict.py: it slopes down a river between its falls); NAN where none of
## them is. A figure in a room of water stands on it (DrawnGround.swum_level()), not on its reach's level, so it swims down a rapid
## where the water is drawn. Nothing is built or locked: the file is read once at load, so any thread may ask.
func water_sheet_at(i: float, j: float, reach: int) -> float:
	if _sheet_dense.is_empty() or reach <= 0 or reach >= water_levels.size():
		return NAN
	var i0: int = floori(i)
	var j0: int = floori(j)
	var fi: float = i - i0
	var fj: float = j - j0
	var total: float = 0.0
	var weight: float = 0.0
	for corner: Vector3 in [Vector3(0, 0, (1.0 - fi) * (1.0 - fj)), Vector3(1, 0, fi * (1.0 - fj)), Vector3(0, 1, (1.0 - fi) * fj), Vector3(1, 1, fi * fj)]:
		var pi: int = i0 + int(corner.x)
		var pj: int = j0 + int(corner.y)
		var label: int = reach_at(pi, pj)
		var value: float = sheet_height_at(pi, pj)
		if label > 0 and not is_nan(value) and WaterSheet.joined(reach, label, _sheet_group, _sheet_parted) and corner.z > 0.0:
			total += value * corner.z
			weight += corner.z
	# On the bank inside the room (a dry point: the banks of a flume may lie under the reach's level), the sheet at its nearest water
	# point of the reach, not the level over it (review of FIX.248: a figure there stood 6.7 over the water its neighbour swam in).
	if weight <= 0.0:
		var best: float = INF
		var ci: int = roundi(i)
		var cj: int = roundi(j)
		for dj: int in range(-WATER_NEAREST, WATER_NEAREST + 1):
			for di: int in range(-WATER_NEAREST, WATER_NEAREST + 1):
				var d2: float = float(di * di + dj * dj)
				if d2 >= best:
					continue
				var label: int = reach_at(ci + di, cj + dj)
				var value: float = sheet_height_at(ci + di, cj + dj)
				if label > 0 and not is_nan(value) and WaterSheet.joined(reach, label, _sheet_group, _sheet_parted):
					best = d2
					total = value
					weight = 1.0
	return total / weight if weight > 0.0 else NAN

## How far (fine points) water_sheet_at() looks for the reach's water from a point on its bank.
const WATER_NEAREST: int = 4
## water.json's `falls`: the curtains the bake hangs (a step that is a fall, its lip, foot, levels, way and width).
var water_falls: Array = []
var _sheet_group := PackedInt32Array()
var _sheet_parted: Dictionary = {}
## Chunk key -> WATER_CHUNK x WATER_CHUNK points: the reach of each (water.bin), and the sheet there (water_sheet.bin: the water's, and the
## dry points beside it), NAN where the file holds none.
var _reach_dense: Dictionary = {}
var _sheet_dense: Dictionary = {}

func _fill_reach_dense() -> void:
	for key: Variant in water_chunks:
		var runs: PackedInt32Array = water_chunks[key]
		var dense := PackedInt32Array()
		dense.resize(WATER_CHUNK * WATER_CHUNK)
		for k: int in range(0, runs.size(), 4):
			for i: int in range(runs[k + 1], runs[k + 1] + runs[k + 2]):
				dense[(runs[k] % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK] = runs[k + 3]
		_reach_dense[key] = dense

## Whether the world ships water_sheet.bin (a pack baked before water track S2 does not, and its water is drawn flat).
func has_water_sheet() -> bool:
	return not _sheet_dense.is_empty()

## The reach of fine point (i, j) (water.bin), 0 where dry.
func reach_at(i: int, j: int) -> int:
	var dense: PackedInt32Array = _reach_dense.get(Vector2i(floori(float(i) / WATER_CHUNK), floori(float(j) / WATER_CHUNK)), PackedInt32Array())
	return 0 if dense.is_empty() else dense[posmod(j, WATER_CHUNK) * WATER_CHUNK + posmod(i, WATER_CHUNK)]

## The water's sheet at fine point (i, j) (water_sheet.bin): at a water point its sheet, at a dry point beside the water the lowest sheet
## beside it; NAN elsewhere (and everywhere, where the world has no water_sheet.bin).
func sheet_height_at(i: int, j: int) -> float:
	var dense: PackedFloat32Array = _sheet_dense.get(Vector2i(floori(float(i) / WATER_CHUNK), floori(float(j) / WATER_CHUNK)), PackedFloat32Array())
	return NAN if dense.is_empty() else dense[posmod(j, WATER_CHUNK) * WATER_CHUNK + posmod(i, WATER_CHUNK)]

## water_sheet.bin (world.json `surface.water_sheet`): LandCodecs.SHEET_RUN_BYTES a run [row, first column, length, reach], then
## LandCodecs.SHEET_POINT_BYTES a point of float16 heights in run order, deflated.
func load_water_sheet(folder: String, spec: Dictionary) -> void:
	var run_count: int = int(spec.get("runs_count", 0))
	var points: int = int(spec.get("points", 0))
	if run_count <= 0:
		return
	var path: String = folder.path_join(_spec_file(spec, "file", _slot_default(SURFACE_FILE_SLOTS, "water_sheet")))
	var size: int = run_count * LandCodecs.SHEET_RUN_BYTES + points * LandCodecs.SHEET_POINT_BYTES
	var bytes: PackedByteArray = BakeFolder.inflate(path, size)
	if bytes.size() != size:
		note("%s does not inflate to the %d bytes world.json says: the water is drawn flat" % [path, size])
		return
	var at: int = run_count * LandCodecs.SHEET_RUN_BYTES
	for k: int in range(run_count):
		var row: int = bytes.decode_s32(k * LandCodecs.SHEET_RUN_BYTES)
		var first: int = bytes.decode_s32(k * LandCodecs.SHEET_RUN_BYTES + 4)
		var length: int = bytes.decode_s32(k * LandCodecs.SHEET_RUN_BYTES + 8)
		# Each stretch inside one chunk is written at once (a packed array in a Dictionary is copied on write: once a stretch, not a point).
		while length > 0:
			var key := Vector2i(first / WATER_CHUNK, row / WATER_CHUNK)
			var take: int = mini(length, (first / WATER_CHUNK + 1) * WATER_CHUNK - first)
			var dense: PackedFloat32Array = _sheet_dense.get(key, PackedFloat32Array())
			if dense.is_empty():
				dense.resize(WATER_CHUNK * WATER_CHUNK)
				dense.fill(NAN)
			var base: int = (row % WATER_CHUNK) * WATER_CHUNK + first % WATER_CHUNK
			for n: int in range(take):
				dense[base + n] = bytes.decode_half(at + n * LandCodecs.SHEET_POINT_BYTES)
			_sheet_dense[key] = dense
			at += take * LandCodecs.SHEET_POINT_BYTES
			first += take
			length -= take

## massifs.json as `massif_rooms` (its `rooms`: {room id: {"massif", "style"}}), where the bake wrote one.
## faces.bin as `_faces` (for textures()), where world.json names it.
func load_faces(folder: String) -> void:
	_faces = null
	faces_texture = null
	var spec: Variant = surface_info.get("faces")
	if not spec is Dictionary:
		return
	var read: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.RG8, _slot_default(SURFACE_FILE_SLOTS, "faces"))
	if read["image"] == null:
		note(str(read["reason"]))
		return
	_faces = read["image"]

func bind_faces(material: ShaderMaterial) -> void:
	material.set_shader_parameter("world_faces", faces_texture)
	material.set_shader_parameter("faces_on", faces_texture != null)

func load_cover(folder: String) -> void:
	cover_cells = []
	var spec: Variant = surface_info.get("cover")
	if not spec is Dictionary:
		return
	var read: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.RGBA8, _slot_default(SURFACE_FILE_SLOTS, "cover"))
	if read["image"] == null:
		note(str(read["reason"]))
		return
	var image: Image = read["image"]
	cover_cells = CoverCells.of(image, width, height)
	if cover_cells.is_empty():
		note(CoverCells.misfit(image, width, height))

func load_massifs(folder: String) -> void:
	var path: String = folder.path_join(BakeFolder.MASSIFS)
	if not WorldPack.exists(path):
		return
	var parsed: Variant = WorldPack.read(path)
	if not parsed is Dictionary or not (parsed as Dictionary).get("rooms") is Dictionary:
		return
	var rooms: Dictionary = (parsed as Dictionary)["rooms"]
	for room_id: Variant in rooms:
		var row: Variant = rooms[room_id]
		massif_rooms[str(room_id)] = str((row as Dictionary).get("style", "sheer")) if row is Dictionary else "sheer"

## cuts.bin as `cuts`, where world.json names it at the fine grid's size.
func load_cuts(folder: String) -> void:
	var spec: Variant = surface_info.get("cuts")
	# MUME_CUTS=off reads no cuts (the before of a look at the faces on the same bake)
	if not spec is Dictionary or fine == null or not BakeFolder.cuts_on():
		return
	var wide: int = int((spec as Dictionary).get("width", 0))
	var deep: int = int((spec as Dictionary).get("height", 0))
	if wide != fine.get_width() or deep != fine.get_height():
		note("cuts.bin is %d x %d, not the fine grid's %d x %d" % [wide, deep, fine.get_width(), fine.get_height()])
		return
	var read: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.R8, _slot_default(SURFACE_FILE_SLOTS, "cuts"))
	if read["image"] == null:
		note(str(read["reason"]))
		return
	cuts = read["image"]

## Whether the surface owns the ground of cell (x east, y north) of the world: see `owned`.
func owns(cell: Vector2i) -> bool:
	if owned.is_empty() or cell.x < west or cell.x > east or cell.y < south or cell.y > north:
		return false
	return owned[(north - cell.y) * width + (cell.x - west)] == 1

## The fine grid and heights.json, where world.json names a "height_fine" and the files are there and fit the box; else
## `fine` stays null (and `fine_error` says why a named grid was left), so the game reads height.bin as before.
## The ledges the bake planned on its own land and notched into the grid (data/world/ledges.json, tools/world_bake.py): "a|b" (the two
## rooms in order) -> the course, world units. The client draws these and plans no ledge of its own (GroundWays.between(),
## fix10 round 4: a ledge planned again at load stood on land notched for another course). `ledges_shipped` says the file was read.
var ledges: Dictionary = {}
var ledges_shipped: bool = false

func load_ledges(folder: String) -> void:
	ledges = {}
	ledges_shipped = false
	var path: String = folder.path_join(BakeFolder.LEDGES)
	if not WorldPack.exists(path):
		return
	var parsed: Variant = WorldPack.read(path)
	if not parsed is Dictionary or not (parsed as Dictionary).get("ledges") is Array:
		return
	for entry: Variant in (parsed as Dictionary)["ledges"]:
		if not entry is Dictionary:
			continue
		var rooms: Array = ((entry as Dictionary).get("rooms", []) as Array).duplicate()
		rooms.sort()
		var course := PackedVector3Array()
		for p: Variant in (entry as Dictionary).get("course", []):
			course.append(Vector3(float(p[0]), float(p[1]), float(p[2])))
		ledges["|".join(PackedStringArray(rooms))] = course
	ledges_shipped = true

func load_fine(folder: String) -> bool:
	load_ledges(folder)
	fine = null
	fine_info = {}
	room_heights = {}
	space_heights = {}
	room_fixed = {}
	fine_error = ""
	heights_path = ""
	var spec: Variant = info.get("height_fine", null)
	if not spec is Dictionary:
		return false
	var image: Image = read_fine(folder, spec)
	if image == null:
		return false
	fine = image
	fine_info = spec
	heights_path = BakeFolder.heights_path(folder)
	if WorldPack.exists(heights_path):
		var parsed: Variant = BakeFolder.heights_of(folder)
		if parsed is Dictionary and parsed.get("rooms") is Dictionary:
			room_heights = parsed["rooms"]
			room_fixed = parsed["fixed"] if parsed.get("fixed") is Dictionary else {}
			space_heights = parsed["spaces"] if parsed.get("spaces") is Dictionary else {}
	return true

## The fine grid of `spec` ("height_fine" of world.json) in `folder` as an Image (FORMAT_RH), or null with `fine_error`.
func read_fine(folder: String, spec: Dictionary) -> Image:
	var points: int = int(spec.get("points_per_cell", FINE_PER_CELL))
	var wide: int = int(spec.get("width", 0))
	var deep: int = int(spec.get("height", 0))
	if points != FINE_PER_CELL or wide != width * points or deep != height * points:
		fine_error = "height_fine does not cover the box at %d points a cell" % FINE_PER_CELL
		return null
	var read: Dictionary = BakedFile.read(folder, spec, BakedFile.RH, _slot_default(WORLD_FILE_SLOTS, "height_fine"), "zstd")
	if read["image"] == null:
		fine_error = str(read["reason"])
		return null
	return read["image"]

## The sea's mask (sea_mask), where sea_mask.json names one of the classes' size; whether it was made from the classes
## file at `classes_path` (sea_mask_current). Missing or mismatched, it is left null and the surface still loads.
func load_sea_mask(folder: String, classes_path: String, class_width: int, class_height: int) -> void:
	sea_mask = null
	sea_mask_current = false
	var spec_path: String = folder.path_join(BakeFolder.SEA_MASK)
	if not WorldPack.exists(spec_path):
		return
	var spec: Variant = WorldPack.read(spec_path)
	if not spec is Dictionary or int(spec.get("width", 0)) != class_width or int(spec.get("height", 0)) != class_height:
		return
	var read: Dictionary = BakedFile.read(folder, spec, BakedFile.R8, _spec_file(spec))
	if read["image"] == null:
		note(str(read["reason"]))
		return
	sea_mask = read["image"]
	sea_mask_current = FileAccess.get_sha256(classes_path) == str(spec.get("classes_sha256", ""))

func load_land_cells(folder: String) -> bool:
	var read_cells: Dictionary = LandCellFacts.read(folder, info.get("land_cells"), info.get("box", {}))
	land_cells = read_cells["facts"]
	if land_cells == null:
		error = "%s: no land cells (%s)" % [folder, read_cells["reason"]]
		return false
	return true

func load_side_banks(folder: String) -> bool:
	side_banks = null
	var banks_path: String = WorldPack.twin_of(folder.path_join(LandRead.SIDE_BANKS))
	if not WorldPack.exists(banks_path):
		error = "%s: no side banks (no %s; bake/edge_land/side_banks.py, FEAT.586)" % [folder, banks_path.get_file()]
		return false
	side_banks = WorldRows.open(banks_path)
	return side_banks != null

## One optional file the surface loads without: its reason is kept in `notes` and logged.
func note(reason: String) -> void:
	notes.append(reason)
	push_warning("WorldSurface: %s" % reason)

## A baked file's bytes (BakeFolder.inflate()), or nothing with `error` set.
func inflate(path: String, size: int) -> PackedByteArray:
	var bytes: PackedByteArray = BakeFolder.inflate(path, size)
	if bytes.is_empty():
		error = "Cannot read %s, or it does not inflate to the %d bytes world.json says" % [path, size]
	return bytes

## Whether this surface was baked for the map `catalogue` holds: most of the rooms the bake stood on
## (world.json's anchors, one for each named place) stand at the same cells under the same names, found
## by id or by name at the cell. A made-up map, or another world, gets no land. A surface baked before
## the anchors existed fits any map.
func fits(catalogue: MapCatalogue) -> bool:
	if not loaded or catalogue == null:
		return false
	var anchors: Array = info.get("anchors", [])
	if anchors.is_empty():
		return true
	var found: int = 0
	for anchor: Variant in anchors:
		if not anchor is Dictionary:
			continue
		var id: String = str(anchor.get("room", ""))
		var cell := Vector3i(int(anchor.get("x", 0)), int(anchor.get("y", 0)), 0)
		var name: String = str(anchor.get("name", ""))
		if catalogue.room_table.has(id) and catalogue.room_table.name_of(id) == name and catalogue.coordinate(id) == cell:
			found += 1
			continue
		for other: String in catalogue.layout.rooms_at(MapLayout.WORLD, cell):
			if catalogue.room_table.name_of(other) == name:
				found += 1
				break
	return found * 10 >= anchors.size() * 7

## Makes the textures, once: on the main thread.
func textures() -> void:
	if not loaded or height_texture != null:
		return
	height_texture = ImageTexture.create_from_image(heights)
	if ground != null:
		ground_texture = ImageTexture.create_from_image(ground)
	if classes != null:
		# Mipmaps, so the land's shader can ask how near the water is (a bank rises from it).
		if not classes.has_mipmaps():
			classes.generate_mipmaps()
		classes_texture = ImageTexture.create_from_image(shown_classes if shown_classes != null else classes)
	if sea_mask != null:
		# Mipmaps, so the land's shader can ask how near the sea is (the low shore's sand by height needs it).
		if not sea_mask.has_mipmaps():
			sea_mask.generate_mipmaps()
		sea_mask_texture = ImageTexture.create_from_image(sea_mask)
	if _faces != null:
		faces_texture = ImageTexture.create_from_image(_faces)
		_faces = null

## The heights as baked, which the layout's rooms stand on: `baked`, or `heights` on a surface a test made up.
func baked_heights() -> Image:
	return baked if baked != null else heights

## The images shown were changed in place (SettledLand.hide(): a miniature discovered): their textures are handed them
## again. Main thread.
func refresh() -> void:
	if height_texture != null and heights != null:
		height_texture.update(heights)
	if classes_texture != null and shown_classes != null:
		classes_texture.update(shown_classes)
	shown_version += 1

## The classes as drawn (SettledLand.drawn_classes()) become `shown_classes` and the shaders' texture, where they are
## another image of the baked one's size, format and mipmaps. Whether they changed.
func show_classes(drawn_classes: Image) -> bool:
	if not loaded or drawn_classes == null or classes == null or drawn_classes == shown_classes:
		return false
	if drawn_classes.get_width() != classes.get_width() or drawn_classes.get_height() != classes.get_height() \
			or drawn_classes.get_format() != classes.get_format() or drawn_classes.has_mipmaps() != classes.has_mipmaps():
		return false
	if shown_classes == null and drawn_classes == classes:
		return false
	shown_classes = drawn_classes
	if classes_texture != null:
		classes_texture.update(shown_classes)
	shown_version += 1
	return true

func contains(x: int, y: int) -> bool:
	return x >= west and x <= east and y >= south and y <= north

## The surface's height at a cell, in world units above the sea, as baked (baked_heights()): the mean of the cell's
## texels, which are all the room's own height where a room shapes the land. The sea's level outside the box. What the
## layout is handed as its land's sampler (LayoutLand.set_land()); the ground the rooms stand on is GroundHeight.at().
func height_at(x: int, y: int) -> float:
	if not loaded or not contains(x, y):
		return 0.0
	return cell_mean(baked_heights(), texels, (x - west) * texels, (north - y) * texels)

## The mean of a cell's texels in a height image, `per` texels a side from texel (i0, j0).
static func cell_mean(image: Image, per: int, i0: int, j0: int) -> float:
	var total: float = 0.0
	for j: int in range(per):
		for i: int in range(per):
			total += image.get_pixel(i0 + i, j0 + j).r
	return total / (per * per)

## What the land is at a cell (`classes`): forest in r, marsh in g, water in b and roads in a, each the
## share of the cell's texels. Transparent outside the box, or where the surface has no classes.
func class_at(x: int, y: int) -> Color:
	if not loaded or classes == null or not contains(x, y) or width <= 0 or height <= 0:
		return Color(0, 0, 0, 0)
	var across: int = maxi(classes.get_width() / width, 1)
	var down: int = maxi(classes.get_height() / height, 1)
	var total := Color(0, 0, 0, 0)
	for j: int in range(down):
		for i: int in range(across):
			total += classes.get_pixel(mini((x - west) * across + i, classes.get_width() - 1),
				mini((north - y) * down + j, classes.get_height() - 1))
	return total / float(across * down)

## Where a point of the world, in XZ from the window's origin cell, falls on the surface's images:
## the same arithmetic as world_uv() in world_surface.gdshaderinc.
func uv_of(world_xz: Vector2, origin: Vector3i) -> Vector2:
	var cell := Vector2(world_xz.x / Grid.SIZE + origin.x, -world_xz.y / Grid.SIZE + origin.y)
	return Vector2((cell.x - west + 0.5) / width, (north - cell.y + 0.5) / height)

## The box as the shaders take it: its west and north cells, and its size in cells.
func box_vector() -> Vector4:
	return Vector4(west, north, width, height)

## Hands a material what every shader standing on the surface reads: the heights and the box.
func bind(material: ShaderMaterial) -> void:
	material.set_shader_parameter("world_height", height_texture)
	material.set_shader_parameter("world_box", box_vector())

## Whether height.bin holds the land's detail (world.json `height.detail_baked`): load_file() requires it, so the far land is drawn
## as baked (world_terrain.gdshader land_height_far()).
func detail_baked() -> bool:
	var spec: Variant = info.get("height")
	return spec is Dictionary and bool((spec as Dictionary).get("detail_baked", false))


static func _collect_input_refs(value: Variant, add_name: Callable, seen_docs: Dictionary, land_dir: String) -> void:
	if value is Dictionary:
		var dict: Dictionary = value as Dictionary
		for field: String in ["file", "document", "runs"]:
			var ref: Variant = dict.get(field)
			if ref is String and not (ref as String).is_empty():
				var name: String = ref as String
				add_name.call(name)
				if name.ends_with(".json") and not seen_docs.has(name):
					seen_docs[name] = true
					var doc_path: String = land_dir.path_join(name)
					if FileAccess.file_exists(WorldPack.twin_of(doc_path)):
						var doc: Variant = WorldPack.read(doc_path)
						if doc is Dictionary or doc is Array:
							_collect_input_refs(doc, add_name, seen_docs, land_dir)
		for inner: Variant in dict.values():
			if inner is Dictionary or inner is Array:
				_collect_input_refs(inner, add_name, seen_docs, land_dir)
	elif value is Array:
		for inner: Variant in value as Array:
			if inner is Dictionary or inner is Array:
				_collect_input_refs(inner, add_name, seen_docs, land_dir)


static func input_files(land_dir: String) -> PackedStringArray:
	if land_dir.is_empty() or not DirAccess.dir_exists_absolute(land_dir):
		return PackedStringArray()
	var seen: Dictionary = {}
	var add_name: Callable = func(name: String) -> void:
		if name.is_empty():
			return
		var path: String = land_dir.path_join(name)
		if FileAccess.file_exists(path):
			seen[name] = true
		if name.ends_with(".json") or name.ends_with(".json.gz"):
			var twin_name: String = WorldPack.twin_of(name)
			if FileAccess.file_exists(land_dir.path_join(twin_name)):
				seen[twin_name] = true
	for name: String in BakeFolder.NAMED:
		add_name.call(name)
	for name: String in [LandCellFacts.FILE, LandRead.SIDE_BANKS]:
		add_name.call(name)
	var seen_docs: Dictionary = {}
	var world_doc_path: String = land_dir.path_join(BakeFolder.WORLD)
	if FileAccess.file_exists(WorldPack.twin_of(world_doc_path)):
		seen_docs[BakeFolder.WORLD] = true
		var world_doc: Variant = WorldPack.read(world_doc_path)
		if world_doc is Dictionary:
			var world_dict: Dictionary = world_doc as Dictionary
			for row: Variant in WORLD_FILE_SLOTS:
				add_name.call(_section_file(world_dict, WORLD_FILE_SLOTS, str(row[0]), str(row[1])))
			var surface: Variant = world_dict.get("surface")
			if surface is Dictionary:
				var surface_dict: Dictionary = surface as Dictionary
				for row: Variant in SURFACE_FILE_SLOTS:
					add_name.call(_section_file(surface_dict, SURFACE_FILE_SLOTS, str(row[0]), str(row[1])))
				add_name.call(str(surface_dict.get("document", "")))
				var paint: Variant = surface_dict.get("paint")
				if paint is Dictionary:
					add_name.call(_spec_file((paint as Dictionary).get("points"), "file", "paint.bin"))
					add_name.call(_spec_file((paint as Dictionary).get("ways"), "file", "paint_ways.bin"))
			_collect_input_refs(world_dict, add_name, seen_docs, land_dir)
	var sea_doc_path: String = land_dir.path_join(BakeFolder.SEA_MASK)
	if FileAccess.file_exists(WorldPack.twin_of(sea_doc_path)):
		seen_docs[BakeFolder.SEA_MASK] = true
		var sea_doc: Variant = WorldPack.read(sea_doc_path)
		if sea_doc is Dictionary:
			add_name.call(_spec_file(sea_doc))
			_collect_input_refs(sea_doc, add_name, seen_docs, land_dir)
	var names: Array = seen.keys()
	names.sort()
	var out: PackedStringArray = PackedStringArray()
	for name: Variant in names:
		out.append(str(name))
	return out
