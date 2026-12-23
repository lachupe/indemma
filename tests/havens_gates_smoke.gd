# tier: fast
extends "res://tests/test_support.gd"

const WayFixture = preload("res://tests/way_fixture.gd")

const TABLE: String = "res://data/props/gate_assembly.json"
const PIECES: String = "res://assets/props/meshy-havens-gate/"
const LEAVES: Dictionary = {"harlond": PIECES + "Havens_Harlond_Leaf.glb", "forlond": PIECES + "Havens_Forlond_Leaf.glb"}
const LEAF_DEEP: float = 0.5
const DEEP: float = 1.0
const EDGE: float = 0.25

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var said: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	var rows: Dictionary = (said as Dictionary)["assemblies"]
	for name: String in LEAVES:
		check_gate(name, rows[name])
	end_test(0)

func gate_row(name: String, assembly: Dictionary) -> Dictionary:
	var opening: Dictionary = assembly["opening"]
	var wide: float = opening["width"]
	var high: float = opening["height"]
	var row: Dictionary = WayFixture.row_between("47", 3, "48", {"kind": "palisade_gate", "material": "timber"}, false, wide, high, 1.0, false)
	var stands: Dictionary = {}
	for i: int in 2:
		var f: String = ["a", "b"][i]
		var face: Dictionary = row["faces"][f]
		face["frame"] = ["space:town", "space:ruins"][i]
		face["wall"] = "course:stone"
		stands[f] = {"out": [DEEP * 0.5, -DEEP * 0.5][i], "foot": -0.02, "turned": i == 1}
	var leaves: Dictionary = assembly["leaves"]
	row["leaf"]["hung"] = {"path": LEAVES[name], "shade": 2, "size": [wide, high, LEAF_DEEP], "offset": leaves["offset"], "stands": stands, "leaves": [leaves["left"], leaves["right"]]}
	return row

func hung_boxes(way: WayObject) -> Array[AABB]:
	var out: Array[AABB] = []
	for leaf: MeshInstance3D in WayObject.hung_leaves(way):
		out.append(leaf.transform * leaf.mesh.get_aabb())
	return out

func shut_shapes(way: WayObject) -> Array[CollisionShape3D]:
	var out: Array[CollisionShape3D] = []
	for found: Node in way.find_children("*", "CollisionShape3D", true, false):
		if not (found as CollisionShape3D).disabled:
			out.append(found as CollisionShape3D)
	return out

func check_gate(name: String, assembly: Dictionary) -> void:
	var row: Dictionary = gate_row(name, assembly)
	var opening: Dictionary = assembly["opening"]
	var wide: float = opening["width"]
	var high: float = opening["height"]
	var town: Array[float] = [-1.0, 1.0]
	check(WayRecords.hangs_own_gate(row) and WayObject.seats(row) == ["a", "b"], "%s: the gate hangs in both rooms" % name)
	for i: int in 2:
		var f: String = ["a", "b"][i]
		var said: String = "%s gate, face %s" % [name, f]
		var way: WayObject = WayObject.make(row, f)
		root.add_child(way)
		way.draw_state(false, true)
		var shut: Array[AABB] = hung_boxes(way)
		check(way.shown == WayObject.LEAF and shut.size() == 2, "%s: two leaves hang there" % said)
		if shut.size() == 2:
			var both: AABB = shut[0].merge(shut[1])
			check(absf(both.size.x - wide) < EDGE and absf(both.get_center().x) < EDGE and absf(both.end.y - high) < EDGE, "%s: shut they fill the opening: %s" % [said, both])
			check(absf(shut[0].intersection(shut[1]).size.x) < EDGE, "%s: shut they meet in the middle" % said)
			check(shut_shapes(way).size() == 1, "%s: shut one box closes the opening" % said)
			way.draw_state(true, true)
			check(shut_shapes(way).is_empty(), "%s: open nothing bars the way" % said)
			for box: AABB in hung_boxes(way):
				check(absf(box.get_center().x) > wide * 0.4 and box.get_center().z * town[i] > 0.0, "%s: open each leaf stands at its post, turned into the town: %s" % [said, box])
		way.free()
