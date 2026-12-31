class_name WayPalette
extends RefCounted
const LapSpy_way_palette = preload("res://tools/lap_spy.gd")
## The one palette of the ways' wood, rope and stone (ARCH.15): a ladder, a rope or a flight of steps is the same colours whichever
## planner made the way (GroundWayBuilder over the ground between two rooms, RoomWaysBuilder inside a room). Muted; the region
## washes them in the material (WayMaterial), so the same place keeps the same look.

const WOOD := Color(0.39, 0.32, 0.25)
const WOOD_DARK := Color(0.29, 0.24, 0.18)
const ROPE := Color(0.55, 0.49, 0.37)
const STONE := Color(0.47, 0.46, 0.43)
## A tread of laid or hewn steps: the stone a shade lower, so that it reads as worn.
const TREAD := Color(0.45, 0.44, 0.41)
const PALE_STONE := Color(0.80, 0.78, 0.72)
const PALE_TREAD := Color(0.70, 0.68, 0.62)
const GRAVEL := Color(0.62, 0.57, 0.48)
