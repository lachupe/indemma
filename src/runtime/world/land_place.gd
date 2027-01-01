class_name LandPlace
extends RefCounted

const RING: int = 3
const LAYERS_A_FRAME: int = 2
const PALETTE_SLOTS: int = 27
const UNUSED: int = 255
const LIT_ALPHA: int = 13
const STANDING_TOLERANCE: float = 1.0 / 32.0

var file: LandPlaceFile
var tiles: TileRing
var texture: Texture2DArray
var on: bool = true
var rooms: bool = true:
	set(value):
		if value != rooms:
			rooms = value
			_lit.clear()
			_check = true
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
var _grounds: Image = null
var _west: int = 0
var _north: int = 0
var _lit: Dictionary[Vector2i, PackedByteArray] = {}

class Ask:
	extends RefCounted
	var laid := PackedInt32Array()
	var lit := PackedByteArray()

	func same(other: Ask) -> bool:
		return other != null and laid == other.laid and lit == other.lit

static func field_offset(world_origin: Vector2) -> Vector2:
	return Vector2(world_origin.x * 16.0, -world_origin.y * 16.0)

static func tile_of(field: Vector2) -> Vector2i:
	return Vector2i(floori(field.x / float(LandPlaceFile.TILE_UNITS)), floori(field.y / float(LandPlaceFile.TILE_UNITS)))

static func open(folder: String) -> LandPlace:
	if not LandPlaceFile.exists(folder):
		push_warning("LandPlace: no %s in %s: the near land draws from the far levels (%s)" % [LandPlaceFile.PART_NAME % 0, folder, LandPlaceFile.WRITER])
		return null
	var read: LandPlaceFile = LandPlaceFile.open(folder)
	if read == null:
		return null
	var place := LandPlace.new()
	place.file = read
	var blank := Image.create_empty(read.side, read.side, false, Image.FORMAT_RGBA8)
	place.texture = TileRing.blank_array(blank, RING * RING * read.layers)
	place.tiles = TileRing.new(RING, place.texture, 0, read.layers, read.has_at, place.compose, LAYERS_A_FRAME, false)
	place.tiles.wanted = place.asked
	place.tiles.span = place.span_of
	return place

func compose(tile: Vector2i, ask: Ask) -> Array[Image]:
	return file.composed(tile, ask.laid, ask.lit)

func set_grounds(image: Image, west: int, north: int) -> void:
	if image == _grounds and west == _west and north == _north:
		return
	_grounds = image
	_west = west
	_north = north
	_lit.clear()
	_check = true

func lit_changed(cells: Rect2i) -> void:
	for tile: Vector2i in _lit.keys():
		var own := Rect2i(LandPlaceRooms.CELL_UNITS * tile.x - 1 - _west, _north + LandPlaceRooms.CELL_UNITS * tile.y - 1, LandPlaceRooms.LIT_SIDE, LandPlaceRooms.LIT_SIDE)
		if own.intersects(cells):
			_lit.erase(tile)
			_check = true

func _lit_of(tile: Vector2i) -> PackedByteArray:
	if _lit.has(tile):
		return _lit[tile]
	var side: int = LandPlaceRooms.LIT_SIDE
	var lit := PackedByteArray()
	lit.resize(side * side)
	if rooms and _grounds != null:
		for y: int in range(side):
			for x: int in range(side):
				var at := Vector2i(LandPlaceRooms.CELL_UNITS * tile.x - 1 + x - _west, _north + LandPlaceRooms.CELL_UNITS * tile.y - 1 + y)
				if at.x >= 0 and at.y >= 0 and at.x < _grounds.get_width() and at.y < _grounds.get_height() and _grounds.get_pixel(at.x, at.y).a8 >= LIT_ALPHA:
					lit[y * side + x] = 1
	_lit[tile] = lit
	return lit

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
		for index: int in range(file.mouths.size()):
			_memo.erase(_key(LandPlaceFile.KIND_MOUTH, index))
	_revision = policy.map_revision
	_configured = policy.configured_at
	_check = true

func step() -> void:
	if tiles.step(_near):
		_check = true
	_renew_stale()

