# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/house_lab_town_smoke.gd

const Draw = preload("res://tools/lib/house_lab_draw.gd")
const Scene: PackedScene = preload("res://tools/house_lab/town_lab.tscn")
const CYCLES: int = 10
const EPSILON: float = 0.001

func _initialize() -> void: call_deferred("run")

func _lined(node: Node3D) -> int:
	var count: int = 0
	var lining: Color = Draw.colour_of("interior", "", false)
	for child: Node in node.get_children():
		var mesh := child as MeshInstance3D
		if mesh != null and not mesh.has_meta(Draw.EXTRA) and (mesh.material_override as StandardMaterial3D).albedo_color == lining:
			count += 1
	return count


func _interiors(lab: Node3D, key: String) -> void:
	var node: Node3D = lab.get("houses")[key]
	var whole: AABB = Draw.body_box(node)
	var lined: int = _lined(node)
	check(lined > 0, "%s draws its inside lining" % key)
	lab.call("set_roof_off", true)
	check(Draw.body_box(node).size.y < whole.size.y, "%s: the cutaway lifts the roof or ceiling off" % key)
	check(_lined(node) == lined, "%s: the cutaway keeps every inside wall" % key)
	lab.call("set_roof_off", false)
	lab.call("set_section", true)
	var cut: int = _lined(node)
	check(cut > 0 and cut < lined, "%s: the section opens the inside, %d of %d lining boxes stay" % [key, cut, lined])
	lab.call("set_section", false)
	check(_lined(node) == lined, "%s: the section closes again" % key)


func _counts(lab: Node3D) -> Dictionary:
	var out: Dictionary = {}
	for key: String in lab.get("keys"):
		out[key] = (lab.get("houses")[key] as Node3D).get_child_count()
	return out


func _details(lab: Node3D, houses: Array) -> void:
	lab.call("set_detail", "near")
	var near: Dictionary = _counts(lab)
	lab.call("set_detail", "far")
	var far: Dictionary = _counts(lab)
	for entry: Variant in houses:
		var h: Dictionary = entry as Dictionary
		var key: String = str(h["key"])
		var node: Node3D = lab.get("houses")[key]
		if str(h["role"]) == "placeholder":
			check(int(far[key]) == int(near[key]), "%s stays one silhouette block at distance" % key)
		else:
			check(int(far[key]) > 0 and int(far[key]) * 10 <= int(near[key]), "%s draws its far model, %d of %d pieces" % [key, far[key], near[key]])
		var whole: AABB = Draw.silhouette(h)
		var body: AABB = Draw.body_box(node)
		check(whole.grow(1.0).encloses(body), "%s: the far model stays inside the house" % key)
	lab.call("set_detail", "near")
	check(_counts(lab) == near, "near detail draws every house in full again")
	lab.call("set_detail", "auto")
	lab.call("frame_town")
	lab.set("distance", float(lab.get("far_from")) * 20.0)
	lab.call("_place_camera")
	check(_counts(lab) == far, "from far away every house shows its far model")
	lab.call("select_house", "h11")
	check(int(_counts(lab)["h11"]) == int(near["h11"]), "close up the house shows in full")


func _murals(lab: Node3D, houses: Array) -> void:
	lab.call("set_detail", "near")
	var hung: int = 0
	for entry: Variant in houses:
		var h: Dictionary = entry as Dictionary
		var wanted: Dictionary = {}
		for piece: Variant in h["placements"] as Array:
			var colour: String = str((piece as Dictionary).get("colour", ""))
			if colour != "":
				wanted[Color(colour)] = int(wanted.get(Color(colour), 0)) + 1
		if wanted.is_empty():
			continue
		hung += 1
		var drawn: Dictionary = {}
		for child: Node in (lab.get("houses")[str(h["key"])] as Node3D).get_children():
			var mesh := child as MeshInstance3D
			if mesh != null and mesh.material_override is StandardMaterial3D:
				var albedo: Color = (mesh.material_override as StandardMaterial3D).albedo_color
				if wanted.has(albedo):
					drawn[albedo] = int(drawn.get(albedo, 0)) + 1
		check(drawn == wanted, "%s draws every mural panel in its picture's colour: %d of %d colours" % [str(h["key"]), drawn.size(), wanted.size()])
		var framed: int = 0
		var pictured: int = 0
		for piece: Variant in h["placements"] as Array:
			var picture: String = str((piece as Dictionary).get("picture", ""))
			if picture != "" and FileAccess.file_exists(Draw.PICTURE_DIR % picture):
				framed += 1
		for child: Node in (lab.get("houses")[str(h["key"])] as Node3D).get_children():
			var face := child.get_node_or_null(NodePath(Draw.PICTURE_NODE)) as MeshInstance3D
			if face != null and (face.material_override as StandardMaterial3D).albedo_texture != null:
				pictured += 1
		check(pictured == framed, "%s shows the picture on every panel whose picture file is present: %d of %d" % [str(h["key"]), pictured, framed])
	check(hung >= 3, "a house, a colonnaded hall and a rock room hang murals: %d" % hung)


func run() -> void:
	var path: String = Draw.ensure_dump()
	var dump: Dictionary = Draw.load_dump(path)
	check(not dump.is_empty(), "the planner dumps the town")
	var lab: Node3D = Scene.instantiate()
	lab.set("dump_path", path)
	root.add_child(lab)
	await process_frame
	lab.call("set_detail", "near")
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
	for inside: String in ["h15", "dwarf-hall"]:
		_interiors(lab, inside)
	_murals(lab, houses)
	_details(lab, houses)
	end_test()
