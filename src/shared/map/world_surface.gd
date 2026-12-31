extends RefCounted
const LapSpy_world_surface = preload("res://tools/lap_spy.gd")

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
	LapSpy_world_surface.lap("world_surface:43")
	for row: Variant in slots:
		LapSpy_world_surface.lap("world_surface:44")
		if str(row[0]) == section and str(row[1]) == key:
			LapSpy_world_surface.lap("world_surface:45")
			return str(row[2])
	LapSpy_world_surface.lap("world_surface:46")
	return ""

static func _spec_file(spec: Variant, key: String = "file", fallback: String = "") -> String:
	LapSpy_world_surface.lap("world_surface:49")
	if not spec is Dictionary:
		LapSpy_world_surface.lap("world_surface:50")
		return ""
	LapSpy_world_surface.lap("world_surface:51")
	return str((spec as Dictionary).get(key, fallback))

static func _section_file(container: Dictionary, slots: Array, section: String, key: String = "file") -> String:
	LapSpy_world_surface.lap("world_surface:54")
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
var _floor_solid_rooms: Dictionary = {}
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
	LapSpy_world_surface.lap("world_surface:149")
	return _faces != null or faces_texture != null

## Why an optional file world.json names could not be used (faces.bin, cuts.bin, the sea mask, the fine grid's size), one line each;
## the surface loads without it. Empty where every file read.
var notes: Array[String] = []

## Reads world.json (BakeFolder.folder()'s when `path` is "") and every file it names, all from its folder. False, with `error`
## set, if anything is missing or does not match.
func load_file(path: String = "") -> bool:
	LapSpy_world_surface.lap("world_surface:158")
	var started: int = Time.get_ticks_msec()
	LapSpy_world_surface.lap("world_surface:159")
	loaded = false
	LapSpy_world_surface.lap("world_surface:160")
	notes = []
	LapSpy_world_surface.lap("world_surface:161")
	if path.is_empty():
		LapSpy_world_surface.lap("world_surface:162")
		path = BakeFolder.world_path()
	LapSpy_world_surface.lap("world_surface:163")
	if not WorldPack.exists(path):
		LapSpy_world_surface.lap("world_surface:164")
		error = "No world surface at %s (tools/world_bake.py makes it)" % path
		LapSpy_world_surface.lap("world_surface:165")
		return false
	LapSpy_world_surface.lap("world_surface:166")
	var parsed: Variant = BakeFolder.read_world(path)
	LapSpy_world_surface.lap("world_surface:167")
	if not parsed is Dictionary or int(parsed.get("schema", 0)) != SCHEMA:
		LapSpy_world_surface.lap("world_surface:168")
		error = "%s is not a world surface of schema %d" % [path, SCHEMA]
		LapSpy_world_surface.lap("world_surface:169")
		return false
	LapSpy_world_surface.lap("world_surface:170")
	info = parsed
	LapSpy_world_surface.lap("world_surface:171")
	var box: Dictionary = info.get("box", {})
	LapSpy_world_surface.lap("world_surface:172")
	west = int(box.get("west", 0))
	LapSpy_world_surface.lap("world_surface:173")
	east = int(box.get("east", -1))
	LapSpy_world_surface.lap("world_surface:174")
	south = int(box.get("south", 0))
	LapSpy_world_surface.lap("world_surface:175")
	north = int(box.get("north", -1))
	LapSpy_world_surface.lap("world_surface:176")
	width = east - west + 1
	LapSpy_world_surface.lap("world_surface:177")
	height = north - south + 1
	LapSpy_world_surface.lap("world_surface:178")
	var folder: String = path.get_base_dir()
	LapSpy_world_surface.lap("world_surface:179")
	bake_dir = folder
	LapSpy_world_surface.lap("world_surface:180")
	var spec: Dictionary = info.get("height", {})
	LapSpy_world_surface.lap("world_surface:181")
	texels = maxi(int(spec.get("texels_per_room", 1)), 1)
	LapSpy_world_surface.lap("world_surface:182")
	if width <= 0 or height <= 0 or int(spec.get("width", 0)) != width * texels or int(spec.get("height", 0)) != height * texels:
		LapSpy_world_surface.lap("world_surface:183")
		error = "%s: the height image does not cover the box" % path
		LapSpy_world_surface.lap("world_surface:184")
		return false
	LapSpy_world_surface.lap("world_surface:185")
	var height_bytes: PackedByteArray = inflate(folder.path_join(_section_file(info, WORLD_FILE_SLOTS, "height")), width * texels * height * texels * 2)
	LapSpy_world_surface.lap("world_surface:186")
	if height_bytes.is_empty():
		LapSpy_world_surface.lap("world_surface:187")
		return false
	LapSpy_world_surface.lap("world_surface:188")
	baked = Image.create_from_data(width * texels, height * texels, false, Image.FORMAT_RH, height_bytes)
	LapSpy_world_surface.lap("world_surface:189")
	heights = baked
	# ground.bin is a picture for people (world.json readers ["preview"]); no shader samples it, so the game neither requires nor decodes it.
	LapSpy_world_surface.lap("world_surface:191")
	ground = null
	LapSpy_world_surface.lap("world_surface:192")
	if preview_ground:
		LapSpy_world_surface.lap("world_surface:193")
		var ground_read: Dictionary = BakedFile.read(folder, info.get("ground", {}), BakedFile.RGB8, _slot_default(WORLD_FILE_SLOTS, "ground"))
		LapSpy_world_surface.lap("world_surface:194")
		if ground_read["image"] == null:
			LapSpy_world_surface.lap("world_surface:195")
			note(str(ground_read["reason"]))
		else:
			LapSpy_world_surface.lap("world_surface:197")
			ground = ground_read["image"]
			LapSpy_world_surface.lap("world_surface:198")
			ground.generate_mipmaps()
	LapSpy_world_surface.lap("world_surface:199")
	var class_spec: Dictionary = info.get("classes", {})
	LapSpy_world_surface.lap("world_surface:200")
	if not class_spec.is_empty():
		LapSpy_world_surface.lap("world_surface:201")
		var class_width: int = int(class_spec.get("width", 0))
		LapSpy_world_surface.lap("world_surface:202")
		var class_height: int = int(class_spec.get("height", 0))
		LapSpy_world_surface.lap("world_surface:203")
		var class_path: String = folder.path_join(_section_file(info, WORLD_FILE_SLOTS, "classes"))
		LapSpy_world_surface.lap("world_surface:204")
		var class_bytes: PackedByteArray = inflate(class_path, class_width * class_height * 4)
		LapSpy_world_surface.lap("world_surface:205")
		if class_bytes.is_empty():
			LapSpy_world_surface.lap("world_surface:206")
			return false
		LapSpy_world_surface.lap("world_surface:207")
		classes = Image.create_from_data(class_width, class_height, false, Image.FORMAT_RGBA8, class_bytes)
		LapSpy_world_surface.lap("world_surface:208")
		classes.generate_mipmaps()
		LapSpy_world_surface.lap("world_surface:209")
		load_sea_mask(folder, class_path, class_width, class_height)
	# The bake's land is the fine grid with the land's own detail in it (BAKE.15): a folder without them is refused, as a schema
	# mismatch is, never read as the coarse heights with noise of the client's own.
	LapSpy_world_surface.lap("world_surface:212")
	if not detail_baked():
		LapSpy_world_surface.lap("world_surface:213")
		error = "%s: height.detail_baked is not set (a bake from before the height field; tools/world_bake.py makes it)" % path
		LapSpy_world_surface.lap("world_surface:214")
		return false
	LapSpy_world_surface.lap("world_surface:215")
	if not load_fine(folder):
		LapSpy_world_surface.lap("world_surface:216")
		error = "%s: no fine grid (%s)" % [path, fine_error if not fine_error.is_empty() else "world.json names no height_fine"]
		LapSpy_world_surface.lap("world_surface:217")
		return false
	LapSpy_world_surface.lap("world_surface:218")
	load_ownership(folder)
	LapSpy_world_surface.lap("world_surface:219")
	if not load_land_cells(folder):
		LapSpy_world_surface.lap("world_surface:220")
		return false
	LapSpy_world_surface.lap("world_surface:221")
	if not load_side_banks(folder):
		LapSpy_world_surface.lap("world_surface:222")
		return false
	LapSpy_world_surface.lap("world_surface:223")
	load_water(folder)
	LapSpy_world_surface.lap("world_surface:224")
	load_ms = Time.get_ticks_msec() - started
	LapSpy_world_surface.lap("world_surface:225")
	loaded = true
	LapSpy_world_surface.lap("world_surface:226")
	return true

