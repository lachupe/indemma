class_name RoomLifts
extends RefCounted
const LapSpy_room_lifts = preload("res://tools/lap_spy.gd")

# How high the rooms of the miniatures stand off their storeys, as one state object (ARCH.16): MapLayout holds one
# (`lifted`); MapLayout.realise() and Storeys write it, GroundHeight, RectIndex and the questions of MapLayout
# (storey_in_space() ...) read it.

## How high each room of a miniature's floor stands off its miniature's ground: the storeys of its
## miniature over or under the entrance's at the miniature's scale -- a loft over its hall -- and a
## perch over its foot. What ground.raise_of() answers for it. (The floor itself is the bake's: heights.json
## `level`, GroundHeight.miniature_floor(), FIX.366.)
var lifts: Dictionary[String, float] = {}
## Each such room's storey in its own miniature, less the entrance storey's: which storeys are drawn
## with the body where (shown_storeys()).
var subs: Dictionary[String, int] = {}

## What realise() starts from, and unrealise() leaves: no floor, lift or storey.
func reset() -> void:
	LapSpy_room_lifts.lap("room_lifts:19")
	lifts.clear()
	LapSpy_room_lifts.lap("room_lifts:20")
	subs.clear()
