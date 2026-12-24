class_name LandPlace
extends RefCounted

const RING: int = 3
const LAYERS_A_FRAME: int = 2
const PALETTE_SLOTS: int = 27
const GROUND_ROWS: int = 28
const UNUSED: int = 255
const STANDING_TOLERANCE: float = 1.0 / 32.0

var file: LandPlaceFile
var tiles: TileRing
var texture: Texture2DArray
var on: bool = true
var _map: WeakRef = null
var _policy: DiscoveryPolicy = null
var _generation: int = -1
var _configured: int = -1
var _revision: int = -1
var _near := Vector2i.ZERO
var _check: bool = false
var _memo: Dictionary[int, bool] = {}
var _logged: Dictionary[int, bool] = {}
var _room_pairs: Dictionary[String, PackedInt32Array] = {}
var _room_minis: Dictionary[String, PackedInt32Array] = {}
var _standing: Dictionary[StringName, Dictionary] = {}

static func field_offset(world_origin: Vector2) -> Vector2:
	return Vector2(world_origin.x * 16.0, -world_origin.y * 16.0)

static func tile_of(field: Vector2) -> Vector2i:
	return Vector2i(floori(field.x / float(LandPlaceFile.TILE_UNITS)), floori(field.y / float(LandPlaceFile.TILE_UNITS)))

static func open(folder: String) -> LandPlace:
	if not LandPlaceFile.exists(folder):
		push_warning("LandPlace: no %s in %s: the near land draws from the far levels (%s)" % [LandPlaceFile.NAME, folder, LandPlaceFile.WRITER])
		return null
	var read: LandPlaceFile = LandPlaceFile.open(folder)
	if read == null:
		return null
	var place := LandPlace.new()
	place.file = read
	var blank := Image.create_empty(read.side, read.side, false, Image.FORMAT_RGBA8)
	place.texture = TileRing.blank_array(blank, RING * RING * read.layers)
	place.tiles = TileRing.new(RING, place.texture, 0, read.layers, read.has_at, place.compose, LAYERS_A_FRAME, false)
	place.tiles.wanted = place._wanted_for
	return place

func compose(tile: Vector2i, laid: PackedInt32Array) -> Array[Image]:
	return file.composed(tile, laid)

func follow(centre: Vector2, world_origin: Vector2) -> void:
	_near = tile_of(centre + field_offset(world_origin))
	tiles.follow(_near - Vector2i(RING / 2, RING / 2))

func learn(catalogue: MapCatalogue) -> void:
	if catalogue == null:
		return
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var generation: int = catalogue.layout.version if catalogue.layout != null else 0
	var whole: bool = false
	if _map == null or _map.get_ref() != catalogue or generation != _generation:
		_map = weakref(catalogue)
		_generation = generation
		_index(catalogue)
		whole = true
	if policy != _policy or policy.configured_at != _configured or policy.map_revision < _revision:
		whole = true
	elif policy.map_revision == _revision and not whole:
		return
	_policy = policy
	if whole:
		_memo.clear()
	else:
		for change: Array in policy.changes_since(_revision):
			var room: String = str(change[2])
			for index: int in _room_pairs.get(room, PackedInt32Array()):
				_memo.erase(_key(LandPlaceFile.KIND_PAIR, index))
			for index: int in _room_minis.get(room, PackedInt32Array()):
				_memo.erase(_key(LandPlaceFile.KIND_MINIATURE, index))
	_revision = policy.map_revision
	_configured = policy.configured_at
	_check = true

func step() -> void:
	if tiles.step(_near):
		_check = true
	_renew_stale()

func bind(material: ShaderMaterial) -> void:
	var held_slots := PackedInt32Array()
	held_slots.resize(PALETTE_SLOTS * 4)
	held_slots.fill(-1)
	for y: int in range(RING):
		for x: int in range(RING):
			var tile: Vector2i = tiles.first + Vector2i(x, y)
			if tiles.first == TileRing.UNSET or not file.has_at(tile):
				continue
			var palette: PackedByteArray = file.palette_of(tile)
			var slot: int = tiles.slot_index(tile)
			for n: int in range(palette.size()):
				var id: int = palette[n]
				held_slots[slot * 12 + n] = id if id < GROUND_ROWS else -1
	material.set_shader_parameter("land_place", texture)
	material.set_shader_parameter("place_first", Vector2(tiles.first) if tiles.first != TileRing.UNSET else Vector2.ZERO)
	material.set_shader_parameter("place_held", tiles.held)
	material.set_shader_parameter("place_shape", Vector4(LandPlaceFile.TILE_UNITS, file.apron, file.side, file.layers))
	material.set_shader_parameter("place_more", Vector4(file.tone_texel, file.shares, 1.0 if on else 0.0, 0.0))
	material.set_shader_parameter("place_palette", held_slots)

func key() -> String:
	return "%s/%d/%d" % [tiles.first, tiles.held, 1 if on else 0]

func settled() -> bool:
	if not tiles.settled_all():
		return false
	for slot: int in range(RING * RING):
		var tile: Vector2i = tiles.first + Vector2i(slot % RING, slot / RING)
		if tiles.holds(tile) and file.has_at(tile) and _shown_list(tile) != _wanted_for(tile):
			return false
	return true

func fill() -> void:
	tiles.fill()
	for pass_: int in range(RING * RING):
		_check = true
		if not _renew_stale():
			break
		tiles.fill()

func release() -> void:
	tiles.settle()

func laid_subjects(tile: Vector2i) -> PackedInt32Array:
	return _wanted_for(tile)

