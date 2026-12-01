class_name LandClasses
extends RefCounted

# What the water level of a classes.bin texel (the blue of WorldSurface.class_at() / LayoutLand.land_kind()) says, named once
# (BAKE.20). The levels and the readers' cuts are bake/land_codecs.py's, through the generated LandCodecs; a reader asks here
# instead of holding a number. Several readers want different cuts on purpose (a boat's water is not the sea), each a named one.

## The sea or a lake, which the world draws as water to its edge; a river (WATER_RIVER, about 0.78) is under the cut.
static func is_sea(kind: Color) -> bool:
	return kind.b >= LandCodecs.READ_SEA

## Water the land draws, a river or more (the cut is the shader's river edge); land is under it.
static func is_water(kind: Color) -> bool:
	return kind.b > LandCodecs.READ_RIVER

static func is_land(kind: Color) -> bool:
	return kind.b < LandCodecs.READ_RIVER

## Water enough for a boat to lie there.
static func is_boat_water(kind: Color) -> bool:
	return kind.b >= LandCodecs.READ_BOAT

## The classes' value for a footprint laid with water (SettledLand.ground_class()): what the bake gives a river.
static func river_value() -> Color:
	return Color(0.0, 0.0, LandCodecs.WATER_RIVER, 0.0)
