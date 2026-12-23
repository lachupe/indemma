class_name PropNames
extends RefCounted

const DOORWAY_KINDS: Array[String] = ["archway", "portcullis"]

const WAY_ONLY_KINDS: Array[String] = ["portcullis"]

static func side_owned(name: String) -> bool:
	var kind: String = kind_of(name)
	return kind in WAY_ONLY_KINDS or (kind in DOORWAY_KINDS and not side_of(name).is_empty())

static func kind_of(name: String) -> String:
	return name.get_slice("@", 0).get_slice(":", 0)

static func appearance_of(name: String) -> String:
	var base: String = name.get_slice("@", 0)
	return base.get_slice(":", 1) if base.contains(":") else ""

static func side_of(name: String) -> String:
	return name.get_slice("@", 1) if name.contains("@") else ""

static func names(records: Array[Dictionary]) -> Array[String]:
	var result: Array[String] = []
	for record: Dictionary in records:
		result.append(name_of(record))
	return result

static func name_of(record: Dictionary) -> String:
	var name: String = str(record["kind"])
	var appearance: String = str(record.get("appearance", ""))
	if not appearance.is_empty():
		name += ":" + appearance
	var side: String = str(record.get("side", ""))
	if not side.is_empty():
		name += "@" + side
	return name

const _RULES: JSON = preload("res://data/props/rules.json")
const FILE: String = "data/props/rules.json#"
const KINDS: String = FILE + "kinds"
const DEFAULT_LIMITS: Dictionary = {"max_props": 6, "max_same": 2}

static func _held(section: String) -> Dictionary:
	return (_RULES.data as Dictionary).get(section, {})

static func kind_names() -> Array:
	return TableParts.names_of(KINDS, _held("kinds"))

static func has_kind(kind: String) -> bool:
	return TableParts.has(KINDS, _held("kinds"), kind)

static func kind_row(kind: String) -> Dictionary:
	return TableParts.row_of(KINDS, _held("kinds"), kind)

static func kind_value(kind: String, field: String, default: Variant = null) -> Variant:
	return TableParts.value_of(KINDS, _held("kinds"), kind, field, default)

static func kind_column(field: String) -> Dictionary:
	return TableParts.column_of(KINDS, _held("kinds"), field)

static func kind_rows() -> Dictionary:
	return TableParts.whole(KINDS, _held("kinds"))

static func unlit_states() -> Array:
	return TableParts.whole(FILE + "unlit_states", (_RULES.data as Dictionary).get("unlit_states", []))

static func limits() -> Dictionary:
	return DEFAULT_LIMITS.merged(TableParts.whole(FILE + "limits", _held("limits")), true)

static func model_set() -> Dictionary:
	return TableParts.whole(FILE + "model_set", _held("model_set"))
