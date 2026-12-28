class_name FloorPictureJob
extends PlanJob

const BUDGET: StringName = &"floor.picture"

var numbers: Dictionary = {}
var shelf: FloorPictureShelf = null
var picture: FloorPicture = null
var digest: String = ""
var data: FloorPictureData = null
var shared: FloorTextures = null
var sent_late: bool = false
var _gate := Mutex.new()
var _state := Mutex.new()
var _done: bool = false

static func begin(plans: RoomPlans, deferred: bool, catalogue: MapCatalogue, ground: RoomFloor) -> FloorPicture:
	if plans == null:
		return null
	return begin_held(plans, deferred, catalogue, numbers_of(catalogue, ground))

static func begin_held(plans: RoomPlans, deferred: bool, catalogue: MapCatalogue, held: Dictionary) -> FloorPicture:
	if plans == null or not FloorNumbers.needs_picture(held):
		return null
	var job := FloorPictureJob.new(held, FloorPictureShelf.of(catalogue), FloorPicture.new())
	if deferred:
		plans.collect(job)
	else:
		plans.late_picture(job)
	return job.picture

static func numbers_of(catalogue: MapCatalogue, ground: RoomFloor) -> Dictionary:
	return FloorNumbers.numbers_as_drawn(ground, RoomFloors.of(catalogue, ground.id) if catalogue != null else "")

static func work_out(job: FloorPictureJob) -> void:
	job.compute(false)

func _init(held: Dictionary = {}, held_shelf: FloorPictureShelf = null, made: FloorPicture = null) -> void:
	numbers = held
	shelf = held_shelf
	picture = made

func laned() -> bool:
	return false

func compute(_frozen: bool) -> void:
	_gate.lock()
	if not finished():
		digest = FloorNumbers.digest(numbers)
		shared = shelf.find(digest)
		if shared == null:
			data = shelf.reader.read(digest)
		_state.lock()
		_done = true
		_state.unlock()
	_gate.unlock()

func finished() -> bool:
	_state.lock()
	var held: bool = _done
	_state.unlock()
	return held

func usable() -> bool:
	return finished()

func lay_order() -> int:
	return 0

func budget() -> StringName:
	return BUDGET

func lay(_view: MapRoomView, _shift: int) -> int:
	var textures: FloorTextures = shared
	if textures == null and data != null and not data.needs_none():
		textures = shelf.upload(data)
	picture.settle(textures, data)
	data = null
	return 0
