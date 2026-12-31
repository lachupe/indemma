class_name PropNames
extends RefCounted
const LapSpy_prop_names = preload("res://tools/lap_spy.gd")

const BRIDGE_KINDS: Array[String] = ["bridge", "bridge_cross"]
const DOORWAY_KINDS: Array[String] = ["archway", "portcullis"]

const WAY_ONLY_KINDS: Array[String] = ["portcullis"]

static func side_owned(name: String) -> bool:
	LapSpy_prop_names.lap("prop_names:10")
	var kind: String = kind_of(name)
	LapSpy_prop_names.lap("prop_names:11")
	return kind in WAY_ONLY_KINDS or (kind in DOORWAY_KINDS and not side_of(name).is_empty())

static func kind_of(name: String) -> String:
	LapSpy_prop_names.lap("prop_names:14")
	return name.get_slice("@", 0).get_slice(":", 0)

static func appearance_of(name: String) -> String:
	LapSpy_prop_names.lap("prop_names:17")
	var base: String = name.get_slice("@", 0)
	LapSpy_prop_names.lap("prop_names:18")
	return base.get_slice(":", 1) if base.contains(":") else ""

static func side_of(name: String) -> String:
	LapSpy_prop_names.lap("prop_names:21")
	return name.get_slice("@", 1) if name.contains("@") else ""

static func names(records: Array[Dictionary]) -> Array[String]:
	LapSpy_prop_names.lap("prop_names:24")
	var result: Array[String] = []
	LapSpy_prop_names.lap("prop_names:25")
	for record: Dictionary in records:
		LapSpy_prop_names.lap("prop_names:26")
		result.append(name_of(record))
	LapSpy_prop_names.lap("prop_names:27")
	return result

static func name_of(record: Dictionary) -> String:
	LapSpy_prop_names.lap("prop_names:30")
	var name: String = str(record["kind"])
	LapSpy_prop_names.lap("prop_names:31")
	var appearance: String = str(record.get("appearance", ""))
	LapSpy_prop_names.lap("prop_names:32")
	if not appearance.is_empty():
		LapSpy_prop_names.lap("prop_names:33")
		name += ":" + appearance
	LapSpy_prop_names.lap("prop_names:34")
	var side: String = str(record.get("side", ""))
	LapSpy_prop_names.lap("prop_names:35")
	if not side.is_empty():
		LapSpy_prop_names.lap("prop_names:36")
		name += "@" + side
	LapSpy_prop_names.lap("prop_names:37")
	return name

const _RULES: JSON = preload("res://data/props/rules.json")
const FILE: String = "data/props/rules.json#"
const KINDS: String = FILE + "kinds"
const DEFAULT_LIMITS: Dictionary = {"max_props": 6, "max_same": 2}

static func _held(section: String) -> Dictionary:
	LapSpy_prop_names.lap("prop_names:45")
	return (_RULES.data as Dictionary).get(section, {})

static func kind_names() -> Array:
	LapSpy_prop_names.lap("prop_names:48")
	return TableParts.names_of(KINDS, _held("kinds"))

static func has_kind(kind: String) -> bool:
	LapSpy_prop_names.lap("prop_names:51")
	return TableParts.has(KINDS, _held("kinds"), kind)

static func kind_row(kind: String) -> Dictionary:
	LapSpy_prop_names.lap("prop_names:54")
	return TableParts.row_of(KINDS, _held("kinds"), kind)

static func kind_value(kind: String, field: String, default: Variant = null) -> Variant:
	LapSpy_prop_names.lap("prop_names:57")
	return TableParts.value_of(KINDS, _held("kinds"), kind, field, default)

static func kind_rows() -> Dictionary:
	LapSpy_prop_names.lap("prop_names:60")
	return TableParts.whole(KINDS, _held("kinds"))

static func unlit_states() -> Array:
	LapSpy_prop_names.lap("prop_names:63")
	return TableParts.whole(FILE + "unlit_states", (_RULES.data as Dictionary).get("unlit_states", []))

static func limits() -> Dictionary:
	LapSpy_prop_names.lap("prop_names:66")
	return DEFAULT_LIMITS.merged(TableParts.whole(FILE + "limits", _held("limits")), true)

static func model_set() -> Dictionary:
	LapSpy_prop_names.lap("prop_names:69")
	return TableParts.whole(FILE + "model_set", _held("model_set"))
