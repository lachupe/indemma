class_name FloatingGrid
extends RefCounted
const LapSpy_floating_grid = preload("res://tools/lap_spy.gd")

const WaterQuads = preload("res://src/runtime/ground/water_quads.gd")

var room: MapRoomView
var catalogue: MapCatalogue
var frame: StringName
var placed: Transform3D
var world: GroundHeight
var lands: FrameLandFile
var body_id: int
var origin: Vector2
var level: float
var sampled := {}
var wet: Array[Dictionary] = []
var group := PackedInt32Array()
var parted: Dictionary = {}
var _asked: Dictionary = {}
var _left: Array[Dictionary] = []

func _init(view: MapRoomView, map: MapCatalogue) -> void:
	LapSpy_floating_grid.lap("floating_grid:23")
	room = view
	LapSpy_floating_grid.lap("floating_grid:24")
	catalogue = map
	LapSpy_floating_grid.lap("floating_grid:25")
	var layout: MapLayout = map.layout
	LapSpy_floating_grid.lap("floating_grid:26")
	frame = layout.frame_of(view.id)
	LapSpy_floating_grid.lap("floating_grid:27")
	if frame == MapLayout.WORLD and view.surfaced:
		LapSpy_floating_grid.lap("floating_grid:28")
		world = layout.ground
		LapSpy_floating_grid.lap("floating_grid:29")
		placed = RectIndex.room_transform(layout, view.id)
	elif frame != MapLayout.WORLD and FrameLandFile.sheet_room(layout, view.id):
		LapSpy_floating_grid.lap("floating_grid:31")
		lands = FrameLandFile.of(layout.catalogue())
		LapSpy_floating_grid.lap("floating_grid:32")
		placed = RectIndex.room_transform(layout, view.id, frame)
		LapSpy_floating_grid.lap("floating_grid:33")
		var middle: Vector2 = layout.rect_of(view.id).get_center()
		LapSpy_floating_grid.lap("floating_grid:34")
		var body := lands.body_at(frame, middle)
		LapSpy_floating_grid.lap("floating_grid:35")
		origin = middle + Vector2(0.5, 0.5)
		LapSpy_floating_grid.lap("floating_grid:36")
		body_id = int(body["id"])
		LapSpy_floating_grid.lap("floating_grid:37")
		level = float(body["level"]) - placed.origin.y

func remembers() -> bool:
	LapSpy_floating_grid.lap("floating_grid:40")
	return world != null or lands != null

func sample(spec: Dictionary, until: int) -> bool:
	LapSpy_floating_grid.lap("floating_grid:43")
	if not sampled.is_empty() and sampled == spec:
		LapSpy_floating_grid.lap("floating_grid:44")
		return true
	LapSpy_floating_grid.lap("floating_grid:45")
	if _asked.is_empty() or _asked != spec:
		LapSpy_floating_grid.lap("floating_grid:46")
		_asked = spec.duplicate()
		LapSpy_floating_grid.lap("floating_grid:47")
		sampled = {}
		LapSpy_floating_grid.lap("floating_grid:48")
		wet.clear()
		LapSpy_floating_grid.lap("floating_grid:49")
		_left = PropSlots.gap_slots(float(spec.get("footprint", 0.5)))
		LapSpy_floating_grid.lap("floating_grid:50")
		_left.reverse()
	LapSpy_floating_grid.lap("floating_grid:51")
	while not _left.is_empty():
		LapSpy_floating_grid.lap("floating_grid:52")
		var found: Dictionary = PropSlots.float_on_water(self, spec, _left.pop_back() as Dictionary)
		LapSpy_floating_grid.lap("floating_grid:53")
		if not found.is_empty():
			LapSpy_floating_grid.lap("floating_grid:54")
			wet.append(found)
		LapSpy_floating_grid.lap("floating_grid:55")
		if Time.get_ticks_usec() >= until and not _left.is_empty():
			LapSpy_floating_grid.lap("floating_grid:56")
			return false
	LapSpy_floating_grid.lap("floating_grid:57")
	_asked = {}
	LapSpy_floating_grid.lap("floating_grid:58")
	if remembers():
		LapSpy_floating_grid.lap("floating_grid:59")
		sampled = spec.duplicate()
	LapSpy_floating_grid.lap("floating_grid:60")
	return true

func wet_at(point: Vector3) -> bool:
	LapSpy_floating_grid.lap("floating_grid:63")
	if world != null:
		LapSpy_floating_grid.lap("floating_grid:64")
		var surface := world.land.surface
		LapSpy_floating_grid.lap("floating_grid:65")
		if surface != null and group.is_empty():
			LapSpy_floating_grid.lap("floating_grid:66")
			group = WaterSheet.groups(surface.water_levels.size() - 1, surface.water_steps)
			LapSpy_floating_grid.lap("floating_grid:67")
			parted = WaterSheet.apart(surface.water_steps)
		LapSpy_floating_grid.lap("floating_grid:68")
		var at: Vector3 = placed * point
		LapSpy_floating_grid.lap("floating_grid:69")
		return WaterQuads.drawn_depth(world, at.x, at.z, group, parted) > 0.0
	LapSpy_floating_grid.lap("floating_grid:70")
	if lands != null:
		LapSpy_floating_grid.lap("floating_grid:71")
		var across: Vector3 = placed.basis * point
		LapSpy_floating_grid.lap("floating_grid:72")
		return lands.wet_at(frame, origin + Vector2(across.x, -across.z) / Grid.SIZE, body_id)
	LapSpy_floating_grid.lap("floating_grid:73")
	return PropLand.on_water(room, catalogue, {"position": point})
