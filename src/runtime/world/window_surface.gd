class_name WindowSurface
extends Node3D
## What a MapWindow shows that the local spaces' roots (LocalSpaceRoot) ask of it: the catalogue, the rooms drawn, the frame
## and the window's origin, and whether the rooms are drawn in detail. MapWindow extends it and owns the rest. A root names
## this, not MapWindow, so the bake (which builds roots) reaches none of the window (ARCH.22).

var catalogue: MapCatalogue
var views: Dictionary[String, MapRoomView] = {}
var origin := Vector3i.ZERO
var plans := RoomPlans.new()
## The frame whose rooms the window draws: the world, or the local space the body is in. See
## MapLayout and docs/current/map-layout.md, "Frames and local spaces".
var active_frame: StringName = MapLayout.WORLD
## Whether the rooms are drawn in detail. Off in the whole-map view, where the distant map
## already draws every room of the level and the detailed rooms would only add thousands of
## draws too small to read.
var details_shown: bool = true

## Which of its four walls one room shows, and its grid guides with them: MapWindow's own.
func update_owners(_id: String) -> void:
	pass

func shell_draft(_space: StringName) -> HouseDraft:
	return null

func take_portal_draft(_space: StringName) -> HouseDraft:
	return null
