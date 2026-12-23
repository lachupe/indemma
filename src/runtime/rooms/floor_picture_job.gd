class_name FloorPictureJob
extends PlanJob

const BUDGET: StringName = &"floor.picture"

static var _lock := Mutex.new()
static var _skipped: int = 0

var numbers: Dictionary = {}
var pictures: FloorPictures = null
var picture: FloorPicture = null
var digest: String = ""
var data: FloorPictureData = null
var shared: FloorTextures = null
var computed: bool = false
var gave_up: bool = false

static func begin(plans: RoomPlans, catalogue: MapCatalogue, ground: RoomFloor) -> FloorPicture:
	if plans == null:
		return null
	var held: Dictionary = numbers_of(ground)
	if not FloorNumbers.needs_picture(held):
		return null
	var job := FloorPictureJob.new(held, FloorPictures.of(catalogue), FloorPicture.new())
	plans.collect(job)
	return job.picture

static func numbers_of(ground: RoomFloor) -> Dictionary:
	return FloorNumbers.numbers_of_ground_record_before_dressing(ground)

static func skipped() -> int:
	_lock.lock()
	var total: int = _skipped
	_lock.unlock()
	return total

func _init(held: Dictionary = {}, source: FloorPictures = null, made: FloorPicture = null) -> void:
	numbers = held
	pictures = source
	picture = made

func laned() -> bool:
	return false

func compute(_frozen: bool) -> void:
	if gave_up:
		return
	digest = FloorNumbers.digest(numbers)
	shared = FloorTextures.find(digest)
	if shared == null and pictures != null:
		data = pictures.read(digest)
	computed = true

func usable() -> bool:
	return computed

func lay_order() -> int:
	return 0

func budget() -> StringName:
	return BUDGET

func lay(_view: MapRoomView, _shift: int) -> int:
	var textures: FloorTextures = shared
	if textures == null and data != null and not data.needs_none():
		textures = FloorTextures.upload(data)
	picture.settle(textures, data)
	return 0

func reset(_kit: Dictionary) -> PlanJob:
	var again := FloorPictureJob.new(numbers, pictures, picture)
	again.gave_up = true
	again.computed = true
	_lock.lock()
	_skipped += 1
	_lock.unlock()
	return again
