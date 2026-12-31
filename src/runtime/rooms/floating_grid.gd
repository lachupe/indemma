class_name FloatingGrid
extends RefCounted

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
	room = view
	catalogue = map
	var layout: MapLayout = map.layout
	frame = layout.frame_of(view.id)
	if frame == MapLayout.WORLD and view.surfaced:
		world = layout.ground
		placed = RectIndex.room_transform(layout, view.id)
	elif frame != MapLayout.WORLD and FrameLandFile.sheet_room(layout, view.id):
		lands = FrameLandFile.of(layout.catalogue())
		placed = RectIndex.room_transform(layout, view.id, frame)
		var middle: Vector2 = layout.rect_of(view.id).get_center()
		var body := lands.body_at(frame, middle)
		origin = middle + Vector2(0.5, 0.5)
		body_id = int(body["id"])
		level = float(body["level"]) - placed.origin.y

func remembers() -> bool:
	return world != null or lands != null

func sample(spec: Dictionary, until: int) -> bool:
	if not sampled.is_empty() and sampled == spec:
		return true
	if _asked.is_empty() or _asked != spec:
		_asked = spec.duplicate()
		sampled = {}
		wet.clear()
		_left = PropSlots.gap_slots(float(spec.get("footprint", 0.5)))
		_left.reverse()
	while not _left.is_empty():
		var found: Dictionary = PropSlots.float_on_water(self, spec, _left.pop_back() as Dictionary)
		if not found.is_empty():
			wet.append(found)
		if Time.get_ticks_usec() >= until and not _left.is_empty():
			return false
	_asked = {}
	if remembers():
		sampled = spec.duplicate()
	return true

func wet_at(point: Vector3) -> bool:
	if world != null:
		var surface := world.land.surface
		if surface != null and group.is_empty():
			group = WaterSheet.groups(surface.water_levels.size() - 1, surface.water_steps)
			parted = WaterSheet.apart(surface.water_steps)
		var at: Vector3 = placed * point
		return WaterQuads.drawn_depth(world, at.x, at.z, group, parted) > 0.0
	if lands != null:
		var across: Vector3 = placed.basis * point
		return lands.wet_at(frame, origin + Vector2(across.x, -across.z) / Grid.SIZE, body_id)
	return PropLand.on_water(room, catalogue, {"position": point})
