# tier: fast
extends "res://tests/test_support.gd"

const LIT_KINDS: Array[String] = ["torch", "lamp", "wall_lantern", "candle_stand", "stone_bowl_lamp", "gem_chandelier", "chandelier",
	"campfire", "hearth", "brazier"]
const BURNING: Array[String] = ["outpost_fire_pit_embers", "outpost_campfire_logs", "outpost_spit_roast_fire", "outpost_fire_pit_embers_b",
	"outpost_spit_hide_rack_fire", "arcane_lantern_hanging_a", "arcane_lantern_hanging_b", "arcane_lantern_hanging_c",
	"arcane_lantern_hanging_d", "arcane_lantern_hanging_e", "arcane_lantern_hanging_f", "arcane_lantern_hanging_g",
	"dungeon_hanging_lantern_chain_a", "dungeon_hanging_lantern_chain_b", "single_lantern_post", "alchemy_candelabra_brass",
	"dungeon_candlestick_tall_a", "dungeon_candlestick_tall_b", "dungeon_candelabrum_three", "temple_candelabra_double",
	"temple_candelabra_triple"]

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
	for kind: String in LIT_KINDS:
		check_models(kind, PropNames.kind_row(kind))
	end_test(1 if failed else 0)

func check_holder() -> void:
	var holder: Node3D = stand(PropNames.kind_row("torch"), "empty")
	var drawn: Array[Node] = holder.find_children("*", "MeshInstance3D", true, false)
	var names: Array = drawn.map(func(node: Node) -> String: return String(node.name).rstrip("0123456789"))
	names.sort()
	check_eq(names, ["Mount", "MountArm"], "An empty holder draws its plate and arm and nothing else")
	holder.get_parent().free()

func check_models(kind: String, node: Variant) -> void:
	if node is Array:
		for child: Variant in node:
			check_models(kind, child)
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
			check(not cold.is_empty(), "A %s %s has a model among %s" % [state, kind, str(names)])
			for model: String in cold:
				check(not model in BURNING, "A %s %s is never the burning model %s" % [state, kind, model])
		for state: String in ["", "whole", "worn"]:
			var lit: Array = PropLooks.matching_models(models, "", state)
			for model: String in names:
				check(not model in BURNING or model in lit, "A lit %s may still be %s (%s)" % [kind, model, state])
	for key: String in spec:
		if key != "any" and key != "carries":
			check_models(kind, spec[key])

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
