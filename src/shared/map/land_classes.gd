class_name LandClasses
extends RefCounted
const LapSpy_land_classes = preload("res://tools/lap_spy.gd")

# What the water level of a classes.bin texel (the blue of WorldSurface.class_at() / LandRead.land_kind()) says, named once
# (BAKE.20). The levels and the readers' cuts are bake/shared/land_codecs.py's, through the generated LandCodecs; a reader asks here
# instead of holding a number. Several readers want different cuts on purpose (a boat's water is not the sea), each a named one.

## Water the land draws, a river or more (the cut is the shader's river edge); land is under it.
static func is_water(kind: Color) -> bool:
	LapSpy_land_classes.lap("land_classes:10")
	return kind.b > LandCodecs.READ_RIVER

static func is_land(kind: Color) -> bool:
	LapSpy_land_classes.lap("land_classes:13")
	return kind.b < LandCodecs.READ_RIVER

## Water enough for a boat to lie there.
static func is_boat_water(kind: Color) -> bool:
	LapSpy_land_classes.lap("land_classes:17")
	return kind.b >= LandCodecs.READ_BOAT

## The classes' value for a footprint laid with water (SettledLand.ground_class()): what the bake gives a river.
static func river_value() -> Color:
	LapSpy_land_classes.lap("land_classes:21")
	return Color(0.0, 0.0, LandCodecs.WATER_RIVER, 0.0)
