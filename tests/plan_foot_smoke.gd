# tier: fast
# world: readonly
extends "res://tests/test_support.gd"

const SpaceFixture = preload("res://tests/space_fixture.gd")
const FORTRESS: String = "space:the-last-bridge-fortress|5567:east"

var failed: bool = false

class Entering:
	extends Node3D

	var entry: Dictionary = {"room": "5567", "dir": "east"}
	var catalogue: Variant = null

	func _init(door: String = "") -> void:
		if door != "":
			entry = {"room": door.get_slice(":", 0), "dir": door.get_slice(":", 1)}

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
	every_plinth()
	end_test(1 if failed else 0)

func every_plinth() -> void:
	var air: float = 3.9
	var seen: int = 0
	for id: String in HouseKitCrown.portal_ids():
		var rows := TypedRead.arr(HouseKitCrown.outer_row(id), "placements")
		if not rows.any(func(row: Dictionary) -> bool: return TypedRead.text(row, "part") == "plinth"):
			continue
		seen += 1
		var way := Entering.new(id.get_slice("|", 1) if id.contains("|") else "")
		var icon := PortalIcon.new()
		way.add_child(icon)
		check(HouseKitCrown.build_portal(icon, id.get_slice("|", 0)), id + " stands as its plan")
		var stood := foot_points(icon)
		var built: int = icon.get_children().filter(func(child: Node) -> bool: return Placement.is_foot(child)).size()
		var drawn := foot_levels(icon)
		var box: AABB = ModelFooting.bounds(icon)
		ModelFooting.lay_foot(icon, box, air + ModelFooting.FOOT_SINK, {})
		ModelFooting.lay_foot(icon, box, air + ModelFooting.FOOT_SINK, {})
		var feet: Array[Node] = icon.get_children().filter(func(child: Node) -> bool: return Placement.is_foot(child))
		check(built > 0 and feet.size() == built, "%s: its plinth is its foot, no crag under it: %d, built %d" % [id, feet.size(), built])
		var sunk := foot_points(icon)
		var moved: int = 0
		var astray: int = 0
		for at: int in mini(stood.size(), sunk.size()):
			var from := stood[at]
			var to := sunk[at]
			if from.y >= -0.001:
				moved += int(not to.is_equal_approx(from))
			else:
				astray += int(absf(to.x - from.x) > 0.001 or absf(to.z - from.z) > 0.001 or to.y > from.y + 0.001)
		check(moved == 0, "%s: what stands above the floor stays where it was built: %d corners moved" % [id, moved])
		check(astray == 0 and sunk.size() >= stood.size(), "%s: what lies under the floor only goes down: %d astray" % [id, astray])
		check(foot_levels(icon).slice(0, drawn.size()) == drawn, "%s: the foot keeps its distance levels: %s, then %s" % [id, drawn, foot_levels(icon).slice(0, drawn.size())])
		check(lowest(icon) <= box.position.y - air - ModelFooting.FOOT_SINK + 0.01, "%s: the foot reaches the lowest land: %.2f" % [id, lowest(icon)])
		way.free()
	check(seen > 0, "some plan stands on a plinth of its own")

func foot_points(icon: PortalIcon) -> PackedVector3Array:
	var found := PackedVector3Array()
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child):
			var node := child as MeshInstance3D
			for surface: int in node.mesh.get_surface_count():
				found.append_array(node.transform * (GpuReadback.arrays(node.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	return found

func foot_levels(icon: PortalIcon) -> Array:
	var found: Array = []
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child):
			found.append(GpuReadback.level_counts((child as MeshInstance3D).mesh as ArrayMesh))
	return found

func lowest(icon: PortalIcon) -> float:
	var low: float = INF
	for child: Node in icon.get_children():
		if child is MeshInstance3D and Placement.is_foot(child):
			var node := child as MeshInstance3D
			low = minf(low, (node.transform * node.mesh.get_aabb()).position.y)
	return low
