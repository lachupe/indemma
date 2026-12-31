class_name FloorPictureShelf
extends RefCounted
const LapSpy_floor_picture_shelf = preload("res://tools/lap_spy.gd")

const META: StringName = &"floor_picture_shelf"
const OWNER: StringName = &"floor.picture"

var reader: FloorPictures = null
var _lock := Mutex.new()
var _live: Dictionary[String, WeakRef] = {}
var _bytes: int = 0
var _made: int = 0

static func of(catalogue: Object) -> FloorPictureShelf:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:14")
	if catalogue == null:
		LapSpy_floor_picture_shelf.lap("floor_picture_shelf:15")
		return FloorPictureShelf.new(FloorPictures.new())
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:16")
	if not catalogue.has_meta(META):
		LapSpy_floor_picture_shelf.lap("floor_picture_shelf:17")
		catalogue.set_meta(META, FloorPictureShelf.new(FloorPictures.of(catalogue)))
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:18")
	return catalogue.get_meta(META) as FloorPictureShelf

func _init(source: FloorPictures = null) -> void:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:21")
	reader = source

func find(digest: String) -> FloorTextures:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:24")
	_lock.lock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:25")
	var held: WeakRef = _live.get(digest)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:26")
	var found: FloorTextures = held.get_ref() as FloorTextures if held != null else null
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:27")
	_lock.unlock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:28")
	return found

func upload(data: FloorPictureData) -> FloorTextures:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:31")
	assert(Threads.main(), "FloorPictureShelf.upload: textures are made on the main thread")
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:32")
	var existing: FloorTextures = find(data.digest)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:33")
	if existing != null:
		LapSpy_floor_picture_shelf.lap("floor_picture_shelf:34")
		return existing
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:35")
	var made := FloorTextures.new()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:36")
	made.shelf = self
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:37")
	made.digest = data.digest
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:38")
	made.flags = data.flags
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:39")
	made.kinds = data.kinds
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:40")
	made.colours = data.colours
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:41")
	made.bytes = data.bytes()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:42")
	if data.where != null:
		LapSpy_floor_picture_shelf.lap("floor_picture_shelf:43")
		made.where = ImageTexture.create_from_image(data.where)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:44")
	if data.shade != null:
		LapSpy_floor_picture_shelf.lap("floor_picture_shelf:45")
		made.shade = ImageTexture.create_from_image(data.shade)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:46")
	_lock.lock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:47")
	_live[data.digest] = weakref(made)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:48")
	_bytes += made.bytes
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:49")
	_made += 1
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:50")
	_lock.unlock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:51")
	GpuReadback.charge(OWNER, made.bytes)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:52")
	return made

func release(digest: String, freed: int) -> void:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:55")
	_lock.lock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:56")
	var held: WeakRef = _live.get(digest)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:57")
	if held != null and held.get_ref() == null:
		LapSpy_floor_picture_shelf.lap("floor_picture_shelf:58")
		_live.erase(digest)
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:59")
	_bytes -= freed
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:60")
	_lock.unlock()

func live_bytes() -> int:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:63")
	_lock.lock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:64")
	var total: int = _bytes
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:65")
	_lock.unlock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:66")
	return total

func live_count() -> int:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:69")
	_lock.lock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:70")
	var total: int = 0
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:71")
	for held: WeakRef in _live.values():
		LapSpy_floor_picture_shelf.lap("floor_picture_shelf:72")
		if held.get_ref() != null:
			LapSpy_floor_picture_shelf.lap("floor_picture_shelf:73")
			total += 1
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:74")
	_lock.unlock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:75")
	return total

func made_count() -> int:
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:78")
	_lock.lock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:79")
	var total: int = _made
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:80")
	_lock.unlock()
	LapSpy_floor_picture_shelf.lap("floor_picture_shelf:81")
	return total
