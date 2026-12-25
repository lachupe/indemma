class_name WindowHook
extends Node3D
## A node the MapWindow adds to itself that watches the window and draws for its rooms (MazeMist, Waterfalls, PlaceCover,
## PlaceParticles, PlaceEnvelope, MapFiller, ChimneyShaft). The window attaches itself once in its _init(); the hook asks
## `attached`, never `get_parent()` (ARCH.14). Null until attached, so a hook alone does nothing.

var attached: MapWindow

func attach(to: MapWindow) -> void:
	attached = to

func building() -> bool:
	return false

func forget_meshes() -> void:
	pass
