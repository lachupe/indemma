class_name FloorPictureShelf
extends RefCounted

const META: StringName = &"floor_picture_shelf"
const OWNER: StringName = &"floor.picture"

var reader: FloorPictures = null
var _lock := Mutex.new()
var _live: Dictionary[String, WeakRef] = {}
var _bytes: int = 0
var _made: int = 0
var _skipped: int = 0

static func of(catalogue: Object) -> FloorPictureShelf:
	if catalogue == null:
		return FloorPictureShelf.new(FloorPictures.new())
	if not catalogue.has_meta(META):
		catalogue.set_meta(META, FloorPictureShelf.new(FloorPictures.of(catalogue)))
	return catalogue.get_meta(META) as FloorPictureShelf

func _init(source: FloorPictures = null) -> void:
	reader = source

func find(digest: String) -> FloorTextures:
	_lock.lock()
	var held: WeakRef = _live.get(digest)
	var found: FloorTextures = held.get_ref() as FloorTextures if held != null else null
	_lock.unlock()
	return found

func upload(data: FloorPictureData) -> FloorTextures:
	assert(Threads.main(), "FloorPictureShelf.upload: textures are made on the main thread")
	var existing: FloorTextures = find(data.digest)
	if existing != null:
		return existing
	var made := FloorTextures.new()
	made.shelf = self
	made.digest = data.digest
	made.flags = data.flags
	made.kinds = data.kinds
	made.colours = data.colours
	made.bytes = data.bytes()
	if data.where != null:
		made.where = ImageTexture.create_from_image(data.where)
	if data.shade != null:
		made.shade = ImageTexture.create_from_image(data.shade)
	_lock.lock()
	_live[data.digest] = weakref(made)
	_bytes += made.bytes
	_made += 1
	_lock.unlock()
	GpuReadback.charge(OWNER, made.bytes)
	return made

func release(gone: FloorTextures) -> void:
	_lock.lock()
	var held: WeakRef = _live.get(gone.digest)
	var alive: Object = held.get_ref() if held != null else null
	if held != null and (alive == null or alive == gone):
		_live.erase(gone.digest)
	_bytes -= gone.bytes
	_lock.unlock()

func note_skipped() -> void:
	_lock.lock()
	_skipped += 1
	_lock.unlock()

func live_bytes() -> int:
	_lock.lock()
	var total: int = _bytes
	_lock.unlock()
	return total

func live_count() -> int:
	_lock.lock()
	var total: int = 0
	for held: WeakRef in _live.values():
		if held.get_ref() != null:
			total += 1
	_lock.unlock()
	return total

func made_count() -> int:
	_lock.lock()
	var total: int = _made
	_lock.unlock()
	return total

func skipped() -> int:
	_lock.lock()
	var total: int = _skipped
	_lock.unlock()
	return total
