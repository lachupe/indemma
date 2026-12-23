class_name FloorTextures
extends RefCounted

const OWNER: StringName = &"floor.picture"

static var _lock := Mutex.new()
static var _live: Dictionary[String, WeakRef] = {}
static var _bytes: int = 0
static var _made: int = 0

var digest: String = ""
var flags: int = 0
var kinds := PackedInt32Array()
var colours := PackedColorArray()
var where: ImageTexture = null
var shade: ImageTexture = null
var bytes: int = 0

static func find(key: String) -> FloorTextures:
	_lock.lock()
	var held: WeakRef = _live.get(key)
	var found: FloorTextures = held.get_ref() as FloorTextures if held != null else null
	_lock.unlock()
	return found

static func upload(data: FloorPictureData) -> FloorTextures:
	assert(Threads.main(), "FloorTextures.upload: textures are made on the main thread")
	var existing: FloorTextures = find(data.digest)
	if existing != null:
		return existing
	var made := FloorTextures.new()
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

static func live_bytes() -> int:
	_lock.lock()
	var total: int = _bytes
	_lock.unlock()
	return total

static func live_count() -> int:
	_lock.lock()
	var total: int = 0
	for held: WeakRef in _live.values():
		if held.get_ref() != null:
			total += 1
	_lock.unlock()
	return total

static func made_count() -> int:
	_lock.lock()
	var total: int = _made
	_lock.unlock()
	return total

func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE or digest.is_empty():
		return
	_lock.lock()
	var held: WeakRef = _live.get(digest)
	var alive: Object = held.get_ref() if held != null else null
	if held != null and (alive == null or alive == self):
		_live.erase(digest)
	_bytes -= bytes
	_lock.unlock()
