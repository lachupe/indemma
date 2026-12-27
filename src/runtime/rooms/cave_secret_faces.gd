class_name CaveSecretFaces
extends RefCounted
## Which face of a cave shell's hidden way the character knows (DiscoveryPolicy), for the rooms that hang its door and the shell that draws it
## (CaveSecretDraw). Room code asks here; nothing here draws.

## Which face of the side a door stands on while only one is known: 1 the room across (+Z of the side's frame), -1 `view`'s own, 0 both.
## `catalogue`: the map, where the view's build is over (a WayObject draws again after it).
static func face_of(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> int:
	var map: MapCatalogue = catalogue if catalogue != null else view.room_build.catalogue
	var back: String = back_of(view, side, map)
	if back.is_empty():
		return 0
	var own: bool = DiscoveryPolicy.of(map).way_unknown(map, view.id, Grid.SIDES[side])
	var across: bool = DiscoveryPolicy.of(map).way_unknown(map, back.get_slice(":", 0), back.get_slice(":", 1))
	return 0 if own == across else (1 if own else -1)

## "room:direction" of the same hidden way's other end in the shell, "" for none.
static func back_of(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> String:
	var file: TileStore = TileStore.of(catalogue if catalogue != null else view.room_build.catalogue)
	if not file.frame_of.has(view.id):
		return ""
	var row: Dictionary = ((file.frames[file.frame_of[view.id]] as Dictionary).get("secrets", {}) as Dictionary).get("%s:%s" % [view.id, Grid.SIDES[side]], {})
	return "%s:%s" % [row["other"], row["back"]] if not str(row.get("back", "")).is_empty() else ""

## Whether the character may know this end ("room:direction"): always with Discovery off.
static func known(map: MapCatalogue, key: String) -> bool:
	return not DiscoveryPolicy.of(map).way_unknown(map, key.get_slice(":", 0), key.get_slice(":", 1))
