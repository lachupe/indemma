extends "res://src/runtime/world/map_filler.gd"


var _round: ForestBand
var _heights: Dictionary = {}

func _init() -> void:
	name = "FrameFiller"

func stands_in(window: MapWindow) -> bool:
	return place_of(window) != MapLayout.WORLD and window.surround_level >= 0

func place_of(window: MapWindow) -> StringName:
	return window.active_frame if not FrameBand.stated(window.overlay, window.active_frame).is_empty() else MapLayout.WORLD

func prepare(policy: DiscoveryPolicy) -> void:
	_round = FrameBand.for_frame(_catalogue, _overlay, _place)
	_heights = land_heights(_catalogue, _place)
	super(policy)

func band_of(_from: MapCatalogue, _reads: MapOverlay, _of: StringName) -> ForestBand:
	return _round

func lay_ground(_from: MapCatalogue, _made_band: ForestBand) -> void:
	pass

func ground_under() -> Dictionary:
	if _heights.is_empty():
		return {"ground": null, "classes": null, "surface": [0, 0, 1]}
	var held: Dictionary = _heights
	var ground := GroundHeight.new()
	ground.attach_sampler(func(x: int, y: int) -> float: return height_in(held, x, y))
	return {"ground": ground, "classes": null, "surface": [0, 0, 1]}

static func height_in(held: Dictionary, x: int, y: int) -> float:
	var at := Vector2i(x, y)
	var cells: Dictionary[Vector2i, float] = held["cells"]
	return cells.get(at, float(held["far"]))

static func land_heights(catalogue: MapCatalogue, frame: StringName) -> Dictionary:
	var land: FrameLandFile = FrameLandFile.of(catalogue)
	if frame == MapLayout.WORLD or not land.has_frame(frame):
		return {}
	var entry: Dictionary = land.entry(frame)
	var per: int = TypedRead.int_of(land.header, "per", 8)
	var wide: int = TypedRead.int_of(entry, "wide") * per
	var deep: int = TypedRead.int_of(entry, "deep") * per
	var kinds: PackedByteArray = land.kinds_on(frame, 0)
	var points := PackedFloat32Array()
	points.resize(wide * deep)
	for k: int in points.size():
		points[k] = land.height_at_index(frame, k)
	var band: int = FrameLand.edge_band(per, wide, deep)
	var far: float = FrameLand.far_level(points, kinds, wide, deep, band)
	var corners: PackedFloat32Array = FrameLand.edge_corners(points, kinds, wide, deep, far, band, entry, per, Vector3i.ZERO)
	var cells: Dictionary[Vector2i, float] = {}
	var half: int = per / 2
	for row: int in range(half, deep, per):
		for column: int in range(half, wide, per):
			var eased: float = corners[row * (wide + 1) + column]
			var cell := Vector2i(TypedRead.int_of(entry, "west") + column / per, TypedRead.int_of(entry, "north") - row / per)
			cells[cell] = points[row * wide + column] if is_nan(eased) else eased
	return {"cells": cells, "far": 0.0 if is_nan(far) else far}