## The ownership (owned, owned_source): world.json's `surface.mask`, "data"; none
## ("off") only for a bake with no mask. Cells outside the box are never owned. One ground (2026-10-17, part D): there is
## no switch back to the old pieces.
func load_ownership(folder: String) -> void:
	LapSpy_world_surface.lap("world_surface:232")
	owned = PackedByteArray()
	LapSpy_world_surface.lap("world_surface:233")
	owned_source = "off"
	LapSpy_world_surface.lap("world_surface:234")
	owned_cells = 0
	LapSpy_world_surface.lap("world_surface:235")
	plates = {}
	LapSpy_world_surface.lap("world_surface:236")
	sockets.clear()
	LapSpy_world_surface.lap("world_surface:237")
	_socket_rooms.clear()
	LapSpy_world_surface.lap("world_surface:238")
	_failed_rooms.clear()
	LapSpy_world_surface.lap("world_surface:239")
	cuts = null
	LapSpy_world_surface.lap("world_surface:240")
	massif_rooms = {}
	LapSpy_world_surface.lap("world_surface:241")
	surface_info = info.get("surface", {}) if info.get("surface") is Dictionary else {}
	LapSpy_world_surface.lap("world_surface:242")
	if width <= 0 or height <= 0:
		LapSpy_world_surface.lap("world_surface:243")
		return
	LapSpy_world_surface.lap("world_surface:244")
	var cells: int = width * height
	LapSpy_world_surface.lap("world_surface:245")
	owned.resize(cells)
	LapSpy_world_surface.lap("world_surface:246")
	var mask: Variant = surface_info.get("mask")
	LapSpy_world_surface.lap("world_surface:247")
	if mask is Dictionary and int((mask as Dictionary).get("width", 0)) == width and int((mask as Dictionary).get("height", 0)) == height:
		LapSpy_world_surface.lap("world_surface:248")
		var bytes: PackedByteArray = inflate(folder.path_join(_section_file(surface_info, SURFACE_FILE_SLOTS, "mask")), (cells + 7) / 8)
		LapSpy_world_surface.lap("world_surface:249")
		if not bytes.is_empty():
			LapSpy_world_surface.lap("world_surface:250")
			for index: int in range(cells):
				LapSpy_world_surface.lap("world_surface:251")
				if (bytes[index >> 3] >> (index & 7)) & 1 == 1:
					LapSpy_world_surface.lap("world_surface:252")
					owned[index] = 1
			LapSpy_world_surface.lap("world_surface:253")
			owned_source = "data"
	LapSpy_world_surface.lap("world_surface:254")
	if owned_source != "data":
		LapSpy_world_surface.lap("world_surface:255")
		push_error("WorldSurface: %s has no usable surface mask (a world baked before the surface bake): rebake it; nothing is owned" % folder)
		LapSpy_world_surface.lap("world_surface:256")
		owned = PackedByteArray()
		LapSpy_world_surface.lap("world_surface:257")
		return
	LapSpy_world_surface.lap("world_surface:258")
	for value: int in owned:
		LapSpy_world_surface.lap("world_surface:259")
		owned_cells += value
	LapSpy_world_surface.lap("world_surface:260")
	if owned_cells == 0:
		LapSpy_world_surface.lap("world_surface:261")
		owned = PackedByteArray()
		LapSpy_world_surface.lap("world_surface:262")
		owned_source = "off"
		LapSpy_world_surface.lap("world_surface:263")
		return
	LapSpy_world_surface.lap("world_surface:264")
	load_cuts(folder)
	LapSpy_world_surface.lap("world_surface:265")
	load_massifs(folder)
	LapSpy_world_surface.lap("world_surface:266")
	load_faces(folder)
	LapSpy_world_surface.lap("world_surface:267")
	load_cover(folder)
	# The plates the bake wrote (surface.json), for the slots to be clipped to (RoomGround).
	LapSpy_world_surface.lap("world_surface:269")
	var document: String = str(surface_info.get("document", ""))
	LapSpy_world_surface.lap("world_surface:270")
	if not document.is_empty() and WorldPack.exists(folder.path_join(document)):
		LapSpy_world_surface.lap("world_surface:271")
		var parsed: Variant = WorldPack.read(folder.path_join(document))
		LapSpy_world_surface.lap("world_surface:272")
		if parsed is Dictionary and (parsed as Dictionary).get("plates") is Dictionary:
			LapSpy_world_surface.lap("world_surface:273")
			plates = (parsed as Dictionary)["plates"]
		LapSpy_world_surface.lap("world_surface:274")
		if parsed is Dictionary:
			LapSpy_world_surface.lap("world_surface:275")
			read_sockets((parsed as Dictionary).get("sockets"))

func read_sockets(document: Variant) -> void:
	LapSpy_world_surface.lap("world_surface:278")
	sockets.clear()
	LapSpy_world_surface.lap("world_surface:279")
	_socket_rooms.clear()
	LapSpy_world_surface.lap("world_surface:280")
	_failed_rooms.clear()
	LapSpy_world_surface.lap("world_surface:281")
	_floor_rooms.clear()
	LapSpy_world_surface.lap("world_surface:282")
	_floor_solid_rooms.clear()
	LapSpy_world_surface.lap("world_surface:283")
	if not document is Dictionary or not (document as Dictionary).get("list") is Array:
		LapSpy_world_surface.lap("world_surface:284")
		return
	LapSpy_world_surface.lap("world_surface:285")
	for row: Variant in (document as Dictionary)["list"]:
		LapSpy_world_surface.lap("world_surface:286")
		if not row is Dictionary:
			LapSpy_world_surface.lap("world_surface:287")
			continue
		LapSpy_world_surface.lap("world_surface:288")
		if not bool((row as Dictionary).get("laid", false)) or not bool((row as Dictionary).get("drawn", false)):
			LapSpy_world_surface.lap("world_surface:289")
			if str((row as Dictionary).get("fallback", "")) == "old":
				LapSpy_world_surface.lap("world_surface:290")
				for id: Variant in ((row as Dictionary).get("rooms", {}) as Dictionary):
					LapSpy_world_surface.lap("world_surface:291")
					_failed_rooms[str(id)] = row as Dictionary
			LapSpy_world_surface.lap("world_surface:292")
			continue
		LapSpy_world_surface.lap("world_surface:293")
		sockets.append(row as Dictionary)
		LapSpy_world_surface.lap("world_surface:294")
		for id: Variant in ((row as Dictionary).get("rooms", {}) as Dictionary):
			LapSpy_world_surface.lap("world_surface:295")
			_socket_rooms[str(id)] = row as Dictionary
	LapSpy_world_surface.lap("world_surface:296")
	for row: Variant in (document as Dictionary).get("floor", []):
		LapSpy_world_surface.lap("world_surface:297")
		if row is Dictionary and bool((row as Dictionary).get("drawn", false)):
			LapSpy_world_surface.lap("world_surface:298")
			for id: Variant in ((row as Dictionary).get("rooms", {}) as Dictionary):
				LapSpy_world_surface.lap("world_surface:299")
				if not _floor_rooms.has(str(id)):
					LapSpy_world_surface.lap("world_surface:300")
					_floor_rooms[str(id)] = []
				LapSpy_world_surface.lap("world_surface:301")
				(_floor_rooms[str(id)] as Array).append(row)
			LapSpy_world_surface.lap("world_surface:302")
			if (row as Dictionary).has("over"):
				LapSpy_world_surface.lap("world_surface:303")
				for id: Variant in ((row as Dictionary).get("rooms", {}) as Dictionary).keys() + ((row as Dictionary)["over"] as Array):
					LapSpy_world_surface.lap("world_surface:304")
					if not _floor_solid_rooms.has(str(id)):
						LapSpy_world_surface.lap("world_surface:305")
						_floor_solid_rooms[str(id)] = []
					LapSpy_world_surface.lap("world_surface:306")
					(_floor_solid_rooms[str(id)] as Array).append(row)

## Whether a model on room `id`'s own floor is itself the room's way `direction` (the row's `is_way`, bake/sockets/socket_bed.py floor_row()): the
## tower is the way up, so no ladder or stair is drawn beside it, only the arrow (the user, 2026-11-23).
func floor_gem_is_way(id: String, direction: String) -> bool:
	LapSpy_world_surface.lap("world_surface:311")
	for row: Variant in floor_gems_of(id):
		LapSpy_world_surface.lap("world_surface:312")
		if str((row as Dictionary).get("is_way", "")) == direction:
			LapSpy_world_surface.lap("world_surface:313")
			return true
	LapSpy_world_surface.lap("world_surface:314")
	return false

