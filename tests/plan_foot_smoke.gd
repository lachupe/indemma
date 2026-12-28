# tier: fast
# world: readonly
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const FORTRESS: String = "space:the-last-bridge-fortress|5567:east"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	map.index_room({"room_id": "5567", "server_id": "", "name": "Room 5567", "attributes": {}, "map_position_enu": [0, 0, 0],
		"fields": {"terrain": ["FIELD"]}, "exits": {"east": {"flags": ["EXIT"], "outgoing": ["5579"], "door_name": "", "door_flags": [], "fields": {}}}})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({}))
	bake_made_up(map, MapOverlay.new())
	LandRead.take_land(map.layout, func(x: int, y: int) -> float: return 12.0 - 3.0 * float(x) - 2.0 * float(y))
	var holder := Node3D.new()
	root.add_child(holder)
	var made := LocalSpaceRoot.new()
	holder.add_child(made)
	made.catalogue = map
	made.record = {"icon": "tower", "id": FORTRESS}
	made.entry = {}
	made.display = "portal"
	var icon := PortalIcon.new()
	made.add_child(icon)
	made.icon = icon
	icon.kind = "tower"
	check(HouseKitCrown.build_portal(icon, FORTRESS), "the fortress stands as its plan")
	var plinth_bottom: float = lowest(icon)
	icon.position = Vector3(8.0, 0.0, -8.0)
	var done: Dictionary = ModelFooting.seat(made, Vector3i.ZERO, {})
	var feet: Array[Node] = icon.get_children().filter(func(child: Node) -> bool: return Placement.is_foot(child))
	check(float(done.get("foot", 0.0)) > ModelFooting.FOOT_SINK, "the land falls away under the fortress: a foot of %.2f" % float(done.get("foot", 0.0)))
	check(feet.size() == 1, "one foot under the fortress after seat(): %d" % feet.size())
	var land: float = INF
	var box: AABB = ModelFooting.bounds(icon)
	for i: int in range(5):
		for j: int in range(5):
			var local := Vector3(box.position.x + box.size.x * float(i) / 4.0, 0.0, box.position.z + box.size.z * float(j) / 4.0)
			var at: Vector3 = icon.transform * local
			land = minf(land, map.layout.ground.land_at_point(at.x, at.z))
	var reach: float = (icon.transform * Vector3(0.0, lowest(icon), 0.0)).y
	check(reach <= land - ModelFooting.FOOT_SINK + 0.02, "the foot reaches the lowest land under it: %.2f, the land %.2f (built %.2f deep)" % [reach, land, plinth_bottom])
	holder.free()
	end_test(1 if failed else 0)

func lowest(icon: PortalIcon) -> float:
	var low: float = INF
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child):
			var node := child as MeshInstance3D
			low = minf(low, (node.transform * node.mesh.get_aabb()).position.y)
	return low