func bind(material: ShaderMaterial) -> void:
	var palette := PackedInt32Array()
	palette.resize(PALETTE_SLOTS * 4)
	palette.fill(-1)
	var spots := PackedInt32Array()
	spots.resize(PALETTE_SLOTS * 4)
	for y: int in range(RING):
		for x: int in range(RING):
			var tile: Vector2i = tiles.first + Vector2i(x, y)
			if tiles.first == TileRing.UNSET or not file.has_at(tile):
				continue
			var slot: int = tiles.slot_index(tile)
			var materials: PackedByteArray = file.palette_of(tile)
			var kinds: PackedByteArray = file.spots_of(tile)
			for n: int in range(LandPlaceFile.PALETTE_BYTES):
				palette[slot * LandPlaceFile.PALETTE_BYTES + n] = materials[n] if materials[n] != UNUSED else -1
				spots[slot * LandPlaceFile.PALETTE_BYTES + n] = kinds[n] if kinds[n] != UNUSED else 0
	material.set_shader_parameter("land_place", texture)
	material.set_shader_parameter("place_first", Vector2(tiles.first) if tiles.first != TileRing.UNSET else Vector2.ZERO)
	material.set_shader_parameter("place_held", tiles.held if on else 0)
	material.set_shader_parameter("place_shape", Vector4(LandPlaceFile.TILE_UNITS, file.apron, file.side, file.layers))
	material.set_shader_parameter("place_palette", palette)
	material.set_shader_parameter("place_spots", spots)

func key() -> String:
	return "%s/%d/%d" % [tiles.first, tiles.held, 1 if on else 0]

func settled() -> bool:
	if not tiles.settled_all():
		return false
	for slot: int in range(RING * RING):
		var tile: Vector2i = tiles.first + Vector2i(slot % RING, slot / RING)
		if tiles.holds(tile) and file.has_at(tile) and _shown_ask(tile) != null and not asked(tile).same(_shown_ask(tile)):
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
	return asked(tile).laid

func _key(kind: int, subject: int) -> int:
	return kind * 1000000 + subject

func _shown_ask(tile: Vector2i) -> Ask:
	return tiles.shown_with(tile) as Ask

func asked(tile: Vector2i) -> Ask:
	var ask := Ask.new()
	if _policy == null or _map == null:
		return ask
	var has_rooms: bool = false
	var rows: Array[LandPlaceFile.Patch] = file.patches_of(tile)
	for index: int in range(rows.size()):
		has_rooms = has_rooms or rows[index].kind == LandPlaceFile.KIND_ROOMS
		if rows[index].kind != LandPlaceFile.KIND_ROOMS and _is_laid(rows[index].kind, rows[index].subject):
			ask.laid.append(index)
	if has_rooms:
		ask.lit = _lit_of(tile)
	return ask

func _renew_stale() -> bool:
	if not _check:
		return false
	_check = false
	var renewed: bool = false
	for slot: int in range(RING * RING):
		var tile: Vector2i = tiles.first + Vector2i(slot % RING, slot / RING)
		if tiles.first == TileRing.UNSET or not tiles.holds(tile) or not file.has_at(tile):
			continue
		var shown: Ask = _shown_ask(tile)
		var wanted: Ask = asked(tile)
		if shown == null or wanted.same(shown):
			continue
		tiles.renew(tile)
		renewed = true
	return renewed

func span_of(tile: Vector2i, shown: Ask, ask: Ask) -> Vector2i:
	if shown == null:
		return Vector2i(0, LandPlaceFile.LAYERS)
	var rows: Array[LandPlaceFile.Patch] = file.patches_of(tile)
	var first: int = LandPlaceFile.LAYERS
	var last: int = -1
	if shown.lit != ask.lit:
		first = LandPlaceTile.NEAR
		last = LandPlaceTile.FAR
	for index: int in _difference(shown.laid, ask.laid):
		if index < rows.size() and rows[index].kind in [LandPlaceFile.KIND_MINIATURE, LandPlaceFile.KIND_MOUTH]:
			return Vector2i(0, LandPlaceFile.LAYERS)
		first = mini(first, LandPlaceTile.WAYS)
		last = maxi(last, LandPlaceTile.WAYS)
	return Vector2i(first, maxi(last - first + 1, 0))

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
		match kind:
			LandPlaceFile.KIND_PAIR:
				laid = _pair_laid(map, subject)
			LandPlaceFile.KIND_MOUTH:
				laid = _mouth_laid(map, subject)
			_:
				laid = _miniature_laid(map, subject)
	_memo[key] = laid
	return laid

func _pair_laid(map: MapCatalogue, index: int) -> bool:
	var pair: LandPlaceFile.Pair = file.pairs[index]
	var known_room: bool = false
	for exit: LandPlaceFile.Exit in pair.exits:
		if not map.room_table.has(exit.from):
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

func way_known(map: MapCatalogue, key: String) -> bool:
	return not _policy.way_unknown(map, key.get_slice(":", 0), key.get_slice(":", 1))

func _mouth_laid(map: MapCatalogue, index: int) -> bool:
	var key: String = file.mouths[index]
	if not map.room_table.has(key.get_slice(":", 0)):
		_say_missing(LandPlaceFile.KIND_MOUTH, index, "a way of room %s" % key.get_slice(":", 0))
		return false
	return way_known(map, key)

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
		if not map.room_table.has(id):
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