## The models standing on room `id`'s own floor (surface.json `sockets.floor`, bake/sockets/socket_bed.py floor_row(): no bed), [] for none.
func floor_gems_of(id: String) -> Array:
	LapSpy_world_surface.lap("world_surface:318")
	return _floor_rooms.get(id, [])

func floor_solids_of(id: String) -> Array:
	LapSpy_world_surface.lap("world_surface:321")
	return _floor_solid_rooms.get(id, [])

## The drawn gem room `id` has a place on ({} for none).
func socket_of(id: String) -> Dictionary:
	LapSpy_world_surface.lap("world_surface:325")
	return _socket_rooms.get(id, {})

## The failed gem room `id` has a place on that keeps the place's old drawing ({} for none, or a drawn one).
func failed_socket_of(id: String) -> Dictionary:
	LapSpy_world_surface.lap("world_surface:329")
	return _failed_rooms.get(id, {})

func socket_of_space(space: String) -> Dictionary:
	LapSpy_world_surface.lap("world_surface:332")
	for row: Dictionary in sockets:
		LapSpy_world_surface.lap("world_surface:333")
		if str(row.get("space", "")) == space or space in (row.get("also", []) as Array):
			LapSpy_world_surface.lap("world_surface:334")
			return row
	LapSpy_world_surface.lap("world_surface:335")
	return {}

func sockets_of_space(space: String) -> Array[Dictionary]:
	LapSpy_world_surface.lap("world_surface:338")
	var found: Array[Dictionary] = []
	LapSpy_world_surface.lap("world_surface:339")
	for row: Dictionary in sockets:
		LapSpy_world_surface.lap("world_surface:340")
		if str(row.get("space", "")) == space or space in (row.get("also", []) as Array):
			LapSpy_world_surface.lap("world_surface:341")
			found.append(row)
	LapSpy_world_surface.lap("world_surface:342")
	return found

## The floor of a room ATOP a drawn gem (its `floors`: the bed and the gem's floor over its sunk base, the bake's); NAN for any other room.
func atop_floor(id: String) -> float:
	LapSpy_world_surface.lap("world_surface:346")
	var row: Dictionary = socket_of(id)
	LapSpy_world_surface.lap("world_surface:347")
	if row.is_empty() or str((row.get("rooms", {}) as Dictionary).get(id, "")) != "atop" or not (row.get("floors", {}) as Dictionary).has(id):
		LapSpy_world_surface.lap("world_surface:348")
		return NAN
	LapSpy_world_surface.lap("world_surface:349")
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
	LapSpy_world_surface.lap("world_surface:379")
	water_levels = PackedFloat32Array()
	LapSpy_world_surface.lap("world_surface:380")
	water_flows = PackedVector2Array()
	LapSpy_world_surface.lap("world_surface:381")
	water_marsh = PackedByteArray()
	LapSpy_world_surface.lap("world_surface:382")
	water_sea = PackedByteArray()
	LapSpy_world_surface.lap("world_surface:383")
	water_rooms = {}
	LapSpy_world_surface.lap("world_surface:384")
	water_waded = {}
	LapSpy_world_surface.lap("world_surface:385")
	water_decks = {}
	LapSpy_world_surface.lap("world_surface:386")
	water_steps = []
	LapSpy_world_surface.lap("world_surface:387")
	water_chunks = {}
	LapSpy_world_surface.lap("world_surface:388")
	water_falls = []
	LapSpy_world_surface.lap("world_surface:389")
	_reach_dense = {}
	LapSpy_world_surface.lap("world_surface:390")
	_sheet_dense = {}
	LapSpy_world_surface.lap("world_surface:391")
	_sheet_group = PackedInt32Array()
	LapSpy_world_surface.lap("world_surface:392")
	_sheet_parted = {}
	LapSpy_world_surface.lap("world_surface:393")
	var spec: Variant = surface_info.get("water")
	LapSpy_world_surface.lap("world_surface:394")
	if not spec is Dictionary:
		LapSpy_world_surface.lap("world_surface:395")
		return
	LapSpy_world_surface.lap("world_surface:396")
	var doc_path: String = folder.path_join(_section_file(surface_info, SURFACE_FILE_SLOTS, "water", "file"))
	LapSpy_world_surface.lap("world_surface:397")
	if not WorldPack.exists(doc_path):
		LapSpy_world_surface.lap("world_surface:398")
		return
	LapSpy_world_surface.lap("world_surface:399")
	var parsed: Variant = WorldPack.read(doc_path)
	LapSpy_world_surface.lap("world_surface:400")
	if not parsed is Dictionary:
		LapSpy_world_surface.lap("world_surface:401")
		return
	LapSpy_world_surface.lap("world_surface:402")
	var doc: Dictionary = parsed
	LapSpy_world_surface.lap("world_surface:403")
	var reaches: Array = doc.get("reaches", [])
	LapSpy_world_surface.lap("world_surface:404")
	water_levels.resize(reaches.size() + 1)
	LapSpy_world_surface.lap("world_surface:405")
	water_flows.resize(reaches.size() + 1)
	LapSpy_world_surface.lap("world_surface:406")
	water_marsh.resize(reaches.size() + 1)
	LapSpy_world_surface.lap("world_surface:407")
	water_sea.resize(reaches.size() + 1)
	LapSpy_world_surface.lap("world_surface:408")
	for reach: Variant in reaches:
		LapSpy_world_surface.lap("world_surface:409")
		var id: int = int((reach as Dictionary).get("id", 0))
		LapSpy_world_surface.lap("world_surface:410")
		if id <= 0 or id > reaches.size():
			LapSpy_world_surface.lap("world_surface:411")
			continue
		LapSpy_world_surface.lap("world_surface:412")
		water_levels[id] = float((reach as Dictionary).get("level", 0.0))
		LapSpy_world_surface.lap("world_surface:413")
		var flow: Array = (reach as Dictionary).get("flow", [0.0, 0.0])
		LapSpy_world_surface.lap("world_surface:414")
		water_flows[id] = Vector2(float(flow[0]), float(flow[1]))
		LapSpy_world_surface.lap("world_surface:415")
		water_marsh[id] = 1 if bool((reach as Dictionary).get("marsh", false)) else 0
		LapSpy_world_surface.lap("world_surface:416")
		water_sea[id] = 1 if bool((reach as Dictionary).get("sea", false)) else 0
	LapSpy_world_surface.lap("world_surface:417")
	for room: Variant in (doc.get("rooms", {}) as Dictionary):
		LapSpy_world_surface.lap("world_surface:418")
		water_rooms[str(room)] = int(doc["rooms"][room])
	LapSpy_world_surface.lap("world_surface:419")
	for room: Variant in (doc.get("waded", []) as Array):
		LapSpy_world_surface.lap("world_surface:420")
		water_waded[str(room)] = true
	LapSpy_world_surface.lap("world_surface:421")
	for room: Variant in (doc.get("decks", {}) as Dictionary):
		LapSpy_world_surface.lap("world_surface:422")
		water_decks[str(room)] = float(doc["decks"][room])
	LapSpy_world_surface.lap("world_surface:423")
	water_steps = doc.get("steps", [])
	LapSpy_world_surface.lap("world_surface:424")
	water_falls = doc.get("falls", [])
	LapSpy_world_surface.lap("world_surface:425")
	_sheet_group = WaterSheet.groups(reaches.size(), water_steps)
	LapSpy_world_surface.lap("world_surface:426")
	_sheet_parted = WaterSheet.apart(water_steps)
	LapSpy_world_surface.lap("world_surface:427")
	var count: int = int((spec as Dictionary).get("runs_count", 0))
	LapSpy_world_surface.lap("world_surface:428")
	var bytes: PackedByteArray = inflate(folder.path_join(_section_file(surface_info, SURFACE_FILE_SLOTS, "water", "runs")), count * 16) if count > 0 else PackedByteArray()
	LapSpy_world_surface.lap("world_surface:429")
	if bytes.is_empty():
		LapSpy_world_surface.lap("world_surface:430")
		return
	LapSpy_world_surface.lap("world_surface:431")
	var runs: PackedInt32Array = bytes.to_int32_array()
	LapSpy_world_surface.lap("world_surface:432")
	for k: int in range(0, runs.size(), 4):
		LapSpy_world_surface.lap("world_surface:433")
		var row: int = runs[k]
		LapSpy_world_surface.lap("world_surface:434")
		var first: int = runs[k + 1]
		LapSpy_world_surface.lap("world_surface:435")
		var last: int = first + runs[k + 2]
		LapSpy_world_surface.lap("world_surface:436")
		while first < last:
			LapSpy_world_surface.lap("world_surface:437")
			var chunk_end: int = (first / WATER_CHUNK + 1) * WATER_CHUNK
			LapSpy_world_surface.lap("world_surface:438")
			var end: int = mini(last, chunk_end)
			LapSpy_world_surface.lap("world_surface:439")
			var key := Vector2i(first / WATER_CHUNK, row / WATER_CHUNK)
			LapSpy_world_surface.lap("world_surface:440")
			var list: PackedInt32Array = water_chunks.get(key, PackedInt32Array())
			LapSpy_world_surface.lap("world_surface:441")
			list.append_array(PackedInt32Array([row, first, end - first, runs[k + 3]]))
			LapSpy_world_surface.lap("world_surface:442")
			water_chunks[key] = list
			LapSpy_world_surface.lap("world_surface:443")
			first = end
	LapSpy_world_surface.lap("world_surface:444")
	_fill_reach_dense()
	LapSpy_world_surface.lap("world_surface:445")
	var sheet_spec: Variant = surface_info.get("water_sheet")
	LapSpy_world_surface.lap("world_surface:446")
	if sheet_spec is Dictionary:
		LapSpy_world_surface.lap("world_surface:447")
		load_water_sheet(folder, sheet_spec as Dictionary)
	else:
		LapSpy_world_surface.lap("world_surface:449")
		note("world.json names no water_sheet.bin: the water is drawn flat at its reaches' levels (rebake the world)")

