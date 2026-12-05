class_name LegendHomeWay
extends RefCounted

static func is_doorway(catalogue: MapCatalogue, id: String, side: int, home: StringName, laid: MapLayout) -> bool:
	if MapPresentation.named_opening(catalogue, id, side, true, false) != "":
		return true
	var inner: String = str(laid.front_way(home).get("to", ""))
	return not inner.is_empty() and MapPresentation.named_opening(catalogue, inner, (side + 2) % 4, true, false) != ""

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

static func is_door(catalogue: MapCatalogue, id: String, side: int) -> bool:
	var laid: MapLayout = catalogue.layout
	var home: StringName = laid.door_only(id, side) if laid != null else &""
	return not home.is_empty() and not is_doorway(catalogue, id, side, home, laid)
