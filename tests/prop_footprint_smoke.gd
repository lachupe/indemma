# tier: fast
extends "res://tests/test_support.gd"


func run() -> void:
	var checked := 0
	for kind: String in PropNames.kinds():
		var spec: Dictionary = PropNames.kinds()[kind]
		if spec.get("place") != "edge" or not spec.has("length"):
			continue
		var group := Node3D.new()
		root.add_child(group)
		var slot := {"position": Vector3.ZERO, "yaw": 0.0}
		var holder := MapProps.place(group, spec, "", slot, null)
		var extent: AABB = holder.get_meta("extent", AABB())
		var width := float(spec["footprint"]) * 2.0
		var length := float(spec["length"])
		check(
			extent.has_volume() and extent.size.x <= width + 0.05 and extent.size.z <= length + 0.05,
			"%s must fit %.2f x %.2f, got %s" % [kind, width, length, extent.size]
		)
		checked += 1
		group.free()
	check(checked > 0, "The fixture exercised a long prop")
	end_test()