## The highest level of the water points (water.bin) in columns i0..i1 and rows j0..j1 of the fine grid (inclusive), NAN where none.
func water_level_in(i0: int, i1: int, j0: int, j1: int) -> float:
	LapSpy_world_surface.lap("world_surface:453")
	var best: float = NAN
	LapSpy_world_surface.lap("world_surface:454")
	for cy: int in range(floori(float(j0) / WATER_CHUNK), floori(float(j1) / WATER_CHUNK) + 1):
		LapSpy_world_surface.lap("world_surface:455")
		for cx: int in range(floori(float(i0) / WATER_CHUNK), floori(float(i1) / WATER_CHUNK) + 1):
			LapSpy_world_surface.lap("world_surface:456")
			var runs: PackedInt32Array = water_chunks.get(Vector2i(cx, cy), PackedInt32Array())
			LapSpy_world_surface.lap("world_surface:457")
			for k: int in range(0, runs.size(), 4):
				LapSpy_world_surface.lap("world_surface:458")
				if runs[k] < j0 or runs[k] > j1 or runs[k + 1] > i1 or runs[k + 1] + runs[k + 2] - 1 < i0:
					LapSpy_world_surface.lap("world_surface:459")
					continue
				LapSpy_world_surface.lap("world_surface:460")
				var reach: int = runs[k + 3]
				LapSpy_world_surface.lap("world_surface:461")
				if reach > 0 and reach < water_levels.size() and (is_nan(best) or water_levels[reach] > best):
					LapSpy_world_surface.lap("world_surface:462")
					best = water_levels[reach]
	LapSpy_world_surface.lap("world_surface:463")
	return best

## The level of a room of water's reach (water.json), NAN where it is not one.
func water_level_of(id: String) -> float:
	LapSpy_world_surface.lap("world_surface:467")
	var reach: int = int(water_rooms.get(id, 0))
	LapSpy_world_surface.lap("world_surface:468")
	return water_levels[reach] if reach > 0 and reach < water_levels.size() else NAN

## The water's sheet at fine point (i, j) (fractional), between the four points round it of the reach `reach` and those its water runs
## into, from water_sheet.bin (the bake's one sheet, bake/water/water_verdict.py: it slopes down a river between its falls); NAN where none of
## them is. A figure in a room of water stands on it (DrawnGround.swum_level()), not on its reach's level, so it swims down a rapid
## where the water is drawn. Nothing is built or locked: the file is read once at load, so any thread may ask.
func water_sheet_at(i: float, j: float, reach: int) -> float:
	LapSpy_world_surface.lap("world_surface:475")
	if _sheet_dense.is_empty() or reach <= 0 or reach >= water_levels.size():
		LapSpy_world_surface.lap("world_surface:476")
		return NAN
	LapSpy_world_surface.lap("world_surface:477")
	var i0: int = floori(i)
	LapSpy_world_surface.lap("world_surface:478")
	var j0: int = floori(j)
	LapSpy_world_surface.lap("world_surface:479")
	var fi: float = i - i0
	LapSpy_world_surface.lap("world_surface:480")
	var fj: float = j - j0
	LapSpy_world_surface.lap("world_surface:481")
	var total: float = 0.0
	LapSpy_world_surface.lap("world_surface:482")
	var weight: float = 0.0
	LapSpy_world_surface.lap("world_surface:483")
	for corner: Vector3 in [Vector3(0, 0, (1.0 - fi) * (1.0 - fj)), Vector3(1, 0, fi * (1.0 - fj)), Vector3(0, 1, (1.0 - fi) * fj), Vector3(1, 1, fi * fj)]:
		LapSpy_world_surface.lap("world_surface:484")
		var pi: int = i0 + int(corner.x)
		LapSpy_world_surface.lap("world_surface:485")
		var pj: int = j0 + int(corner.y)
		LapSpy_world_surface.lap("world_surface:486")
		var label: int = reach_at(pi, pj)
		LapSpy_world_surface.lap("world_surface:487")
		var value: float = sheet_height_at(pi, pj)
		LapSpy_world_surface.lap("world_surface:488")
		if label > 0 and not is_nan(value) and WaterSheet.joined(reach, label, _sheet_group, _sheet_parted) and corner.z > 0.0:
			LapSpy_world_surface.lap("world_surface:489")
			total += value * corner.z
			LapSpy_world_surface.lap("world_surface:490")
			weight += corner.z
	# On the bank inside the room (a dry point: the banks of a flume may lie under the reach's level), the sheet at its nearest water
	# point of the reach, not the level over it (review of FIX.248: a figure there stood 6.7 over the water its neighbour swam in).
	LapSpy_world_surface.lap("world_surface:493")
	if weight <= 0.0:
		LapSpy_world_surface.lap("world_surface:494")
		var best: float = INF
		LapSpy_world_surface.lap("world_surface:495")
		var ci: int = roundi(i)
		LapSpy_world_surface.lap("world_surface:496")
		var cj: int = roundi(j)
		LapSpy_world_surface.lap("world_surface:497")
		for dj: int in range(-WATER_NEAREST, WATER_NEAREST + 1):
			LapSpy_world_surface.lap("world_surface:498")
			for di: int in range(-WATER_NEAREST, WATER_NEAREST + 1):
				LapSpy_world_surface.lap("world_surface:499")
				var d2: float = float(di * di + dj * dj)
				LapSpy_world_surface.lap("world_surface:500")
				if d2 >= best:
					LapSpy_world_surface.lap("world_surface:501")
					continue
				LapSpy_world_surface.lap("world_surface:502")
				var label: int = reach_at(ci + di, cj + dj)
				LapSpy_world_surface.lap("world_surface:503")
				var value: float = sheet_height_at(ci + di, cj + dj)
				LapSpy_world_surface.lap("world_surface:504")
				if label > 0 and not is_nan(value) and WaterSheet.joined(reach, label, _sheet_group, _sheet_parted):
					LapSpy_world_surface.lap("world_surface:505")
					best = d2
					LapSpy_world_surface.lap("world_surface:506")
					total = value
					LapSpy_world_surface.lap("world_surface:507")
					weight = 1.0
	LapSpy_world_surface.lap("world_surface:508")
	return total / weight if weight > 0.0 else NAN

func water_over(i: float, j: float) -> float:
	LapSpy_world_surface.lap("world_surface:511")
	var i0: int = floori(i)
	LapSpy_world_surface.lap("world_surface:512")
	var j0: int = floori(j)
	LapSpy_world_surface.lap("world_surface:513")
	for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
		LapSpy_world_surface.lap("world_surface:514")
		if reach_at(i0 + corner.x, j0 + corner.y) <= 0:
			LapSpy_world_surface.lap("world_surface:515")
			return NAN
	LapSpy_world_surface.lap("world_surface:516")
	return water_sheet_at(i, j, reach_at(i0, j0))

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
	LapSpy_world_surface.lap("world_surface:530")
	for key: Variant in water_chunks:
		LapSpy_world_surface.lap("world_surface:531")
		var runs: PackedInt32Array = water_chunks[key]
		LapSpy_world_surface.lap("world_surface:532")
		var dense := PackedInt32Array()
		LapSpy_world_surface.lap("world_surface:533")
		dense.resize(WATER_CHUNK * WATER_CHUNK)
		LapSpy_world_surface.lap("world_surface:534")
		for k: int in range(0, runs.size(), 4):
			LapSpy_world_surface.lap("world_surface:535")
			for i: int in range(runs[k + 1], runs[k + 1] + runs[k + 2]):
				LapSpy_world_surface.lap("world_surface:536")
				dense[(runs[k] % WATER_CHUNK) * WATER_CHUNK + i % WATER_CHUNK] = runs[k + 3]
		LapSpy_world_surface.lap("world_surface:537")
		_reach_dense[key] = dense

