class_name OutsideDraft
extends RefCounted

enum Stage { READ, SHAPE, SEAT, LAY, MAKE, LEVEL, SPLIT, HOUSES, DONE }

class Shape:
	extends RefCounted

	var piece: String
	var path: String
	var entry: Dictionary
	var level_paths := PackedStringArray()
	var mesh: Mesh = null
	var scene: PackedScene = null
	var levels: Dictionary[String, Resource] = {}

	func _init(of_piece: String) -> void:
		piece = of_piece
		path = NatureMeshes.model_path(piece)
		entry = NatureMeshes.making_entry(piece).duplicate(true)
		for level: String in NatureMeshes.level_files_of(entry):
			if ResourceLoader.exists(level):
				level_paths.append(level)

	func files() -> PackedStringArray:
		var found := PackedStringArray([path])
		found.append_array(level_paths)
		var source: String = NatureKit.path_of(piece)
		if not source in found and ResourceLoader.exists(source):
			found.append(source)
		return found

	func take_files() -> void:
		if NatureMeshes.cached(piece):
			mesh = NatureMeshes.mesh(piece)
			return
		scene = KitLoad.scene(path, &"kit.load")
		for level: String in level_paths:
			levels[level] = NatureMeshes.level_resource(level, &"kit.load")

	func make() -> void:
		if mesh == null:
			mesh = ModelMeshes.leveled(NatureMeshes.from_scene(scene, entry, levels))
		if mesh != null:
			GpuReadback.singles(mesh)

const _ThornMeshes = preload("res://src/runtime/rooms/thorn_meshes.gd")

var id: String
var stage := Stage.READ
var task: int = -1
var houses: Array[OutsideHouse] = []
var meshes: Array[Mesh] = []
var threaded: bool = DisplayServer.get_name() != "headless"
var _specs: Array[Dictionary] = []
var _shapes: Array[Shape] = []
var _parts: Array[MiniatureMeshes.Part] = []
var _sheets: Array[MiniatureMeshes.Sheet] = []
var _at: int = 0
var _split: SettlementHouses = null

func _init(space: String, row: Dictionary) -> void:
	id = space
	for entry: Variant in TypedRead.arr(row, "houses"):
		var spec: Dictionary = TypedRead.dict_of(entry)
		houses.append(OutsideHouse.of_plan(CampOutside.plan_path(TypedRead.text(spec, "design")), space,
			MiniatureMeshes.UNSEEN / TypedRead.num(spec, "scale")))
	var named: Dictionary[String, bool] = {}
	for entry: Variant in TypedRead.arr(row, "pieces"):
		var spec: Dictionary = TypedRead.dict_of(entry)
		var piece: String = TypedRead.text(spec, "piece")
		_specs.append(spec)
		if not named.has(piece) and not (_ThornMeshes.supports(piece) and _ThornMeshes.available()):
			var shape := Shape.new(piece)
			if ResourceLoader.exists(shape.path):
				_shapes.append(shape)
		named[piece] = true

static func of_quiet_house(space: String) -> OutsideDraft:
	var made := OutsideDraft.new(space, {})
	made.houses.append(OutsideHouse.of_plan(CampOutside.plan_path(CampOutside.QUIET_HOUSE), space, 0.0))
	made.stage = Stage.HOUSES
	return made

func step(until: int) -> bool:
	while stage != Stage.DONE:
		if task >= 0:
			if not Workers.is_done(task):
				return false
			Workers.wait_and_forget(task)
			task = -1
			turn_to_next()
		elif not advance(until):
			return false
		if Time.get_ticks_usec() >= until:
			break
	return stage == Stage.DONE

func let_go() -> void:
	Workers.let_go(task)
	task = -1
	for house: OutsideHouse in houses:
		Workers.let_go(house.task)
		house.task = -1

func turn_to_next() -> void:
	if stage == Stage.SHAPE:
		var made: Dictionary[String, Mesh] = {}
		for shape: Shape in _shapes:
			if shape.mesh != null:
				made[shape.piece] = shape.mesh
		NatureMeshes.adopt(made, {}, {})
	elif stage == Stage.LEVEL:
		MiniatureMeshes.adopt(id, meshes)
		_parts.clear()
		_sheets.clear()
		_shapes.clear()
	elif stage == Stage.SPLIT and _split != null:
		meshes[0].set_meta(SettlementHouses.SPLIT, _split)
	stage = (stage + 1) as Stage
	_at = 0

func advance(until: int) -> bool:
	var own := self
	match stage:
		Stage.READ:
			return read()
		Stage.SHAPE:
			return work(func() -> void: own.shape_pieces())
		Stage.SEAT:
			return seat()
		Stage.LAY:
			return work(func() -> void: own.lay_sheets())
		Stage.MAKE:
			if _at < _sheets.size():
				meshes.append(MiniatureMeshes.mesh_of(_sheets[_at]))
				_at += 1
			else:
				turn_to_next()
			return true
		Stage.LEVEL:
			return work(func() -> void: own.level_meshes())
		Stage.SPLIT:
			if _specs.size() != 1 or not houses.is_empty() or meshes.size() != 1:
				turn_to_next()
				return true
			return work(func() -> void: own.split_mesh())
		_:
			return pour_houses(until)

func work(job: Callable) -> bool:
	if not threaded:
		job.call()
		turn_to_next()
		return true
	task = Workers.start(job, null, true, "Outside draft")
	return false

func read() -> bool:
	if MiniatureMeshes.has(id):
		stage = Stage.HOUSES
		return true
	var there: bool = true
	for shape: Shape in _shapes:
		for path: String in shape.files():
			KitLoad.ask(path)
			there = KitLoad.has(path) and there
	if not there:
		return false
	KitLoad.open_scope()
	for shape: Shape in _shapes:
		shape.take_files()
	if stood_in():
		return true
	turn_to_next()
	return true

func seat() -> bool:
	KitLoad.open_scope()
	if _at < _specs.size():
		_parts.append_array(CampOutside.seated(_specs[_at], CampOutside.body_of(_specs, _at)))
		_at += 1
	else:
		MiniatureMeshes.name_sources(_parts)
		turn_to_next()
	stood_in()
	return true

func stood_in() -> bool:
	if KitLoad.close_scope().is_empty():
		return false
	stage = Stage.HOUSES
	_at = 0
	return true

func pour_houses(until: int) -> bool:
	var all: bool = true
	for house: OutsideHouse in houses:
		if not house.ready():
			all = house.step(until) and all
	if all:
		turn_to_next()
	return all

func shape_pieces() -> void:
	for shape: Shape in _shapes:
		shape.make()

func lay_sheets() -> void:
	_sheets = MiniatureMeshes.sheets_of(_parts)

func split_mesh() -> void:
	_split = SettlementHouses.split_of(meshes[0], Transform3D.IDENTITY)

func level_meshes() -> void:
	for at: int in range(meshes.size()):
		meshes[at] = ModelMeshes.leveled(meshes[at])
