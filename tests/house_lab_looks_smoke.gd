# tier: fast
extends "res://tests/test_support.gd"

#   ./run.sh --headless --script tests/house_lab_looks_smoke.gd

const Draw = preload("res://tools/lib/house_lab_draw.gd")
const Looks = preload("res://tools/lib/house_lab_looks.gd")

func _initialize() -> void: call_deferred("run")


func _kinds(dump: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for entry: Variant in dump["houses"] as Array:
		for piece: Variant in (entry as Dictionary)["placements"] as Array:
			var p: Dictionary = piece as Dictionary
			if str(p.get("colour", "")) == "" and str(p["role"]) != "anchor":
				out[str(p.get("material", ""))] = true
	return out


func _materials(dump: Dictionary) -> void:
	var table: Dictionary = Looks.doc()["materials"] as Dictionary
	var packed: bool = Looks.has_pack()
	for kind: String in _kinds(dump):
		check(table.has(kind), "the material table covers the kit's '%s'" % kind)
		for look: String in Looks.TEXTURED:
			var made: Material = Looks.material(kind, look)
			if packed or not (table.get(kind, {}) as Dictionary).has("layer"):
				check(made != null, "look %s has a material for '%s'" % [look, kind])
			else:
				check(made == null, "look %s without the pack falls back to the clean colour for '%s'" % [look, kind])


func _marks(dump: Dictionary) -> void:
	var rules: Dictionary = Looks.doc()["marks"] as Dictionary
	var seen: Dictionary = {}
	for entry: Variant in dump["houses"] as Array:
		var h: Dictionary = entry as Dictionary
		for m: Dictionary in Looks.marks(h):
			var rule: String = str(m.get("rule", ""))
			check(rules.has(rule), "%s: a mark names a rule in the table: '%s'" % [str(h["key"]), rule])
			var size: Vector3 = m["size"]
			check(size.x > 0.0 and size.y > 0.0 and size.z > 0.0, "%s: the %s mark has a size: %s" % [str(h["key"]), rule, size])
			seen[rule] = true
		var house := Node3D.new()
		root.add_child(house)
		Draw.fill(house, h, {"look": "c"})
		for child: Node in house.get_children():
			if child is Decal or child.has_meta(Looks.MARK_META):
				check(rules.has(str(child.get_meta(Looks.MARK_META, ""))), "%s: a placed mark carries its rule" % str(h["key"]))
			var mesh := child as MeshInstance3D
			if mesh != null:
				check(mesh.material_override != null, "%s: every piece in look c has a material" % str(h["key"]))
		house.free()
	for rule: String in rules:
		check(seen.has(rule), "the town shows the rule %s somewhere" % rule)


# A pitched roof field two metres off the origin, falling towards +Z.
func _hull_roof() -> void:
	var house: Dictionary = {"placements": [{"group": "lid", "part": "roof_plane", "shape": "hull", "origin": [10.0, 3.0, 0.0],
		"points": [[-2.0, -0.5, 1.0], [2.0, -0.5, 1.0], [2.0, 0.5, -1.0], [-2.0, 0.5, -1.0]], "faces": [[0, 1, 2, 3]]}]}
	var front: Dictionary = {"face": Vector3(0, 0, 1), "lo": 0.0, "hi": 0.0}
	var span: Vector3 = Looks._along(front["face"]) * 10.0
	front["lo"] = span.x - 1.0
	front["hi"] = span.x + 1.0
	check(Looks._eaved(house, front), "a roof field eaves the front it slopes down to")
	front["face"] = Vector3(1, 0, 0)
	check(not Looks._eaved(house, front), "a roof field does not eave its gable end")


func run() -> void:
	var dump: Dictionary = Draw.load_dump(Draw.ensure_dump())
	check(not dump.is_empty(), "the planner dumps the town")
	check(Looks.LOOKS[0] == "debug" and Looks.next_look(Looks.LOOKS[Looks.LOOKS.size() - 1]) == "debug", "the looks cycle back to debug")
	_materials(dump)
	_marks(dump)
	_hull_roof()
	end_test()