## Whether the world ships water_sheet.bin (a pack baked before water track S2 does not, and its water is drawn flat).
func has_water_sheet() -> bool:
	LapSpy_world_surface.lap("world_surface:541")
	return not _sheet_dense.is_empty()

## The reach of fine point (i, j) (water.bin), 0 where dry.
func reach_at(i: int, j: int) -> int:
	LapSpy_world_surface.lap("world_surface:545")
	var dense: PackedInt32Array = _reach_dense.get(Vector2i(floori(float(i) / WATER_CHUNK), floori(float(j) / WATER_CHUNK)), PackedInt32Array())
	LapSpy_world_surface.lap("world_surface:546")
	return 0 if dense.is_empty() else dense[posmod(j, WATER_CHUNK) * WATER_CHUNK + posmod(i, WATER_CHUNK)]

## The water's sheet at fine point (i, j) (water_sheet.bin): at a water point its sheet, at a dry point beside the water the lowest sheet
## beside it; NAN elsewhere (and everywhere, where the world has no water_sheet.bin).
func sheet_height_at(i: int, j: int) -> float:
	LapSpy_world_surface.lap("world_surface:551")
	var dense: PackedFloat32Array = _sheet_dense.get(Vector2i(floori(float(i) / WATER_CHUNK), floori(float(j) / WATER_CHUNK)), PackedFloat32Array())
	LapSpy_world_surface.lap("world_surface:552")
	return NAN if dense.is_empty() else dense[posmod(j, WATER_CHUNK) * WATER_CHUNK + posmod(i, WATER_CHUNK)]

## water_sheet.bin (world.json `surface.water_sheet`): LandCodecs.SHEET_RUN_BYTES a run [row, first column, length, reach], then
## LandCodecs.SHEET_POINT_BYTES a point of float16 heights in run order, deflated.
func load_water_sheet(folder: String, spec: Dictionary) -> void:
	LapSpy_world_surface.lap("world_surface:557")
	var run_count: int = int(spec.get("runs_count", 0))
	LapSpy_world_surface.lap("world_surface:558")
	var points: int = int(spec.get("points", 0))
	LapSpy_world_surface.lap("world_surface:559")
	if run_count <= 0:
		LapSpy_world_surface.lap("world_surface:560")
		return
	LapSpy_world_surface.lap("world_surface:561")
	var path: String = folder.path_join(_spec_file(spec, "file", _slot_default(SURFACE_FILE_SLOTS, "water_sheet")))
	LapSpy_world_surface.lap("world_surface:562")
	var size: int = run_count * LandCodecs.SHEET_RUN_BYTES + points * LandCodecs.SHEET_POINT_BYTES
	LapSpy_world_surface.lap("world_surface:563")
	var bytes: PackedByteArray = BakeFolder.inflate(path, size)
	LapSpy_world_surface.lap("world_surface:564")
	if bytes.size() != size:
		LapSpy_world_surface.lap("world_surface:565")
		note("%s does not inflate to the %d bytes world.json says: the water is drawn flat" % [path, size])
		LapSpy_world_surface.lap("world_surface:566")
		return
	LapSpy_world_surface.lap("world_surface:567")
	var at: int = run_count * LandCodecs.SHEET_RUN_BYTES
	LapSpy_world_surface.lap("world_surface:568")
	for k: int in range(run_count):
		LapSpy_world_surface.lap("world_surface:569")
		var row: int = bytes.decode_s32(k * LandCodecs.SHEET_RUN_BYTES)
		LapSpy_world_surface.lap("world_surface:570")
		var first: int = bytes.decode_s32(k * LandCodecs.SHEET_RUN_BYTES + 4)
		LapSpy_world_surface.lap("world_surface:571")
		var length: int = bytes.decode_s32(k * LandCodecs.SHEET_RUN_BYTES + 8)
		# Each stretch inside one chunk is written at once (a packed array in a Dictionary is copied on write: once a stretch, not a point).
		LapSpy_world_surface.lap("world_surface:573")
		while length > 0:
			LapSpy_world_surface.lap("world_surface:574")
			var key := Vector2i(first / WATER_CHUNK, row / WATER_CHUNK)
			LapSpy_world_surface.lap("world_surface:575")
			var take: int = mini(length, (first / WATER_CHUNK + 1) * WATER_CHUNK - first)
			LapSpy_world_surface.lap("world_surface:576")
			var dense: PackedFloat32Array = _sheet_dense.get(key, PackedFloat32Array())
			LapSpy_world_surface.lap("world_surface:577")
			if dense.is_empty():
				LapSpy_world_surface.lap("world_surface:578")
				dense.resize(WATER_CHUNK * WATER_CHUNK)
				LapSpy_world_surface.lap("world_surface:579")
				dense.fill(NAN)
			LapSpy_world_surface.lap("world_surface:580")
			var base: int = (row % WATER_CHUNK) * WATER_CHUNK + first % WATER_CHUNK
			LapSpy_world_surface.lap("world_surface:581")
			for n: int in range(take):
				LapSpy_world_surface.lap("world_surface:582")
				dense[base + n] = bytes.decode_half(at + n * LandCodecs.SHEET_POINT_BYTES)
			LapSpy_world_surface.lap("world_surface:583")
			_sheet_dense[key] = dense
			LapSpy_world_surface.lap("world_surface:584")
			at += take * LandCodecs.SHEET_POINT_BYTES
			LapSpy_world_surface.lap("world_surface:585")
			first += take
			LapSpy_world_surface.lap("world_surface:586")
			length -= take

## massifs.json as `massif_rooms` (its `rooms`: {room id: {"massif", "style"}}), where the bake wrote one.
## faces.bin as `_faces` (for textures()), where world.json names it.
func load_faces(folder: String) -> void:
	LapSpy_world_surface.lap("world_surface:591")
	_faces = null
	LapSpy_world_surface.lap("world_surface:592")
	faces_texture = null
	LapSpy_world_surface.lap("world_surface:593")
	var spec: Variant = surface_info.get("faces")
	LapSpy_world_surface.lap("world_surface:594")
	if not spec is Dictionary:
		LapSpy_world_surface.lap("world_surface:595")
		return
	LapSpy_world_surface.lap("world_surface:596")
	var read: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.RG8, _slot_default(SURFACE_FILE_SLOTS, "faces"))
	LapSpy_world_surface.lap("world_surface:597")
	if read["image"] == null:
		LapSpy_world_surface.lap("world_surface:598")
		note(str(read["reason"]))
		LapSpy_world_surface.lap("world_surface:599")
		return
	LapSpy_world_surface.lap("world_surface:600")
	_faces = read["image"]

func bind_faces(material: ShaderMaterial) -> void:
	LapSpy_world_surface.lap("world_surface:603")
	material.set_shader_parameter("world_faces", faces_texture)
	LapSpy_world_surface.lap("world_surface:604")
	material.set_shader_parameter("faces_on", faces_texture != null)

func load_cover(folder: String) -> void:
	LapSpy_world_surface.lap("world_surface:607")
	cover_cells = []
	LapSpy_world_surface.lap("world_surface:608")
	var spec: Variant = surface_info.get("cover")
	LapSpy_world_surface.lap("world_surface:609")
	if not spec is Dictionary:
		LapSpy_world_surface.lap("world_surface:610")
		return
	LapSpy_world_surface.lap("world_surface:611")
	var read: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.RGBA8, _slot_default(SURFACE_FILE_SLOTS, "cover"))
	LapSpy_world_surface.lap("world_surface:612")
	if read["image"] == null:
		LapSpy_world_surface.lap("world_surface:613")
		note(str(read["reason"]))
		LapSpy_world_surface.lap("world_surface:614")
		return
	LapSpy_world_surface.lap("world_surface:615")
	var image: Image = read["image"]
	LapSpy_world_surface.lap("world_surface:616")
	cover_cells = CoverCells.of(image, width, height)
	LapSpy_world_surface.lap("world_surface:617")
	if cover_cells.is_empty():
		LapSpy_world_surface.lap("world_surface:618")
		note(CoverCells.misfit(image, width, height))

