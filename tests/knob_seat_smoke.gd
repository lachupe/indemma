# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const ReadonlyWorld = preload("res://tests/readonly_world.gd")
const SpaceRoots = preload("res://tools/lib/space_roots.gd")
const BACKS: Dictionary = {"120319:east": 0.25, "8464:east": 0.25, "113099:north": 0.25, "108657:south": 0.25, "111792:south": 0.25, "9601:west": 0.25,
	"114131:west": 0.25, "107238:east": 0.25, "119025:west": 0.25, "106628:east": 0.25, "115326:west": 0.75}

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	if not laid.error.is_empty():
		end_test(1)
		return
	var map: MapCatalogue = laid.catalogue
	var seats: Dictionary = KeptClear.mouth_seats(map)
	var held: Dictionary = seats.get("markers", {})
	var rows: Dictionary = held.duplicate()
	for key: String in BACKS:
		rows[key] = {"piece": "knob", "inside": true, "back": BACKS[key]}
	seats["markers"] = rows
	var holder := Node3D.new()
	root.add_child(holder)
	for key: String in BACKS:
		var room: String = key.get_slice(":", 0)
		var side: int = CaveMouth.SIDES.find(key.get_slice(":", 1))
		var found: int = 0
		for entry: Dictionary in SpaceRoots.wanted(map, room):
			var made: LocalSpaceRoot = SpaceRoots.build(holder, map, laid.overlay, null, room, entry)
			var icon: PortalIcon = made.icon
			if icon != null and icon.has_meta(CaveMouth.KNOB):
				var way: Dictionary = EntranceModels.way_of(map, made.record, icon.way_in())
				if "%s:%s" % [way.get("room", ""), way.get("dir", "")] == key:
					found += 1
					judge(map.layout, made, key, room, side, BACKS[key])
			made.free()
		check(found > 0, key + ": its knob is built")
	seats["markers"] = held
	end_test(0)

func judge(layout: MapLayout, made: LocalSpaceRoot, key: String, room: String, side: int, back: float) -> void:
	var icon: PortalIcon = made.icon
	var in_room: Transform3D = RectIndex.room_transform(layout, room, MapLayout.WORLD, Vector3i.ZERO)
	var line: Vector3 = in_room * RectIndex.door_local(layout, room, side)
	var normal: Vector3 = (in_room.basis * RectIndex.side_normal(side)).normalized()
	var box: AABB = ModelFooting.bounds(icon)
	var to_world: Transform3D = made.transform * icon.transform
	var near: float = INF
	var far: float = -INF
	for corner: int in 8:
		var out: float = (to_world * box.get_endpoint(corner) - line).dot(normal)
		near = minf(near, out)
		far = maxf(far, out)
	check(absf(far + back) < 0.05, "%s: its back stands %.2f behind the side line, found %.2f" % [key, back, -far])
	check(near > (in_room.origin - line).dot(normal) + 0.5, "%s: it leaves the room's middle, its edge at %.2f" % [key, near])
	var base: float = (to_world * Vector3(box.get_center().x, box.position.y, box.get_center().z)).y
	var air: float = base - ModelFooting.ground_under(layout, box, to_world, Vector3i.ZERO).x
	check(air < 0.1, "%s: no air under it, found %.2f" % [key, air])
	check(icon.find_children("*", "", true, false).all(func(node: Node) -> bool: return not Placement.is_foot(node)), key + ": no foot of rock")
	var mouth: Dictionary = made.get_meta(ModelFooting.DRAWN_OPENING, {})
	check(not mouth.is_empty() and mouth["room"] == room and mouth["side"] == side, key + ": the walker is told its mouth")
	if not mouth.is_empty():
		var at: Vector3 = mouth["at"]
		var drawn: float = (in_room * at - line).dot(normal)
		check(absf(drawn - near) < 0.05, "%s: the mouth is its edge into the room, %.2f against %.2f" % [key, drawn, near])
