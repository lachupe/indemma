class_name FloorPictureJob
extends PlanJob
const LapSpy_floor_picture_job = preload("res://tools/lap_spy.gd")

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
	LapSpy_floor_picture_job.lap("floor_picture_job:18")
	if plans == null:
		LapSpy_floor_picture_job.lap("floor_picture_job:19")
		return null
	LapSpy_floor_picture_job.lap("floor_picture_job:20")
	return begin_held(plans, deferred, catalogue, numbers_of(catalogue, ground))

static func begin_held(plans: RoomPlans, deferred: bool, catalogue: MapCatalogue, held: Dictionary) -> FloorPicture:
	LapSpy_floor_picture_job.lap("floor_picture_job:23")
	if plans == null or not FloorNumbers.needs_picture(held):
		LapSpy_floor_picture_job.lap("floor_picture_job:24")
		return null
	LapSpy_floor_picture_job.lap("floor_picture_job:25")
	var job := FloorPictureJob.new(held, FloorPictureShelf.of(catalogue), FloorPicture.new())
	LapSpy_floor_picture_job.lap("floor_picture_job:26")
	if deferred:
		LapSpy_floor_picture_job.lap("floor_picture_job:27")
		plans.collect(job)
	else:
		LapSpy_floor_picture_job.lap("floor_picture_job:29")
		plans.late_picture(job)
	LapSpy_floor_picture_job.lap("floor_picture_job:30")
	return job.picture

static func numbers_of(catalogue: MapCatalogue, ground: RoomFloor) -> Dictionary:
	LapSpy_floor_picture_job.lap("floor_picture_job:33")
	return FloorNumbers.numbers_as_drawn(ground, RoomFloors.of(catalogue, ground.id) if catalogue != null else "")

static func work_out(job: FloorPictureJob) -> void:
	LapSpy_floor_picture_job.lap("floor_picture_job:36")
	job.compute(false)

func _init(held: Dictionary = {}, held_shelf: FloorPictureShelf = null, made: FloorPicture = null) -> void:
	LapSpy_floor_picture_job.lap("floor_picture_job:39")
	numbers = held
	LapSpy_floor_picture_job.lap("floor_picture_job:40")
	shelf = held_shelf
	LapSpy_floor_picture_job.lap("floor_picture_job:41")
	picture = made

func laned() -> bool:
	LapSpy_floor_picture_job.lap("floor_picture_job:44")
	return false

func compute(_frozen: bool) -> void:
	LapSpy_floor_picture_job.lap("floor_picture_job:47")
	_gate.lock()
	LapSpy_floor_picture_job.lap("floor_picture_job:48")
	if not finished():
		LapSpy_floor_picture_job.lap("floor_picture_job:49")
		digest = FloorNumbers.digest(numbers)
		LapSpy_floor_picture_job.lap("floor_picture_job:50")
		shared = shelf.find(digest)
		LapSpy_floor_picture_job.lap("floor_picture_job:51")
		if shared == null:
			LapSpy_floor_picture_job.lap("floor_picture_job:52")
			data = shelf.reader.read(digest)
		LapSpy_floor_picture_job.lap("floor_picture_job:53")
		_state.lock()
		LapSpy_floor_picture_job.lap("floor_picture_job:54")
		_done = true
		LapSpy_floor_picture_job.lap("floor_picture_job:55")
		_state.unlock()
	LapSpy_floor_picture_job.lap("floor_picture_job:56")
	_gate.unlock()

func finished() -> bool:
	LapSpy_floor_picture_job.lap("floor_picture_job:59")
	_state.lock()
	LapSpy_floor_picture_job.lap("floor_picture_job:60")
	var held: bool = _done
	LapSpy_floor_picture_job.lap("floor_picture_job:61")
	_state.unlock()
	LapSpy_floor_picture_job.lap("floor_picture_job:62")
	return held

func usable() -> bool:
	LapSpy_floor_picture_job.lap("floor_picture_job:65")
	return finished()

func lay_order() -> int:
	LapSpy_floor_picture_job.lap("floor_picture_job:68")
	return 0

func budget() -> StringName:
	LapSpy_floor_picture_job.lap("floor_picture_job:71")
	return BUDGET

func lay(_view: MapRoomView, _shift: int) -> int:
	LapSpy_floor_picture_job.lap("floor_picture_job:74")
	var textures: FloorTextures = shared
	LapSpy_floor_picture_job.lap("floor_picture_job:75")
	if textures == null and data != null and not data.needs_none():
		LapSpy_floor_picture_job.lap("floor_picture_job:76")
		textures = shelf.upload(data)
	LapSpy_floor_picture_job.lap("floor_picture_job:77")
	picture.settle(textures, data)
	LapSpy_floor_picture_job.lap("floor_picture_job:78")
	data = null
	LapSpy_floor_picture_job.lap("floor_picture_job:79")
	return 0
