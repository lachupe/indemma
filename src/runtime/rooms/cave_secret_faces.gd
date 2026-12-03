class_name CaveSecretFaces
extends RefCounted
## Which face of a cave shell's hidden way the character knows (DiscoveryPolicy), for the rooms that hang its door and the shell that draws it
## (CaveSecretDraw). Room code asks here; nothing here draws.

## Whether room `view`'s side `side` is a hidden door of a shell room that the character knows from neither face: it hangs no leaf. One room
## builds a shared side for both, so a door known from the other face still hangs (face_of()).
static func hidden_in_shell(view: MapRoomView, side: int) -> bool:
	if view.room_build == null or not view.room_build.in_shell(view.id):
		return false
	var map: MapCatalogue = view.room_build.catalogue
	if map.discovery == null or not map.discovery.secret_unknown(map, view.id, Grid.SIDES[side]):
		return false
	var back: String = back_of(view, side)
	return back.is_empty() or map.discovery.secret_unknown(map, back.get_slice(":", 0), back.get_slice(":", 1))

## Which face of the side a door stands on while only one is known: 1 the room across (+Z of the side's frame), -1 `view`'s own, 0 both.
## `catalogue`: the map, where the view's build is over (a WayObject draws again after it).
static func face_of(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> int:
	var map: MapCatalogue = catalogue if catalogue != null else view.room_build.catalogue
	var back: String = back_of(view, side, map)
	if map.discovery == null or back.is_empty():
		return 0
	var own: bool = map.discovery.secret_unknown(map, view.id, Grid.SIDES[side])
	var across: bool = map.discovery.secret_unknown(map, back.get_slice(":", 0), back.get_slice(":", 1))
	return 0 if own == across else (1 if own else -1)

## "room:direction" of the same hidden way's other end in the shell, "" for none.
static func back_of(view: MapRoomView, side: int, catalogue: MapCatalogue = null) -> String:
	var file: CaveShellFile = CaveShellFile.of(catalogue if catalogue != null else view.room_build.catalogue)
	if not file.frame_of.has(view.id):
		return ""
	var row: Dictionary = ((file.frames[file.frame_of[view.id]] as Dictionary).get("secrets", {}) as Dictionary).get("%s:%s" % [view.id, Grid.SIDES[side]], {})
	return "%s:%s" % [row["other"], row["back"]] if not str(row.get("back", "")).is_empty() else ""

## Whether the character may know this end ("room:direction"): always with Discovery off.
static func known(map: MapCatalogue, key: String) -> bool:
	return map.discovery == null or not map.discovery.secret_unknown(map, key.get_slice(":", 0), key.get_slice(":", 1))
