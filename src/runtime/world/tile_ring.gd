class_name TileRing
extends RefCounted

const UNSET := Vector2i(-2147483648, -2147483648)

class Inflate:
	extends RefCounted
	var read: Callable
	var source: Object
	var tile: Vector2i
	var images: Array[Image] = []
	var argument: Variant = null
	var with_argument: bool = false
	var first: int = 0
	var count: int = -1

	func _init(reader: Callable, at: Vector2i, extra: Variant = null, has_extra: bool = false) -> void:
		read = reader
		source = reader.get_object()
		tile = at
		argument = extra
		with_argument = has_extra

	func run() -> void:
		images = read.call(tile, argument) if with_argument else read.call(tile)

class Upload:
	extends RefCounted
	var tile: Vector2i
	var images: Array[Image] = []
	var next: int = 0
	var last: int = 0
	var argument: Variant = null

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
var _renewed: Dictionary[Vector2i, Vector2i] = {}
var _taken: Dictionary[Vector2i, Variant] = {}
var _upload: Upload = null
var layers_a_frame: int = 0
var last_pushed: int = 0
var pushed_total: int = 0
var pushed_usec: int = 0
var keeps: bool = true
var wanted: Callable
var _task: int = -1
var _job: Inflate = null
var _key: String = ""

func _init(ring_tiles: int, array: Texture2DArray, first_layer: int, layers_a_tile: int, has: Callable, read: Callable, layers_per_frame: int = 0,
		keep_pictures: bool = true) -> void:
	ring = ring_tiles
	layers_a_frame = layers_per_frame
	keeps = keep_pictures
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
				if keeps and _shown.has(was):
					dropped[was] = _shown[was]
				_shown.erase(was)
				_settled.erase(was)
				_renewed.erase(was)
				_taken.erase(was)
				if _upload != null and _upload.tile == was:
					_upload = null
				renamed = true
			held &= ~(1 << slot_index(tile))
			_named[slot] = tile
	if not dropped.is_empty():
		_dropped = dropped

func renew(tile: Vector2i, first_layer: int = 0, count: int = -1) -> void:
	if not inside(tile) or not _settled.has(tile) or not _has.call(tile):
		return
	_renewed[tile] = Vector2i(first_layer, count)
	_settled.erase(tile)

func shown_with(tile: Vector2i) -> Variant:
	return _taken.get(tile)

func uploading() -> bool:
	return _upload != null

func step(near: Vector2i) -> bool:
	if _upload != null:
		return _push(_upload)
	if _task >= 0:
		if not Workers.is_done(_task):
			return false
		var job: Inflate = _job
		settle()
		return _show(job)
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
		var kept := Inflate.new(_read, best)
		kept.images = images
		return _show(kept)
	var job: Inflate = Inflate.new(_read, best, wanted.call(best), true) if wanted.is_valid() else Inflate.new(_read, best)
	var range_: Vector2i = _renewed.get(best, Vector2i(0, -1))
	_renewed.erase(best)
	job.first = range_.x
	job.count = range_.y
	var task: int = Workers.start(func() -> void: job.run(), _key, true, "TileRing tile", true)
	if task >= 0:
		_task = task
		_job = job
	return false

func _show(job: Inflate) -> bool:
	var tile: Vector2i = job.tile
	if not inside(tile) or _named.get(slot_of(tile, ring), UNSET) != tile:
		return false
	if job.images.size() != pictures:
		_settled[tile] = true
		return false
	var upload := Upload.new()
	upload.tile = tile
	upload.images = job.images
	upload.next = job.first
	upload.last = pictures if job.count < 0 else mini(pictures, job.first + job.count)
	upload.argument = job.argument
	_upload = upload
	return _push(upload)

func _push(upload: Upload) -> bool:
	var tile: Vector2i = upload.tile
	var base: int = base_layer + slot_index(tile) * pictures
	var left: int = layers_a_frame if layers_a_frame > 0 else pictures
	last_pushed = 0
	var started: int = Time.get_ticks_usec()
	while upload.next < upload.last and left > 0:
		texture.update_layer(upload.images[upload.next], base + upload.next)
		upload.next += 1
		left -= 1
		last_pushed += 1
		pushed_total += 1
	pushed_usec += Time.get_ticks_usec() - started
	if upload.next < upload.last:
		return false
	_upload = null
	_settled[tile] = true
	_shown[tile] = upload.images if keeps else []
	_taken[tile] = upload.argument
	held |= 1 << slot_index(tile)
	return true

func fill() -> void:
	settle()
	var limit: int = layers_a_frame
	layers_a_frame = 0
	if _upload != null:
		_push(_upload)
	for slot: Vector2i in _named:
		var tile: Vector2i = _named[slot]
		if not _settled.has(tile):
			var job: Inflate = Inflate.new(_read, tile, wanted.call(tile), true) if wanted.is_valid() else Inflate.new(_read, tile)
			var range_: Vector2i = _renewed.get(tile, Vector2i(0, -1))
			_renewed.erase(tile)
			job.first = range_.x
			job.count = range_.y
			if _has.call(tile):
				job.run()
			_show(job)
	layers_a_frame = limit

func settled_all() -> bool:
	if _upload != null:
		return false
	for slot: Vector2i in _named:
		if not _settled.has(_named[slot]):
			return false
	return not _named.is_empty()

func busy() -> bool:
	return _task >= 0 or _upload != null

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