func _key(kind: int, subject: int) -> int:
	return kind * 1000000 + subject

func _shown_list(tile: Vector2i) -> PackedInt32Array:
	var shown: Variant = tiles.shown_with(tile)
	if shown is PackedInt32Array:
		var list: PackedInt32Array = shown
		return list
	return PackedInt32Array()

func _wanted_for(tile: Vector2i) -> PackedInt32Array:
	var wanted := PackedInt32Array()
	if _policy == null or _map == null:
		return wanted
	var rows: Array[LandPlaceFile.Patch] = file.patches_of(tile)
	for index: int in range(rows.size()):
		if _is_laid(rows[index].kind, rows[index].subject):
			wanted.append(index)
	return wanted

func _renew_stale() -> bool:
	if not _check:
		return false
	_check = false
	var renewed: bool = false
	for slot: int in range(RING * RING):
		var tile: Vector2i = tiles.first + Vector2i(slot % RING, slot / RING)
		if tiles.first == TileRing.UNSET or not tiles.holds(tile) or not file.has_at(tile):
			continue
		var shown: PackedInt32Array = _shown_list(tile)
		var wanted: PackedInt32Array = _wanted_for(tile)
		if shown == wanted:
			continue
		var rows: Array[LandPlaceFile.Patch] = file.patches_of(tile)
		var touches_miniature: bool = false
		for index: int in _difference(shown, wanted):
			if index < rows.size() and rows[index].kind == LandPlaceFile.KIND_MINIATURE:
				touches_miniature = true
		if touches_miniature:
			tiles.renew(tile)
		else:
			tiles.renew(tile, file.shares + 1, 1)
		renewed = true
	return renewed

static func _difference(a: PackedInt32Array, b: PackedInt32Array) -> PackedInt32Array:
	var out := PackedInt32Array()
	for value: int in a:
		if not b.has(value):
			out.append(value)
	for value: int in b:
		if not a.has(value):
			out.append(value)
	return out

func _is_laid(kind: int, subject: int) -> bool:
	var key: int = _key(kind, subject)
	if _memo.has(key):
		return _memo[key]
	var map: MapCatalogue = _map.get_ref() as MapCatalogue
	var laid: bool = false
	if map != null:
		laid = _pair_laid(map, subject) if kind == LandPlaceFile.KIND_PAIR else _miniature_laid(map, subject)
	_memo[key] = laid
	return laid

func _pair_laid(map: MapCatalogue, index: int) -> bool:
	var pair: LandPlaceFile.Pair = file.pairs[index]
	var known_room: bool = false
	for exit: LandPlaceFile.Exit in pair.exits:
		if not map.rooms.has(exit.from):
			continue
		known_room = true
		if exit.secret:
			if not _policy.way_unknown(map, exit.from, exit.direction):
				return true
		elif _policy.mapped(exit.from):
			return true
	if not known_room:
		_say_missing(LandPlaceFile.KIND_PAIR, index, "pair %s-%s" % [pair.a, pair.b])
	return false

func _miniature_laid(map: MapCatalogue, index: int) -> bool:
	var mini: LandPlaceFile.Miniature = file.miniatures[index]
	var standing: Dictionary = _standing.get(mini.space, {})
	var there: Rect2 = standing.get("rect", Rect2())
	if standing.is_empty() or str(standing.get("terrain", "")) != mini.terrain:
		return false
	if absf(there.position.x - mini.rect.position.x) > STANDING_TOLERANCE or absf(there.position.y - mini.rect.position.y) > STANDING_TOLERANCE \
			or absf(there.size.x - mini.rect.size.x) > STANDING_TOLERANCE or absf(there.size.y - mini.rect.size.y) > STANDING_TOLERANCE:
		return false
	var known_room: bool = false
	for id: String in _members_of(map, mini.space):
		if not map.rooms.has(id):
			continue
		known_room = true
		if _policy.mapped(id):
			return true
	if not known_room:
		_say_missing(LandPlaceFile.KIND_MINIATURE, index, "miniature %s" % mini.space)
	return false

func _say_missing(kind: int, subject: int, what: String) -> void:
	var key: int = _key(kind, subject)
	if not _logged.has(key):
		_logged[key] = true
		push_warning("LandPlace: %s has no room in the map and is not laid" % what)

static func _members_of(map: MapCatalogue, space: StringName) -> Array[String]:
	var members: Array[String] = []
	if map.layout != null:
		for id: Variant in TypedRead.arr(map.layout.space(space), "members"):
			members.append(str(id))
	return members

func _index(map: MapCatalogue) -> void:
	_room_pairs.clear()
	_room_minis.clear()
	_standing.clear()
	_logged.clear()
	for index: int in range(file.pairs.size()):
		var pair: LandPlaceFile.Pair = file.pairs[index]
		var rooms: Array[String] = [pair.a, pair.b]
		for exit: LandPlaceFile.Exit in pair.exits:
			rooms.append(exit.from)
		for room: String in rooms:
			var held: PackedInt32Array = _room_pairs.get(room, PackedInt32Array())
			if not held.has(index):
				held.append(index)
			_room_pairs[room] = held
	for index: int in range(file.miniatures.size()):
		for room: String in _members_of(map, file.miniatures[index].space):
			var held: PackedInt32Array = _room_minis.get(room, PackedInt32Array())
			held.append(index)
			_room_minis[room] = held
	if map.layout != null:
		for row: Dictionary in LandRead.standing_miniatures(map.layout):
			_standing[row["space"]] = row
