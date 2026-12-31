class_name FloorPictureShelf
extends RefCounted
const LapSpy = preload("res://tools/lap_spy.gd")

const META: StringName = &"floor_picture_shelf"
const OWNER: StringName = &"floor.picture"

var reader: FloorPictures = null
var _lock := Mutex.new()
var _live: Dictionary[String, WeakRef] = {}
var _bytes: int = 0
var _made: int = 0

static func of(catalogue: Object) -> FloorPictureShelf:
	LapSpy.lap("floor_picture_shelf:14")
	if catalogue == null:
		LapSpy.lap("floor_picture_shelf:15")
		return FloorPictureShelf.new(FloorPictures.new())
	LapSpy.lap("floor_picture_shelf:16")
	if not catalogue.has_meta(META):
		LapSpy.lap("floor_picture_shelf:17")
		catalogue.set_meta(META, FloorPictureShelf.new(FloorPictures.of(catalogue)))
	LapSpy.lap("floor_picture_shelf:18")
	return catalogue.get_meta(META) as FloorPictureShelf

func _init(source: FloorPictures = null) -> void:
	LapSpy.lap("floor_picture_shelf:21")
	reader = source

func find(digest: String) -> FloorTextures:
	LapSpy.lap("floor_picture_shelf:24")
	_lock.lock()
	LapSpy.lap("floor_picture_shelf:25")
	var held: WeakRef = _live.get(digest)
	LapSpy.lap("floor_picture_shelf:26")
	var found: FloorTextures = held.get_ref() as FloorTextures if held != null else null
	LapSpy.lap("floor_picture_shelf:27")
	_lock.unlock()
	LapSpy.lap("floor_picture_shelf:28")
	return found

func upload(data: FloorPictureData) -> FloorTextures:
	LapSpy.lap("floor_picture_shelf:31")
	assert(Threads.main(), "FloorPictureShelf.upload: textures are made on the main thread")
	LapSpy.lap("floor_picture_shelf:32")
	var existing: FloorTextures = find(data.digest)
	LapSpy.lap("floor_picture_shelf:33")
	if existing != null:
		LapSpy.lap("floor_picture_shelf:34")
		return existing
	LapSpy.lap("floor_picture_shelf:35")
	var made := FloorTextures.new()
	LapSpy.lap("floor_picture_shelf:36")
	made.shelf = self
	LapSpy.lap("floor_picture_shelf:37")
	made.digest = data.digest
	LapSpy.lap("floor_picture_shelf:38")
	made.flags = data.flags
	LapSpy.lap("floor_picture_shelf:39")
	made.kinds = data.kinds
	LapSpy.lap("floor_picture_shelf:40")
	made.colours = data.colours
	LapSpy.lap("floor_picture_shelf:41")
	made.bytes = data.bytes()
	LapSpy.lap("floor_picture_shelf:42")
	if data.where != null:
		LapSpy.lap("floor_picture_shelf:43")
		made.where = ImageTexture.create_from_image(data.where)
	LapSpy.lap("floor_picture_shelf:44")
	if data.shade != null:
		LapSpy.lap("floor_picture_shelf:45")
		made.shade = ImageTexture.create_from_image(data.shade)
	LapSpy.lap("floor_picture_shelf:46")
	_lock.lock()
	LapSpy.lap("floor_picture_shelf:47")
	_live[data.digest] = weakref(made)
	LapSpy.lap("floor_picture_shelf:48")
	_bytes += made.bytes
	LapSpy.lap("floor_picture_shelf:49")
	_made += 1
	LapSpy.lap("floor_picture_shelf:50")
	_lock.unlock()
	LapSpy.lap("floor_picture_shelf:51")
	GpuReadback.charge(OWNER, made.bytes)
	LapSpy.lap("floor_picture_shelf:52")
	return made

func release(digest: String, freed: int) -> void:
	LapSpy.lap("floor_picture_shelf:55")
	_lock.lock()
	LapSpy.lap("floor_picture_shelf:56")
	var held: WeakRef = _live.get(digest)
	LapSpy.lap("floor_picture_shelf:57")
	if held != null and held.get_ref() == null:
		LapSpy.lap("floor_picture_shelf:58")
		_live.erase(digest)
	LapSpy.lap("floor_picture_shelf:59")
	_bytes -= freed
	LapSpy.lap("floor_picture_shelf:60")
	_lock.unlock()

func live_bytes() -> int:
	LapSpy.lap("floor_picture_shelf:63")
	_lock.lock()
	LapSpy.lap("floor_picture_shelf:64")
	var total: int = _bytes
	LapSpy.lap("floor_picture_shelf:65")
	_lock.unlock()
	LapSpy.lap("floor_picture_shelf:66")
	return total

func live_count() -> int:
	LapSpy.lap("floor_picture_shelf:69")
	_lock.lock()
	LapSpy.lap("floor_picture_shelf:70")
	var total: int = 0
	LapSpy.lap("floor_picture_shelf:71")
	for held: WeakRef in _live.values():
		LapSpy.lap("floor_picture_shelf:72")
		if held.get_ref() != null:
			LapSpy.lap("floor_picture_shelf:73")
			total += 1
	LapSpy.lap("floor_picture_shelf:74")
	_lock.unlock()
	LapSpy.lap("floor_picture_shelf:75")
	return total

func made_count() -> int:
	LapSpy.lap("floor_picture_shelf:78")
	_lock.lock()
	LapSpy.lap("floor_picture_shelf:79")
	var total: int = _made
	LapSpy.lap("floor_picture_shelf:80")
	_lock.unlock()
	LapSpy.lap("floor_picture_shelf:81")
	return total
