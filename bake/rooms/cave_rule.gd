class_name CaveRule
extends RefCounted


const FAMILIES: Dictionary = {"natural": "cavekit", "worked": "dungeonkit"}
const DEFAULT_FAMILY: String = "natural"
const ROOT: String = "res://assets/%s/%s.glb"
const WALL_FILE: String = "template-wall"

static func applies_to(terrain: String) -> bool:
	return terrain in ["TUNNEL", "CAVERN"]

static func available(family: String = DEFAULT_FAMILY) -> bool:
	return ResourceLoader.exists(ROOT % [str(FAMILIES.get(family, FAMILIES[DEFAULT_FAMILY])), WALL_FILE])

static func default_family(terrain: String) -> String:
	return "natural" if applies_to(terrain) else "worked"
