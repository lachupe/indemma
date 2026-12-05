class_name CaveRule
extends RefCounted


const ROOT: String = WallKits.CAVE_ROOT

static func applies_to(terrain: String) -> bool:
	return terrain in ["TUNNEL", "CAVERN"]

static func default_family(terrain: String) -> String:
	return "natural" if applies_to(terrain) else "worked"
