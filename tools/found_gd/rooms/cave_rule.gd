class_name CaveRule
extends RefCounted


static func applies_to(terrain: String) -> bool:
	return terrain in ["TUNNEL", "CAVERN"]

static func default_family(terrain: String, sky: String = "") -> String:
	return "natural" if applies_to(terrain) and sky != SkyRule.ROOFED else "worked"