func load_massifs(folder: String) -> void:
	LapSpy_world_surface.lap("world_surface:621")
	var path: String = folder.path_join(BakeFolder.MASSIFS)
	LapSpy_world_surface.lap("world_surface:622")
	if not WorldPack.exists(path):
		LapSpy_world_surface.lap("world_surface:623")
		return
	LapSpy_world_surface.lap("world_surface:624")
	var parsed: Variant = WorldPack.read(path)
	LapSpy_world_surface.lap("world_surface:625")
	if not parsed is Dictionary or not (parsed as Dictionary).get("rooms") is Dictionary:
		LapSpy_world_surface.lap("world_surface:626")
		return
	LapSpy_world_surface.lap("world_surface:627")
	var rooms: Dictionary = (parsed as Dictionary)["rooms"]
	LapSpy_world_surface.lap("world_surface:628")
	for room_id: Variant in rooms:
		LapSpy_world_surface.lap("world_surface:629")
		var row: Variant = rooms[room_id]
		LapSpy_world_surface.lap("world_surface:630")
		massif_rooms[str(room_id)] = str((row as Dictionary).get("style", "sheer")) if row is Dictionary else "sheer"

## cuts.bin as `cuts`, where world.json names it at the fine grid's size.
func load_cuts(folder: String) -> void:
	LapSpy_world_surface.lap("world_surface:634")
	var spec: Variant = surface_info.get("cuts")
	# MUME_CUTS=off reads no cuts (the before of a look at the faces on the same bake)
	LapSpy_world_surface.lap("world_surface:636")
	if not spec is Dictionary or fine == null or not BakeFolder.cuts_on():
		LapSpy_world_surface.lap("world_surface:637")
		return
	LapSpy_world_surface.lap("world_surface:638")
	var wide: int = int((spec as Dictionary).get("width", 0))
	LapSpy_world_surface.lap("world_surface:639")
	var deep: int = int((spec as Dictionary).get("height", 0))
	LapSpy_world_surface.lap("world_surface:640")
	if wide != fine.get_width() or deep != fine.get_height():
		LapSpy_world_surface.lap("world_surface:641")
		note("cuts.bin is %d x %d, not the fine grid's %d x %d" % [wide, deep, fine.get_width(), fine.get_height()])
		LapSpy_world_surface.lap("world_surface:642")
		return
	LapSpy_world_surface.lap("world_surface:643")
	var read: Dictionary = BakedFile.read(folder, spec as Dictionary, BakedFile.R8, _slot_default(SURFACE_FILE_SLOTS, "cuts"))
	LapSpy_world_surface.lap("world_surface:644")
	if read["image"] == null:
		LapSpy_world_surface.lap("world_surface:645")
		note(str(read["reason"]))
		LapSpy_world_surface.lap("world_surface:646")
		return
	LapSpy_world_surface.lap("world_surface:647")
	cuts = read["image"]

## Whether the surface owns the ground of cell (x east, y north) of the world: see `owned`.
func owns(cell: Vector2i) -> bool:
	LapSpy_world_surface.lap("world_surface:651")
	if owned.is_empty() or cell.x < west or cell.x > east or cell.y < south or cell.y > north:
		LapSpy_world_surface.lap("world_surface:652")
		return false
	LapSpy_world_surface.lap("world_surface:653")
	return owned[(north - cell.y) * width + (cell.x - west)] == 1

## The fine grid and heights.json, where world.json names a "height_fine" and the files are there and fit the box; else
## `fine` stays null (and `fine_error` says why a named grid was left), so the game reads height.bin as before.
func load_fine(folder: String) -> bool:
	LapSpy_world_surface.lap("world_surface:658")
	fine = null
	LapSpy_world_surface.lap("world_surface:659")
	fine_info = {}
	LapSpy_world_surface.lap("world_surface:660")
	room_heights = {}
	LapSpy_world_surface.lap("world_surface:661")
	space_heights = {}
	LapSpy_world_surface.lap("world_surface:662")
	room_fixed = {}
	LapSpy_world_surface.lap("world_surface:663")
	fine_error = ""
	LapSpy_world_surface.lap("world_surface:664")
	heights_path = ""
	LapSpy_world_surface.lap("world_surface:665")
	var spec: Variant = info.get("height_fine", null)
	LapSpy_world_surface.lap("world_surface:666")
	if not spec is Dictionary:
		LapSpy_world_surface.lap("world_surface:667")
		return false
	LapSpy_world_surface.lap("world_surface:668")
	var image: Image = read_fine(folder, spec)
	LapSpy_world_surface.lap("world_surface:669")
	if image == null:
		LapSpy_world_surface.lap("world_surface:670")
		return false
	LapSpy_world_surface.lap("world_surface:671")
	fine = image
	LapSpy_world_surface.lap("world_surface:672")
	fine_info = spec
	LapSpy_world_surface.lap("world_surface:673")
	heights_path = BakeFolder.heights_path(folder)
	LapSpy_world_surface.lap("world_surface:674")
	if WorldPack.exists(heights_path):
		LapSpy_world_surface.lap("world_surface:675")
		var parsed: Variant = BakeFolder.heights_of(folder)
		LapSpy_world_surface.lap("world_surface:676")
		if parsed is Dictionary and parsed.get("rooms") is Dictionary:
			LapSpy_world_surface.lap("world_surface:677")
			room_heights = parsed["rooms"]
			LapSpy_world_surface.lap("world_surface:678")
			room_fixed = parsed["fixed"] if parsed.get("fixed") is Dictionary else {}
			LapSpy_world_surface.lap("world_surface:679")
			space_heights = parsed["spaces"] if parsed.get("spaces") is Dictionary else {}
	LapSpy_world_surface.lap("world_surface:680")
	return true

## The fine grid of `spec` ("height_fine" of world.json) in `folder` as an Image (FORMAT_RH), or null with `fine_error`.
func read_fine(folder: String, spec: Dictionary) -> Image:
	LapSpy_world_surface.lap("world_surface:684")
	var points: int = int(spec.get("points_per_cell", FINE_PER_CELL))
	LapSpy_world_surface.lap("world_surface:685")
	var wide: int = int(spec.get("width", 0))
	LapSpy_world_surface.lap("world_surface:686")
	var deep: int = int(spec.get("height", 0))
	LapSpy_world_surface.lap("world_surface:687")
	if points != FINE_PER_CELL or wide != width * points or deep != height * points:
		LapSpy_world_surface.lap("world_surface:688")
		fine_error = "height_fine does not cover the box at %d points a cell" % FINE_PER_CELL
		LapSpy_world_surface.lap("world_surface:689")
		return null
	LapSpy_world_surface.lap("world_surface:690")
	var read: Dictionary = BakedFile.read(folder, spec, BakedFile.RH, _slot_default(WORLD_FILE_SLOTS, "height_fine"), "zstd")
	LapSpy_world_surface.lap("world_surface:691")
	if read["image"] == null:
		LapSpy_world_surface.lap("world_surface:692")
		fine_error = str(read["reason"])
		LapSpy_world_surface.lap("world_surface:693")
		return null
	LapSpy_world_surface.lap("world_surface:694")
	return read["image"]

## The sea's mask (sea_mask), where sea_mask.json names one of the classes' size; whether it was made from the classes
## file at `classes_path` (sea_mask_current). Missing or mismatched, it is left null and the surface still loads.
func load_sea_mask(folder: String, classes_path: String, class_width: int, class_height: int) -> void:
	LapSpy_world_surface.lap("world_surface:699")
	sea_mask = null
	LapSpy_world_surface.lap("world_surface:700")
	sea_mask_current = false
	LapSpy_world_surface.lap("world_surface:701")
	var spec_path: String = folder.path_join(BakeFolder.SEA_MASK)
	LapSpy_world_surface.lap("world_surface:702")
	if not WorldPack.exists(spec_path):
		LapSpy_world_surface.lap("world_surface:703")
		return
	LapSpy_world_surface.lap("world_surface:704")
	var spec: Variant = WorldPack.read(spec_path)
	LapSpy_world_surface.lap("world_surface:705")
	if not spec is Dictionary or int(spec.get("width", 0)) != class_width or int(spec.get("height", 0)) != class_height:
		LapSpy_world_surface.lap("world_surface:706")
		return
	LapSpy_world_surface.lap("world_surface:707")
	var read: Dictionary = BakedFile.read(folder, spec, BakedFile.R8, _spec_file(spec))
	LapSpy_world_surface.lap("world_surface:708")
	if read["image"] == null:
		LapSpy_world_surface.lap("world_surface:709")
		note(str(read["reason"]))
		LapSpy_world_surface.lap("world_surface:710")
		return
	LapSpy_world_surface.lap("world_surface:711")
	sea_mask = read["image"]
	LapSpy_world_surface.lap("world_surface:712")
	sea_mask_current = FileAccess.get_sha256(classes_path) == str(spec.get("classes_sha256", ""))

