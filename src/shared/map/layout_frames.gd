class_name LayoutFrames
extends RefCounted
const LapSpy_layout_frames = preload("res://tools/lap_spy.gd")

# The spaces applied and the frames they make, as one state object (ARCH.16): every space by id, the space each room
# belongs to, each space's rooms by cell, how each frame is placed in the world, what is drawn in each frame and entered from
# each room, the groups, and what the editor's questions about crossings and levels memoise. MapLayout holds one
# (`frames`); apply_spaces() and SpaceNesting write it, SpaceEntries, Storeys, LayoutPlacement, the editor's ops and MapLayout's
# readers (space(), space_of(), frame_of(), members_of(), children_of() ...) read it.

## Every space applied, by id, each as MapLayout.space() describes it.
var spaces: Dictionary[StringName, Dictionary] = {}
## The space each member room belongs to, and where it stands in it.
var frame_of: Dictionary[String, StringName] = {}
## Each space's rooms by the cell of its own frame they stand in.
var cells: Dictionary[StringName, Dictionary] = {}
## How each frame is placed in the world, through every frame between: WORLD is the identity.
var chain: Dictionary[StringName, Transform3D] = {}
## The spaces drawn in each frame, and the spaces entered from each room.
var children: Dictionary[StringName, Array] = {}
var fronts_from: Dictionary[String, Array] = {}
## Groups (R4): the spaces an entry says are drawn as a "group", by id, each {"id", "name", "display", "members",
## "claimed", "parent", "front", "entry", "hand", "found", "origin", "evidence"}. Not in `spaces`:
## a group has no frame, no footprint and no model, and takes no room from the space or the world that holds
## it, so nothing that lays out, places, stands or draws the spaces sees it (space() and group_of() do).
var groups: Dictionary[StringName, Dictionary] = {}
## The group each room of a group is in, by map id: the smallest group that names it.
var group_of: Dictionary[String, StringName] = {}
## Every room's exits into it, made the first time a space's crossings are asked for, and made again
## when the map has gained rooms since (the count it was made for).
var incoming: Dictionary[String, Array] = {}
var incoming_rooms: int = -1
## The spaces in the order they were placed (MapLayout.placing_order()), which is the order they are stood in too.
var order: Array[StringName] = []
## The levels of the map, for looking round a patch on every one of them, and the count of rooms they
## were read from.
var levels: Array[int] = []
var levels_rooms: int = -1

## What apply_spaces() starts from: no space, group, frame, chain or crossing from a room. (`incoming` and `levels` are
## made again by the count of rooms they were read from.)
func reset() -> void:
	LapSpy_layout_frames.lap("layout_frames:42")
	spaces.clear()
	LapSpy_layout_frames.lap("layout_frames:43")
	groups.clear()
	LapSpy_layout_frames.lap("layout_frames:44")
	group_of.clear()
	LapSpy_layout_frames.lap("layout_frames:45")
	frame_of.clear()
	LapSpy_layout_frames.lap("layout_frames:46")
	cells.clear()
	LapSpy_layout_frames.lap("layout_frames:47")
	chain.clear()
	LapSpy_layout_frames.lap("layout_frames:48")
	children.clear()
	LapSpy_layout_frames.lap("layout_frames:49")
	fronts_from.clear()
