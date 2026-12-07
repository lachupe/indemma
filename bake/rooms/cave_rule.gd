class_name CaveRule
extends RefCounted


static func applies_to(terrain: String) -> bool:
	return terrain in ["TUNNEL", "CAVERN"]

static func default_family(terrain: String) -> String:
	return "natural" if applies_to(terrain) else "worked"
