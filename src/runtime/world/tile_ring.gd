class_name TileRing
extends RefCounted

const UNSET := Vector2i(-2147483648, -2147483648)

class Inflate:
	extends RefCounted
	var read: Callable
	var source: Object
	var tile: Vector2i
	var images: Array[Image] = []

	func _init(reader: Callable, at: Vector2i) -> void:
		read = reader
		source = reader.get_object()
		tile = at

	func run() -> void:
		images = read.call(tile)

var ring: int = 3
var pictures: int = 1
var texture: Texture2DArray
var base_layer: int = 0
var first := UNSET
var held: int = 0
var renamed: bool = false
var _has: Callable
var _read: Callable
var _named: Dictionary[Vector2i, Vector2i] = {}
var _settled: Dictionary[Vector2i, bool] = {}
var _shown: Dictionary[Vector2i, Array] = {}
var _dropped: Dictionary[Vector2i, Array] = {}
var _task: int = -1
var _job: Inflate = null
var _key: String = ""

func _init(ring_tiles: int, array: Texture2DArray, first_layer: int, layers_a_tile: int, has: Callable, read: Callable) -> void:
	ring = ring_tiles
	pictures = layers_a_tile
	texture = array
	base_layer = first_layer
	_has = has
	_read = read
	_key = Workers.key_of(read)

static func blank_array(blank: Image, layers: int) -> Texture2DArray:
	var images: Array[Image] = []
	for n: int in range(layers):
		images.append(blank)
	var array := Texture2DArray.new()
	array.create_from_images(images)
	return array

static func slot_of(tile: Vector2i, ring_tiles: int) -> Vector2i:
	return Vector2i(posmod(tile.x, ring_tiles), posmod(tile.y, ring_tiles))

func slot_index(tile: Vector2i) -> int:
	var slot: Vector2i = slot_of(tile, ring)
	return slot.y * ring + slot.x

func inside(tile: Vector2i) -> bool:
	return first != UNSET and tile.x >= first.x and tile.y >= first.y and tile.x < first.x + ring and tile.y < first.y + ring

func holds(tile: Vector2i) -> bool:
	return inside(tile) and _named.get(slot_of(tile, ring), UNSET) == tile and _settled.has(tile)

func holds_tiles(low: Vector2i, high: Vector2i) -> bool:
	for y: int in range(low.y, high.y + 1):
		for x: int in range(low.x, high.x + 1):
			if not holds(Vector2i(x, y)):
				return false
	return true

func follow(new_first: Vector2i) -> void:
	if new_first == first:
		return
	first = new_first
	var dropped: Dictionary[Vector2i, Array] = {}
	for y: int in range(ring):
		for x: int in range(ring):
			var tile := first + Vector2i(x, y)
			var slot: Vector2i = slot_of(tile, ring)
			var was: Vector2i = _named.get(slot, UNSET)
			if was == tile:
				continue
			if was != UNSET:
				if _shown.has(was):
					dropped[was] = _shown[was]
				_shown.erase(was)
				_settled.erase(was)
				renamed = true
			held &= ~(1 << slot_index(tile))
			_named[slot] = tile
	if not dropped.is_empty():
		_dropped = dropped

func step(near: Vector2i) -> bool:
	if _task >= 0:
		if not Workers.is_done(_task):
			return false
		var job: Inflate = _job
		settle()
		return _show(job.tile, job.images)
	var best := UNSET
	var best_d: int = 0
	for slot: Vector2i in _named:
		var tile: Vector2i = _named[slot]
		if _settled.has(tile):
			continue
		if not _has.call(tile):
			_settled[tile] = true
			continue
		var d: int = (tile - near).length_squared()
		if best == UNSET or d < best_d:
			best = tile
			best_d = d
	if best == UNSET:
		return false
	if _dropped.has(best):
		var images: Array[Image] = []
		images.assign(_dropped[best])
		_dropped.erase(best)
		return _show(best, images)
	var job := Inflate.new(_read, best)
	var task: int = Workers.start(func() -> void: job.run(), _key, true, "TileRing tile", true)
	if task >= 0:
		_task = task
		_job = job
	return false

func _show(tile: Vector2i, images: Array[Image]) -> bool:
	if not inside(tile) or _named.get(slot_of(tile, ring), UNSET) != tile:
		return false
	_settled[tile] = true
	if images.size() != pictures:
		return false
	var base: int = base_layer + slot_index(tile) * pictures
	for n: int in range(pictures):
		texture.update_layer(images[n], base + n)
	_shown[tile] = images
	held |= 1 << slot_index(tile)
	return true

func fill() -> void:
	settle()
	for slot: Vector2i in _named:
		var tile: Vector2i = _named[slot]
		if not _settled.has(tile):
			var images: Array[Image] = []
			if _has.call(tile):
				images = _read.call(tile)
			_show(tile, images)

func settled_all() -> bool:
	for slot: Vector2i in _named:
		if not _settled.has(_named[slot]):
			return false
	return not _named.is_empty()

func busy() -> bool:
	return _task >= 0

func settle() -> void:
	if _task >= 0:
		Workers.wait(_task, _key)
		Workers.forget(_task)
		_task = -1
		_job = null

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _task >= 0:
		Workers.wait(_task, _key)
		Workers.forget(_task)
