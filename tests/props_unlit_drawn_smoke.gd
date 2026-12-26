# tier: fast
extends "res://tests/test_support.gd"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	check(RoomProps.load_rules(), "The prop rules load: " + RoomProps.error)
	for kind: String in ["hearth", "cauldron"]:
		var burning: int = parts_drawn(kind, "")
		check(burning > 0, "A whole %s draws its fire" % kind)
		for state: String in PropNames.unlit_states():
			check_eq(parts_drawn(kind, str(state)), 0, "A %s %s draws no fire" % [state, kind])
	var spec: Dictionary = MapProps.standing(PropNames.kind_row("torch"), PropNames.kind_row("torch"))
	check(flames_of(spec, "") > 0, "A whole torch draws a flame")
	for state: String in PropNames.unlit_states():
		if state != "empty":
			check_eq(flames_of(spec, state), 0, "A %s torch burns no flame" % state)
	check_holder()
	end_test(1 if failed else 0)

func check_holder() -> void:
	var holder: Node3D = stand(PropNames.kind_row("torch"), "empty")
	var drawn: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
	var names: Array = drawn.map(func(node: Node) -> String: return String(node.name).rstrip("0123456789"))
	names.sort()
	check_eq(names, ["Mount", "MountArm"], "An empty holder draws its plate and arm and nothing else")
	holder.get_parent().free()

func stand(spec: Dictionary, state: String) -> Node3D:
	var group := Node3D.new()
	root.add_child(group)
	var slot: Dictionary = PropLooks.tagged_slot({"position": Vector3.ZERO, "yaw": 0.0}, {"state": state}, null)
	var holder: Node3D = MapProps.place(group, spec, "", slot, null)
	if not state.is_empty():
		check(holder.find_children("*", "FireView", true, false).is_empty(), "An unlit prop has no flame")
		check(holder.find_children("*", "Light3D", true, false).is_empty(), "An unlit prop has no light")
		check(holder.find_children("LampGlow", "MeshInstance3D", true, false).is_empty(), "An unlit prop has no glow")
	return holder

func parts_drawn(kind: String, state: String) -> int:
	var holder: Node3D = stand(PropNames.kind_row(kind), state)
	var count: int = holder.find_children("*", "RoomObjectView", true, false).size()
	holder.get_parent().free()
	return count

func flames_of(spec: Dictionary, state: String) -> int:
	var holder: Node3D = stand(spec, state)
	check(not holder.find_children("*", "MeshInstance3D", true, false).is_empty(), "The torch model remains visible")
	var count: int = holder.find_children("*", "FireView", true, false).size()
	holder.get_parent().free()
	return count