func load_land_cells(folder: String) -> bool:
	LapSpy_world_surface.lap("world_surface:715")
	var read_cells: Dictionary = LandCellFacts.read(folder, info.get("land_cells"), info.get("box", {}))
	LapSpy_world_surface.lap("world_surface:716")
	land_cells = read_cells["facts"]
	LapSpy_world_surface.lap("world_surface:717")
	if land_cells == null:
		LapSpy_world_surface.lap("world_surface:718")
		error = "%s: no land cells (%s)" % [folder, read_cells["reason"]]
		LapSpy_world_surface.lap("world_surface:719")
		return false
	LapSpy_world_surface.lap("world_surface:720")
	return true

func load_side_banks(folder: String) -> bool:
	LapSpy_world_surface.lap("world_surface:723")
	side_banks = null
	LapSpy_world_surface.lap("world_surface:724")
	var banks_path: String = WorldPack.twin_of(folder.path_join(BakeFolder.SIDE_BANKS))
	LapSpy_world_surface.lap("world_surface:725")
	if not WorldPack.exists(banks_path):
		LapSpy_world_surface.lap("world_surface:726")
		error = "%s: no side banks (no %s; bake/edge_land/side_banks.py, FEAT.586)" % [folder, banks_path.get_file()]
		LapSpy_world_surface.lap("world_surface:727")
		return false
	LapSpy_world_surface.lap("world_surface:728")
	side_banks = WorldRows.open(banks_path)
	LapSpy_world_surface.lap("world_surface:729")
	return side_banks != null

## One optional file the surface loads without: its reason is kept in `notes` and logged.
func note(reason: String) -> void:
	LapSpy_world_surface.lap("world_surface:733")
	notes.append(reason)
	LapSpy_world_surface.lap("world_surface:734")
	push_warning("WorldSurface: %s" % reason)

## A baked file's bytes (BakeFolder.inflate()), or nothing with `error` set.
func inflate(path: String, size: int) -> PackedByteArray:
	LapSpy_world_surface.lap("world_surface:738")
	var bytes: PackedByteArray = BakeFolder.inflate(path, size)
	LapSpy_world_surface.lap("world_surface:739")
	if bytes.is_empty():
		LapSpy_world_surface.lap("world_surface:740")
		error = "Cannot read %s, or it does not inflate to the %d bytes world.json says" % [path, size]
	LapSpy_world_surface.lap("world_surface:741")
	return bytes

## Makes the textures, once: on the main thread.
func textures() -> void:
	LapSpy_world_surface.lap("world_surface:745")
	if not loaded or height_texture != null:
		LapSpy_world_surface.lap("world_surface:746")
		return
	LapSpy_world_surface.lap("world_surface:747")
	height_texture = ImageTexture.create_from_image(heights)
	LapSpy_world_surface.lap("world_surface:748")
	if ground != null:
		LapSpy_world_surface.lap("world_surface:749")
		ground_texture = ImageTexture.create_from_image(ground)
	LapSpy_world_surface.lap("world_surface:750")
	if classes != null:
		# Mipmaps, so the land's shader can ask how near the water is (a bank rises from it).
		LapSpy_world_surface.lap("world_surface:752")
		if not classes.has_mipmaps():
			LapSpy_world_surface.lap("world_surface:753")
			classes.generate_mipmaps()
		LapSpy_world_surface.lap("world_surface:754")
		classes_texture = ImageTexture.create_from_image(classes)
	LapSpy_world_surface.lap("world_surface:755")
	if sea_mask != null:
		# Mipmaps, so the land's shader can ask how near the sea is (the low shore's sand by height needs it).
		LapSpy_world_surface.lap("world_surface:757")
		if not sea_mask.has_mipmaps():
			LapSpy_world_surface.lap("world_surface:758")
			sea_mask.generate_mipmaps()
		LapSpy_world_surface.lap("world_surface:759")
		sea_mask_texture = ImageTexture.create_from_image(sea_mask)
	LapSpy_world_surface.lap("world_surface:760")
	if _faces != null:
		LapSpy_world_surface.lap("world_surface:761")
		faces_texture = ImageTexture.create_from_image(_faces)
		LapSpy_world_surface.lap("world_surface:762")
		_faces = null

## The heights as baked, which the layout's rooms stand on: `baked`, or `heights` on a surface a test made up.
func baked_heights() -> Image:
	LapSpy_world_surface.lap("world_surface:766")
	return baked if baked != null else heights

func contains(x: int, y: int) -> bool:
	LapSpy_world_surface.lap("world_surface:769")
	return x >= west and x <= east and y >= south and y <= north

## The surface's height at a cell, in world units above the sea, as baked (baked_heights()): the mean of the cell's
## texels, which are all the room's own height where a room shapes the land. The sea's level outside the box. What the
## layout is handed as its land's sampler (LayoutLand.set_land()); the ground the rooms stand on is GroundHeight.at().
func height_at(x: int, y: int) -> float:
	LapSpy_world_surface.lap("world_surface:775")
	if not loaded or not contains(x, y):
		LapSpy_world_surface.lap("world_surface:776")
		return 0.0
	LapSpy_world_surface.lap("world_surface:777")
	return cell_mean(baked_heights(), texels, (x - west) * texels, (north - y) * texels)

## The mean of a cell's texels in a height image, `per` texels a side from texel (i0, j0).
static func cell_mean(image: Image, per: int, i0: int, j0: int) -> float:
	LapSpy_world_surface.lap("world_surface:781")
	var total: float = 0.0
	LapSpy_world_surface.lap("world_surface:782")
	for j: int in range(per):
		LapSpy_world_surface.lap("world_surface:783")
		for i: int in range(per):
			LapSpy_world_surface.lap("world_surface:784")
			total += image.get_pixel(i0 + i, j0 + j).r
	LapSpy_world_surface.lap("world_surface:785")
	return total / (per * per)

## What the land is at a cell (`classes`): forest in r, marsh in g, water in b and roads in a, each the
## share of the cell's texels. Transparent outside the box, or where the surface has no classes.
func class_at(x: int, y: int) -> Color:
	LapSpy_world_surface.lap("world_surface:790")
	if not loaded or classes == null or not contains(x, y) or width <= 0 or height <= 0:
		LapSpy_world_surface.lap("world_surface:791")
		return Color(0, 0, 0, 0)
	LapSpy_world_surface.lap("world_surface:792")
	var across: int = maxi(classes.get_width() / width, 1)
	LapSpy_world_surface.lap("world_surface:793")
	var down: int = maxi(classes.get_height() / height, 1)
	LapSpy_world_surface.lap("world_surface:794")
	var total := Color(0, 0, 0, 0)
	LapSpy_world_surface.lap("world_surface:795")
	for j: int in range(down):
		LapSpy_world_surface.lap("world_surface:796")
		for i: int in range(across):
			LapSpy_world_surface.lap("world_surface:797")
			total += classes.get_pixel(mini((x - west) * across + i, classes.get_width() - 1),
				mini((north - y) * down + j, classes.get_height() - 1))
	LapSpy_world_surface.lap("world_surface:799")
	return total / float(across * down)

## Where a point of the world, in XZ from the window's origin cell, falls on the surface's images:
## the same arithmetic as world_uv() in world_surface.gdshaderinc.
func uv_of(world_xz: Vector2, origin: Vector3i) -> Vector2:
	LapSpy_world_surface.lap("world_surface:804")
	var cell := Vector2(world_xz.x / Grid.SIZE + origin.x, -world_xz.y / Grid.SIZE + origin.y)
	LapSpy_world_surface.lap("world_surface:805")
	return Vector2((cell.x - west + 0.5) / width, (north - cell.y + 0.5) / height)

## The box as the shaders take it: its west and north cells, and its size in cells.
func box_vector() -> Vector4:
	LapSpy_world_surface.lap("world_surface:809")
	return Vector4(west, north, width, height)

