class_name SettleRead
extends RefCounted

const RING_GATE: Dictionary = {"path": "res://assets/props/meshy-openings/Palisade_Gate_Tower.glb", "width": 5.6, "depth": 2.8,
	"height": 4.2, "name": "PalisadeGate"}

const RING_GATE_DUNLAND: Dictionary = {"path": "res://assets/props/meshy-next/Dunland_Palisade_Gate.glb", "width": 5.9, "depth": 1.36,
	"height": 3.2, "name": "PalisadeGateDunland", "opening": 2.8}

const RING_GATE_BRONZE: Dictionary = {"path": "res://assets/props/meshy-p1/Dunland_Bronze_Gate.glb", "width": 5.9, "depth": 1.24,
	"height": 3.2, "name": "PalisadeGateBronze", "opening": 3.8}

static func ring_gate_model(culture: String, named: String = "") -> Dictionary:
	if named == "bronze" and ResourceLoader.exists(str(RING_GATE_BRONZE["path"])):
		return RING_GATE_BRONZE
	return RING_GATE_DUNLAND if culture in [DUNLAND_CULTURE, ORC_CULTURE] else RING_GATE

const DUNLAND_CULTURE: String = "dunlending"

const ORC_CULTURE: String = "orcish"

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
