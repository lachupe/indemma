class_name FrameState
extends RefCounted
## What a MapWindow draws and holds for one frame and storey, as it is put away in the frame cache (FrameCache.Entry.state)
## and taken up again: what MapWindow.hide_frame() hands back and show_frame() takes (ARCH.14). It replaces the string-keyed
## dictionary those two used to pass, so that a field is spelled once and a missing one is a compile error.
##
## The window and its subsystems each stash their own fields into it (`stash(state)`) when the frame is put away and adopt
## them again (`restore(state)`) when it is shown: `views`, `masses` and the two "to look at" sets `stale`/`owners_dirty`
## are the window's own, `resting` the rooms at rest (RestingPool), `roofs`, `stale_roofs`, `roofs_dirty` the lids
## (WindowRoofs), `space_roots` the local spaces' roots (LocalSpaces), `faded` the rooms with a wall faded (WallFade).
## `ahead` is written by none of them: ReachPreload sets it on a frame it builds rooms into before the body has been
## there (never drawn).
##
## Holds nodes that stay children of the window, hidden; the cache owns them while it holds the entry. Main thread only.

## The frame the entry stands for (the window's `active_frame` when it was put away).
var frame: StringName = &""
## The rooms the frame drew.
var views: Dictionary[String, MapRoomView] = {}
## The rooms kept built beside them and never drawn there: at rest, or built ahead of the body.
var resting: Dictionary[String, MapRoomView] = {}
var roofs: Dictionary[String, MapRoof] = {}
var space_roots: Dictionary[StringName, LocalSpaceRoot] = {}
var masses: Dictionary[Vector3i, Node3D] = {}
## The rooms and lids a reload left standing until those built again replace them (MapWindow._stale, WindowRoofs.stale_roofs).
var stale: Dictionary[String, bool] = {}
var stale_roofs: Dictionary[String, bool] = {}
## Among `stale`, the rooms waiting for a side they freed and now show, true where that is the only reason (MapWindow._side_stale): kept with the frame, so
## that a room whose side is no longer shown when the frame comes back is not built again for nothing (still_wants_side()).
var side_stale: Dictionary[String, bool] = {}
## The rooms whose walls, and the lids, that still wait to be looked at (MapWindow._owners_dirty, WindowRoofs.roofs_dirty).
var owners_dirty: Dictionary[String, bool] = {}
var roofs_dirty: Dictionary[String, bool] = {}
## The rooms with a wall faded, by the instance id of the view faded (WallFade.faded_rooms).
var faded: Dictionary[String, int] = {}
## Whether it is a frame made for rooms built ahead of the body (ReachPreload.build_ahead()): the window then resumes
## the boundaries of its rooms when it is shown (MapWindow.resume_boundaries()).
var ahead: bool = false

func _init(for_frame: StringName = &"") -> void:
	frame = for_frame

## The dictionaries of nodes, for what frees them: views, resting, roofs, space_roots, masses.
func node_groups() -> Array[Dictionary]:
	var groups: Array[Dictionary] = []
	groups.append(views)
	groups.append(resting)
	groups.append(roofs)
	groups.append(space_roots)
	groups.append(masses)
	return groups

## Every valid node the state holds, in the order of node_groups().
func nodes() -> Array[Node]:
	var found: Array[Node] = []
	for group: Dictionary in node_groups():
		for item: Variant in group.values():
			if is_instance_valid(item) and item is Node:
				found.append(item)
	return found

## How many rooms it holds: those drawn and those at rest.
func room_count() -> int:
	return views.size() + resting.size()

## Whether it holds a room, drawn when it was put away or at rest.
func has_room(room: String) -> bool:
	return views.has(room) or resting.has(room)

## Whether it holds nothing the window would draw or free.
func is_empty() -> bool:
	return room_count() == 0 and roofs.is_empty() and space_roots.is_empty() and masses.is_empty()
