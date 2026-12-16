# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/house_lab_town_smoke.gd

const Draw = preload("res://tools/lib/house_lab_draw.gd")
const Scene: PackedScene = preload("res://tools/house_lab/town_lab.tscn")
const CYCLES: int = 10
const EPSILON: float = 0.001

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var path: String = Draw.ensure_dump()
	var dump: Dictionary = Draw.load_dump(path)
	check(not dump.is_empty(), "the planner dumps the town")
	var lab: Node3D = Scene.instantiate()
	lab.set("dump_path", path)
	root.add_child(lab)
	await process_frame
	var houses: Array = dump["houses"] as Array
	check(lab.get("houses").size() == houses.size(), "every dumped house became a node: %d of %d" % [lab.get("houses").size(), houses.size()])
	for entry: Variant in houses:
		var h: Dictionary = entry as Dictionary
		var node: Node3D = lab.get("houses")[str(h["key"])]
		check(node.get_child_count() > 0, "%s draws something" % str(h["key"]))
		check(Draw.body_box(node).size.length() > 1.0, "%s has a body" % str(h["key"]))
	check(lab.get_node("World/Ground/Land") != null, "the ground draws")
	var near: Dictionary = {}
	for key: String in lab.get("keys"):
		near[key] = (lab.get("houses")[key] as Node3D).transform
	for cycle: int in range(CYCLES):
		lab.call("set_far", true)
		for entry: Variant in houses:
			var h: Dictionary = entry as Dictionary
			var node: Node3D = lab.get("houses")[str(h["key"])]
			var door: Vector3 = Draw.door_foot(h)
			if bool(h["outer"]):
				check(absf(node.transform.basis.get_scale().x - lab.FAR_FACTOR) < EPSILON, "%s shrinks as one unit" % str(h["key"]))
				var pivot_near: Vector3 = (near[str(h["key"])] as Transform3D) * door
				check((node.transform * door).distance_to(pivot_near) < EPSILON, "%s keeps its door foot" % str(h["key"]))
			else:
				check(node.transform == near[str(h["key"])], "%s in the town does not shrink" % str(h["key"]))
		lab.call("set_far", false)
		for entry: Variant in houses:
			var key: String = str((entry as Dictionary)["key"])
			check((lab.get("houses")[key] as Node3D).transform == near[key], "cycle %d: %s is exactly back" % [cycle, key])
	var chosen: String = "h11"
	var node: Node3D = lab.get("houses")[chosen]
	var record: Dictionary = (lab.get("records") as Dictionary)[chosen]
	var silhouette: AABB = Draw.silhouette(record)
	for role: String in Draw.ROLES:
		lab.call("set_role", chosen, role)
		var box: AABB = Draw.body_box(node)
		check(box.position.distance_to(silhouette.position) < EPSILON and box.size.distance_to(silhouette.size) < EPSILON,
				"role %s keeps the silhouette box" % role)
		check(Draw.silhouette(record) == silhouette, "role %s leaves the silhouette alone" % role)
	lab.call("set_role", chosen, "instance_entrance")
	lab.call("set_roof_off", true)
	check(Draw.body_box(node).size.y < silhouette.size.y, "roofs off lowers the house")
	lab.call("set_roof_off", false)
	lab.call("select_house", chosen)
	check(lab.get("selected") == chosen, "the list jumps to a house")
	end_test()
