class_name LegendHomeWay
extends RefCounted
## How the way into a legend home reads (FEAT.144, FEAT.141 package 8; LayoutPlacement.door_only()): a door as the user said
## (2026-10-18, "just a door"), or an open doorway where the words say one; its back door is not made secret by a stray HIDDEN.

## Whether the way into legend home `home` across side `side` of room `id` is an open doorway, not a door: the exit has no DOOR and
## the words of the street's room (on this side) or of the home's first room (on the side towards the street) name a gate, gateway,
## doorway or archway (MapPresentation.named_opening()).
static func is_doorway(catalogue: MapCatalogue, id: String, side: int, home: StringName, laid: MapLayout) -> bool:
	if MapPresentation.named_opening(catalogue, id, side, true, false) != "":
		return true
	var inner: String = str(laid.front_way(home).get("to", ""))
	return not inner.is_empty() and MapPresentation.named_opening(catalogue, inner, (side + 2) % 4, true, false) != ""

## The way out of a legend home by its front door is the same door as the way in: it is secret only if the way in is (the census
## readers found the home's side carrying HIDDEN though the text hides nothing, readers/instance-legend-home.md). Returns `entry`
## without the HIDDEN of its door where `id`/`side` is that back door and the street's exit is not secret.
static func back_door(catalogue: MapCatalogue, id: String, side: int, entry: Dictionary, laid: MapLayout) -> Dictionary:
	if not "HIDDEN" in entry.get("door_flags", []):
		return entry
	var home: StringName = laid.space_of(id)
	if str(home).is_empty() or home == MapLayout.WORLD or not LayoutPlacement.door_only(laid.space(home)):
		return entry
	var front: Dictionary = laid.front_way(home)
	if str(front.get("to", "")) != id or MapPresentation.SIDES[side] != MapPresentation.opposite(str(front.get("dir", ""))):
		return entry
	if MapPresentation.secret_door(catalogue.exits_of(str(front.get("room", ""))).get(str(front.get("dir", "")), {})):
		return entry
	var open: Dictionary = entry.duplicate(true)
	open["door_flags"] = (entry.get("door_flags", []) as Array).filter(func(flag: Variant) -> bool: return str(flag) != "HIDDEN")
	return open

## Whether the way across side `side` of room `id` into a legend home is a door with or without the map's DOOR on it (LayoutPlacement.door_only(),
## not an open doorway by the words): one rule for MapPresentation.boundary(), which builds the doorway, and door_entry(), from which the edge bake
## makes the door's record and leaf. Before, only a DOOR made a record, and these doorways hung no leaf (FIX.632: 113504 east, 1919 north,
## 7990 west, 17262 west: "DoorLeafDispatch: ... has no baked leaf").
static func is_door(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var laid: MapLayout = catalogue.layout
	var home: StringName = laid.door_only(id, side) if laid != null else &""
	return not home.is_empty() and not is_doorway(catalogue, id, side, home, laid)
