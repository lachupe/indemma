class_name RoomRects
extends RefCounted
const LapSpy_room_rects = preload("res://tools/lap_spy.gd")

# What a hand or a miniature made of the rooms as rectangles, as one state object (ARCH.16): the size, centre and
# scale a room is drawn at and where the rooms of the realised miniatures stand in their own layout. MapLayout holds one
# (`rects`); MapLayout.realise(), RoomPositions and RectIndex write it, the questions of MapLayout (size_of(), scale_of() ...)
# and RectIndex read it.

## The rooms a hand sized, by map id: their rectangle width east and depth north in cells of their frame,
## floats, the `size` a hand gave them (docs/current/map-layout.md, "Rooms as rectangles"). A room not here is a cell wide.
var sizes: Dictionary[String, Vector2] = {}
## The rooms whose rectangle is not centred on their cell middle, by map id: the centre in cells of their
## frame, where a hand position put it between cells or a sized room schema-2 line grows it east and
## north from its cell (hand_shift()). cell_of() is the cell of this centre (centre_cell()).
var centres: Dictionary[String, Vector2] = {}
## The `scale` a hand gave a room contents, by map id (scale_of()).
var scales: Dictionary[String, float] = {}
## Miniatures as rectangles (docs/current/map-layout.md, "Frames and local spaces"; realise()). The rooms of a space drawn as a
## miniature are rooms of the frame it is entered from -- the world, or an instance, out through every
## miniature it is nested in -- at the scale and place its footprint gives: by map id, that frame. A
## room not here stands in the frame of the space that holds it (space_of()).
var realised: Dictionary[String, StringName] = {}
## Where each such room stands in its miniature own layout, the authoring frame the overlay positions in the
## miniature frame are read in: {"cell": Vector3i, "centre": Vector2 or null, "size": Vector2 or null,
## "scale": float or NAN}, as places.local, centres, sizes and scales had it.
var authored: Dictionary[String, Dictionary] = {}

## What apply_spaces() starts from: no size, centre or scale, nothing realised.
func reset() -> void:
	LapSpy_room_rects.lap("room_rects:30")
	sizes.clear()
	LapSpy_room_rects.lap("room_rects:31")
	centres.clear()
	LapSpy_room_rects.lap("room_rects:32")
	scales.clear()
	LapSpy_room_rects.lap("room_rects:33")
	realised.clear()
	LapSpy_room_rects.lap("room_rects:34")
	authored.clear()
