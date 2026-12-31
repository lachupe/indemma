class_name RoomPlaces
extends RefCounted
const LapSpy_room_places = preload("res://tools/lap_spy.gd")

# Where the layout put the rooms that stand off their MMapper cell, as one state object (ARCH.16): the cell each member of a
# space stands in, every room a hand or a rule moved and why, the hand's positions and what became of them. MapLayout
# holds one (`places`); RoomPositions, LayoutPlacement, LayoutLand and SpaceEntries write it while the spaces are laid
# out; everyone else asks MapLayout's readers (cell_of(), moved(), moved_rooms() ...) or reads the public lists.

## Where each member of a space stands in its frame, as the local layout stacked it (MapLayout.cell_of()).
var local: Dictionary[String, Vector3i] = {}
## Every room standing off the cell its frame's own layout gives it -- MMapper's cell in the world, the stacked cell in a
## space -- and why: {"by": "hand" or "rule", "rule", "evidence", "from", "anchor"}: the room a rule's move stood it by.
var moved: Dictionary[String, Dictionary] = {}
## Where the local layout stacked a member of a space that a hand moved.
var stacked: Dictionary[String, Vector3i] = {}
## Where a hand put rooms in their frames, by map id: the overlay's `position`s as MapOverlay.room_positions() gives them
## (docs/current/editor-and-map-edits.md, "Hand positions the map moved").
var hand: Dictionary = {}
## The hand's positions that were not applied, each {"room", "reason", "entry"}: the room is in another frame
## now (its frame turned down, gone, or no longer holding the room).
var stale: Array[Dictionary] = []
## The hand's positions that were applied although the rules or MMapper's map now put the room elsewhere than the
## hand's `was` says (TODO 2.22: hand positions always win; `was` is a note, not a guard). Same shape as a
## `stale` entry, reason "moved_by_map" (RoomPositions.stale_entry()).
var base_moved: Array[Dictionary] = []
## Bumped whenever the positions are applied again.
var version: int = 0
## Every exit of the map that does not lead where its direction says on MMapper's own grid, each [anchor, direction,
## target], by the anchor's id: the ones place_detached() looks at. Worked out once per map, and again only when the map
## gains rooms (the count it was made for), since MMapper's cells never change.
var misplaced: Array[Array] = []
var misplaced_rooms: int = -1

var held: Dictionary[String, bool] = {}

func reset(positions: Dictionary) -> void:
	LapSpy_room_places.lap("room_places:37")
	local.clear()
	LapSpy_room_places.lap("room_places:38")
	held.clear()
	LapSpy_room_places.lap("room_places:39")
	moved.clear()
	LapSpy_room_places.lap("room_places:40")
	stacked.clear()
	LapSpy_room_places.lap("room_places:41")
	stale.clear()
	LapSpy_room_places.lap("room_places:42")
	base_moved.clear()
	LapSpy_room_places.lap("room_places:43")
	hand = positions
	LapSpy_room_places.lap("room_places:44")
	version += 1
