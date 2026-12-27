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
	check_orc_smithy()
	var lit_kinds: int = 0
	for kind: String in PropNames.kind_names():
		var names: Array = models_of(PropNames.kind_row(kind))
		var lit: bool = names.any(gives_light)
		if lit:
			lit_kinds += 1
			for model: String in names:
				check(NatureKit.entry_of(model).has("painted_light"), "The lit kind %s's model %s declares painted_light" % [kind, model])
		check_models(kind, PropNames.kind_row(kind), lit)
	check(lit_kinds > 0, "The prop rules hold lit kinds")
	end_test(1 if failed else 0)

func check_holder() -> void:
	var holder: Node3D = stand(PropNames.kind_row("torch"), "empty")
	var drawn: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
	var names: Array = drawn.map(func(node: Node) -> String: return String(node.name).rstrip("0123456789"))
	names.sort()
	check_eq(names, ["Mount", "MountArm"], "An empty holder draws its plate and arm and nothing else")
	holder.get_parent().free()

func check_orc_smithy() -> void:
	for row: Array in [["whole", "orc_forge_bellows", 1.7], ["worn", "orc_forge_bellows", 1.7],
			["broken", "orc_anvil_stump", 0.95], ["ruined", "orc_anvil_stump", 0.95], ["out", "orc_anvil_stump", 0.95]]:
		var holder: Node3D = stand(PropNames.kind_row("smithy"), str(row[0]), "orcish")
		if not PropLooks.unlit(str(row[0])):
			check(not holder.find_children("*", "FireView", true, false).is_empty(), "A %s orc forge burns its flame" % row[0])
		var drawn: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
		var mesh: Mesh = NatureMeshes.mesh(str(row[1]))
		var models: Array[Node] = drawn.filter(func(node: Node) -> bool: return (node as MeshInstance3D).mesh == mesh)
		check_eq(models.size(), 1, "A %s orc smithy draws %s" % [row[0], row[1]])
		if models.size() == 1:
			var tall: float = (models[0] as Node3D).scale.y * NatureKit.height_of(str(row[1]))
			check(is_equal_approx(tall, float(row[2])), "A %s orc smithy stands %.2f tall, not %.2f" % [row[0], row[2], tall])
		holder.get_parent().free()

func models_of(node: Variant) -> Array:
	var names: Array = []
	if node is Array:
		for child: Variant in node:
			names.append_array(models_of(child))
	elif node is Dictionary:
		var spec: Dictionary = node
		if spec.has("piece") or spec.has("any"):
			names.append_array((spec.get("any", [spec.get("piece", "")]) as Array).map(func(entry: Variant) -> String: return PropLooks.model_name(entry)))
		for key: String in spec:
			if key != "any" and key != "carries":
				names.append_array(models_of(spec[key]))
	return names

func gives_light(model: String) -> bool:
	return PropLights.PIECE_KINDS.has(model) or NatureKit.entry_of(model).has("fire") or painted(model)

func painted(model: String) -> bool:
	return bool(NatureKit.entry_of(model).get("painted_light", false))

func check_models(kind: String, node: Variant, lit_kind: bool) -> void:
	if node is Array:
		for child: Variant in node:
			check_models(kind, child, lit_kind)
		return
	if not node is Dictionary:
		return
	var spec: Dictionary = node
	if spec.has("piece") or spec.has("any"):
		var models: Array = spec.get("any", [spec.get("piece", "")])
		var names: Array = models.map(func(entry: Variant) -> String: return PropLooks.model_name(entry))
		for state: String in PropNames.unlit_states():
			if PropLooks.bare(state):
				continue
			var cold: Array = PropLooks.matching_models(models, "", state)
			if lit_kind:
				check(not cold.is_empty(), "A %s %s has a model among %s" % [state, kind, str(names)])
			for model: String in cold:
				check(not painted(model), "A %s %s is never the model %s, its light painted on" % [state, kind, model])
		for state: String in ["", "whole", "worn"]:
			var lit: Array = PropLooks.matching_models(models, "", state)
			for model: String in names:
				check(not painted(model) or model in lit, "A lit %s may still be %s (%s)" % [kind, model, state])
	for key: String in spec:
		if key != "any" and key != "carries":
			check_models(kind, spec[key], lit_kind)

func stand(spec: Dictionary, state: String, appearance: String = "") -> Node3D:
	var group := Node3D.new()
	root.add_child(group)
	var slot: Dictionary = PropLooks.tagged_slot({"position": Vector3.ZERO, "yaw": 0.0}, {"state": state}, null)
	var holder: Node3D = MapProps.place(group, spec, appearance, slot, null)
	if PropLooks.unlit(state):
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
