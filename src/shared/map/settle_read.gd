class_name SettleRead
extends RefCounted
const LapSpy_settle_read = preload("res://tools/lap_spy.gd")

static func ring_gates() -> Dictionary:
	LapSpy_settle_read.lap("settle_read:5")
	return WallKits.table()["ring_gates"]

static func ring_gate_model(culture: String, named: String = "") -> Dictionary:
	LapSpy_settle_read.lap("settle_read:8")
	var gates: Dictionary = ring_gates()
	LapSpy_settle_read.lap("settle_read:9")
	var models: Dictionary = gates["models"]
	LapSpy_settle_read.lap("settle_read:10")
	var named_gates: Dictionary = gates["named"]
	LapSpy_settle_read.lap("settle_read:11")
	if named_gates.has(named) and ResourceLoader.exists(str(models[named_gates[named]]["path"])):
		LapSpy_settle_read.lap("settle_read:12")
		return models[named_gates[named]]
	LapSpy_settle_read.lap("settle_read:13")
	return models[(gates["cultures"] as Dictionary).get(culture, gates["plain"])]

const DUNLAND_CULTURE: String = "dunlending"

static func palisade_footprint(laid: MapLayout, space: StringName) -> bool:
	LapSpy_settle_read.lap("settle_read:18")
	return laid != null and str(laid.space(space).get("display", "")) == "miniature"

static func ring_on_footprint(laid: MapLayout, space: StringName) -> bool:
	LapSpy_settle_read.lap("settle_read:21")
	return laid != null and str(laid.space(space).get("display", "")) in ["miniature", "instance", "portal"]

const SETTLED_TERRAIN: Array[String] = ["CITY"]

const SETTLED_ICONS: Array[String] = ["town", "village"]

static func facts(layout: MapLayout, space: StringName) -> Dictionary:
	LapSpy_settle_read.lap("settle_read:28")
	var held: Variant = layout.space_facts.get(str(space))
	LapSpy_settle_read.lap("settle_read:29")
	return held if held is Dictionary else {}

static func palisaded(layout: MapLayout, space: StringName) -> bool:
	LapSpy_settle_read.lap("settle_read:32")
	return bool(facts(layout, space).get("p", false))

static func culture(layout: MapLayout, space: StringName) -> String:
	LapSpy_settle_read.lap("settle_read:35")
	return str(facts(layout, space).get("c", ""))

static func gate(layout: MapLayout, space: StringName) -> String:
	LapSpy_settle_read.lap("settle_read:38")
	return str(facts(layout, space).get("g", ""))

static func smial(layout: MapLayout, space: StringName) -> bool:
	LapSpy_settle_read.lap("settle_read:41")
	return bool(facts(layout, space).get("sm", false))

static func home(layout: MapLayout, space: StringName) -> bool:
	LapSpy_settle_read.lap("settle_read:44")
	return bool(facts(layout, space).get("hm", false))

static func legend_house(layout: MapLayout, space: StringName) -> Dictionary:
	LapSpy_settle_read.lap("settle_read:47")
	var held: Variant = facts(layout, space).get("lh")
	LapSpy_settle_read.lap("settle_read:48")
	return held if held is Dictionary else {}
