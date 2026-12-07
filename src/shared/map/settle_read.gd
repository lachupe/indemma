class_name SettleRead
extends RefCounted

static func ring_gates() -> Dictionary:
	return WallKits.table()["ring_gates"]

static func ring_gate_model(culture: String, named: String = "") -> Dictionary:
	var gates: Dictionary = ring_gates()
	var models: Dictionary = gates["models"]
	var named_gates: Dictionary = gates["named"]
	if named_gates.has(named) and ResourceLoader.exists(str(models[named_gates[named]]["path"])):
		return models[named_gates[named]]
	return models[(gates["cultures"] as Dictionary).get(culture, gates["plain"])]

const DUNLAND_CULTURE: String = "dunlending"

static func palisade_footprint(laid: MapLayout, space: StringName) -> bool:
	return laid != null and str(laid.space(space).get("display", "")) == "miniature"

static func ring_on_footprint(laid: MapLayout, space: StringName) -> bool:
	return laid != null and str(laid.space(space).get("display", "")) in ["miniature", "instance", "portal"]

const SETTLED_TERRAIN: Array[String] = ["CITY"]

const SETTLED_ICONS: Array[String] = ["town", "village"]

static func facts(layout: MapLayout, space: StringName) -> Dictionary:
	var held: Variant = layout.space_facts.get(str(space))
	return held if held is Dictionary else {}

static func palisaded(layout: MapLayout, space: StringName) -> bool:
	return bool(facts(layout, space).get("p", false))

static func culture(layout: MapLayout, space: StringName) -> String:
	return str(facts(layout, space).get("c", ""))

static func gate(layout: MapLayout, space: StringName) -> String:
	return str(facts(layout, space).get("g", ""))

static func smial(layout: MapLayout, space: StringName) -> bool:
	return bool(facts(layout, space).get("sm", false))

static func home(layout: MapLayout, space: StringName) -> bool:
	return bool(facts(layout, space).get("hm", false))

static func legend_house(layout: MapLayout, space: StringName) -> Dictionary:
	var held: Variant = facts(layout, space).get("lh")
	return held if held is Dictionary else {}