## Hands a material what every shader standing on the surface reads: the heights and the box.
func bind(material: ShaderMaterial) -> void:
	LapSpy_world_surface.lap("world_surface:813")
	material.set_shader_parameter("world_height", height_texture)
	LapSpy_world_surface.lap("world_surface:814")
	material.set_shader_parameter("world_box", box_vector())

## Whether height.bin holds the land's detail (world.json `height.detail_baked`): load_file() requires it, so the far land is drawn
## as baked (world_terrain.gdshader land_height_far()).
func detail_baked() -> bool:
	LapSpy_world_surface.lap("world_surface:819")
	var spec: Variant = info.get("height")
	LapSpy_world_surface.lap("world_surface:820")
	return spec is Dictionary and bool((spec as Dictionary).get("detail_baked", false))


static func _collect_input_refs(value: Variant, add_name: Callable, seen_docs: Dictionary, land_dir: String) -> void:
	LapSpy_world_surface.lap("world_surface:824")
	if value is Dictionary:
		LapSpy_world_surface.lap("world_surface:825")
		var dict: Dictionary = value as Dictionary
		LapSpy_world_surface.lap("world_surface:826")
		for field: String in ["file", "document", "runs"]:
			LapSpy_world_surface.lap("world_surface:827")
			var ref: Variant = dict.get(field)
			LapSpy_world_surface.lap("world_surface:828")
			if ref is String and not (ref as String).is_empty():
				LapSpy_world_surface.lap("world_surface:829")
				var name: String = ref as String
				LapSpy_world_surface.lap("world_surface:830")
				add_name.call(name)
				LapSpy_world_surface.lap("world_surface:831")
				if name.ends_with(".json") and not seen_docs.has(name):
					LapSpy_world_surface.lap("world_surface:832")
					seen_docs[name] = true
					LapSpy_world_surface.lap("world_surface:833")
					var doc_path: String = land_dir.path_join(name)
					LapSpy_world_surface.lap("world_surface:834")
					if FileAccess.file_exists(WorldPack.twin_of(doc_path)):
						LapSpy_world_surface.lap("world_surface:835")
						var doc: Variant = WorldPack.read(doc_path)
						LapSpy_world_surface.lap("world_surface:836")
						if doc is Dictionary or doc is Array:
							LapSpy_world_surface.lap("world_surface:837")
							_collect_input_refs(doc, add_name, seen_docs, land_dir)
		LapSpy_world_surface.lap("world_surface:838")
		for inner: Variant in dict.values():
			LapSpy_world_surface.lap("world_surface:839")
			if inner is Dictionary or inner is Array:
				LapSpy_world_surface.lap("world_surface:840")
				_collect_input_refs(inner, add_name, seen_docs, land_dir)
	elif value is Array:
		LapSpy_world_surface.lap("world_surface:842")
		for inner: Variant in value as Array:
			LapSpy_world_surface.lap("world_surface:843")
			if inner is Dictionary or inner is Array:
				LapSpy_world_surface.lap("world_surface:844")
				_collect_input_refs(inner, add_name, seen_docs, land_dir)


static func input_files(land_dir: String) -> PackedStringArray:
	LapSpy_world_surface.lap("world_surface:848")
	if land_dir.is_empty() or not DirAccess.dir_exists_absolute(land_dir):
		LapSpy_world_surface.lap("world_surface:849")
		return PackedStringArray()
	LapSpy_world_surface.lap("world_surface:850")
	var seen: Dictionary = {}
	LapSpy_world_surface.lap("world_surface:851")
	var add_name: Callable = func(name: String) -> void:
		LapSpy_world_surface.lap("world_surface:852")
		if name.is_empty():
			LapSpy_world_surface.lap("world_surface:853")
			return
		LapSpy_world_surface.lap("world_surface:854")
		var path: String = land_dir.path_join(name)
		LapSpy_world_surface.lap("world_surface:855")
		if FileAccess.file_exists(path):
			LapSpy_world_surface.lap("world_surface:856")
			seen[name] = true
		LapSpy_world_surface.lap("world_surface:857")
		if name.ends_with(".json") or name.ends_with(".json.gz"):
			LapSpy_world_surface.lap("world_surface:858")
			var twin_name: String = WorldPack.twin_of(name)
			LapSpy_world_surface.lap("world_surface:859")
			if FileAccess.file_exists(land_dir.path_join(twin_name)):
				LapSpy_world_surface.lap("world_surface:860")
				seen[twin_name] = true
	LapSpy_world_surface.lap("world_surface:861")
	for name: String in BakeFolder.NAMED:
		LapSpy_world_surface.lap("world_surface:862")
		add_name.call(name)
	LapSpy_world_surface.lap("world_surface:863")
	for name: String in [LandCellFacts.FILE, BakeFolder.SIDE_BANKS]:
		LapSpy_world_surface.lap("world_surface:864")
		add_name.call(name)
	LapSpy_world_surface.lap("world_surface:865")
	var seen_docs: Dictionary = {}
	LapSpy_world_surface.lap("world_surface:866")
	var world_doc_path: String = land_dir.path_join(BakeFolder.WORLD)
	LapSpy_world_surface.lap("world_surface:867")
	if FileAccess.file_exists(WorldPack.twin_of(world_doc_path)):
		LapSpy_world_surface.lap("world_surface:868")
		seen_docs[BakeFolder.WORLD] = true
		LapSpy_world_surface.lap("world_surface:869")
		var world_doc: Variant = WorldPack.read(world_doc_path)
		LapSpy_world_surface.lap("world_surface:870")
		if world_doc is Dictionary:
			LapSpy_world_surface.lap("world_surface:871")
			var world_dict: Dictionary = world_doc as Dictionary
			LapSpy_world_surface.lap("world_surface:872")
			for row: Variant in WORLD_FILE_SLOTS:
				LapSpy_world_surface.lap("world_surface:873")
				add_name.call(_section_file(world_dict, WORLD_FILE_SLOTS, str(row[0]), str(row[1])))
			LapSpy_world_surface.lap("world_surface:874")
			var surface: Variant = world_dict.get("surface")
			LapSpy_world_surface.lap("world_surface:875")
			if surface is Dictionary:
				LapSpy_world_surface.lap("world_surface:876")
				var surface_dict: Dictionary = surface as Dictionary
				LapSpy_world_surface.lap("world_surface:877")
				for row: Variant in SURFACE_FILE_SLOTS:
					LapSpy_world_surface.lap("world_surface:878")
					add_name.call(_section_file(surface_dict, SURFACE_FILE_SLOTS, str(row[0]), str(row[1])))
				LapSpy_world_surface.lap("world_surface:879")
				add_name.call(str(surface_dict.get("document", "")))
				LapSpy_world_surface.lap("world_surface:880")
				var paint: Variant = surface_dict.get("paint")
				LapSpy_world_surface.lap("world_surface:881")
				if paint is Dictionary:
					LapSpy_world_surface.lap("world_surface:882")
					add_name.call(_spec_file((paint as Dictionary).get("points"), "file", "paint.bin"))
					LapSpy_world_surface.lap("world_surface:883")
					add_name.call(_spec_file((paint as Dictionary).get("ways"), "file", "paint_ways.bin"))
			LapSpy_world_surface.lap("world_surface:884")
			_collect_input_refs(world_dict, add_name, seen_docs, land_dir)
	LapSpy_world_surface.lap("world_surface:885")
	var sea_doc_path: String = land_dir.path_join(BakeFolder.SEA_MASK)
	LapSpy_world_surface.lap("world_surface:886")
	if FileAccess.file_exists(WorldPack.twin_of(sea_doc_path)):
		LapSpy_world_surface.lap("world_surface:887")
		seen_docs[BakeFolder.SEA_MASK] = true
		LapSpy_world_surface.lap("world_surface:888")
		var sea_doc: Variant = WorldPack.read(sea_doc_path)
		LapSpy_world_surface.lap("world_surface:889")
		if sea_doc is Dictionary:
			LapSpy_world_surface.lap("world_surface:890")
			add_name.call(_spec_file(sea_doc))
			LapSpy_world_surface.lap("world_surface:891")
			_collect_input_refs(sea_doc, add_name, seen_docs, land_dir)
	LapSpy_world_surface.lap("world_surface:892")
	var names: Array = seen.keys()
	LapSpy_world_surface.lap("world_surface:893")
	names.sort()
	LapSpy_world_surface.lap("world_surface:894")
	var out: PackedStringArray = PackedStringArray()
	LapSpy_world_surface.lap("world_surface:895")
	for name: Variant in names:
		LapSpy_world_surface.lap("world_surface:896")
		out.append(str(name))
	LapSpy_world_surface.lap("world_surface:897")
	return out
