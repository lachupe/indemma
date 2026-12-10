class_name LandRead
extends RefCounted

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const SIDE_BANKS: String = "side_banks.json"
const BANKS: String = "banks"

static func land_kind(layout: MapLayout, cell: Vector3i) -> Color:
	var surface: Object = layout.land.sampler.get_object() if layout.land.sampler.is_valid() else null
	if surface == null or not surface.has_method("class_at"):
		return Color(0, 0, 0, 0)
	return surface.call("class_at", cell.x, cell.y)

static func cell_sea(layout: MapLayout, cell: Vector3i) -> bool:
	var facts: LandCellFacts = cell_facts(layout)
	return facts != null and facts.sea(cell.x, cell.y)

static func cell_land(layout: MapLayout, cell: Vector3i) -> bool:
	var facts: LandCellFacts = cell_facts(layout)
	return facts != null and facts.land(cell.x, cell.y)

static func side_bank(layout: MapLayout, id: String, side: int) -> String:
	if not layout.has_land():
		return ""
	if layout.land.banks == null:
		push_error("LandRead: the layout's land holds no side banks (%s, FEAT.586)" % SIDE_BANKS)
		return ""
	if not layout.land.banks.has(BANKS, id):
		return ""
	var sides: Variant = layout.land.banks.value(BANKS, id, "sides")
	return str(sides[side])

static func cell_facts(layout: MapLayout) -> LandCellFacts:
	if not layout.has_land():
		return null
	if layout.land.cells == null:
		push_error("LandRead: the layout's land holds no cell facts (land_cells.bin, FEAT.586)")
	return layout.land.cells

static func land_sampler(layout: MapLayout) -> Callable:
	return layout.land.sampler

static func under_bridge(layout: MapLayout, id: String) -> String:
	return str(layout.land.under[id][0]) if layout.land.under.has(id) else ""

static func facing_in(layout: MapLayout, asker: String, there: Array) -> String:
	for room: Variant in there:
		var id: String = str(room)
		if not layout.land.under.has(id) or not str(layout.land.under[id][0]) in there:
			continue
		var entry: Array = layout.land.under[id]
		if asker.is_empty() or asker == str(entry[1]) or asker == str(entry[2]):
			return id
		return str(entry[0])
	if layout.paths_drawn and not layout.land.under_paths.is_empty():
		for room: Variant in there:
			var waters: Array = layout.land.under_paths.get(str(room), [])
			if waters.is_empty():
				continue
			if asker.is_empty() or asker == str(waters[1]):
				return str(waters[0])
			if asker == str(waters[0]):
				return str(waters[1])
			return str(room)
	return str(there[0]) if not there.is_empty() else ""

static func border_way(layout: MapLayout, id: String, direction: String) -> Dictionary:
	if layout.land.border_ways.is_empty():
		return {}
	return layout.land.border_ways.get(id + ":" + direction, {})

static func has_ledge(layout: MapLayout, id: String) -> bool:
	return layout.land.ledge_rooms.has(id)

static func deck_banks(layout: MapLayout, id: String) -> Array[String]:
	if not layout.is_deck(id):
		return []
	var banks: Array = layout.land.decks[id][0]
	return [str(banks[0]), str(banks[1])]

static func sync_ground(layout: MapLayout) -> void:
	var land: Object = layout.land.sampler.get_object() if layout.land.sampler.is_valid() else null
	if land != null and land.get_script() == WorldSurfaceScript:
		layout.ground.attach(land)
		layout.land.cells = land.get("land_cells")
		layout.land.banks = land.get("side_banks")
	else:
		layout.ground.attach_sampler(layout.land.sampler)
		layout.land.cells = null
		layout.land.banks = null

static func take_land(layout: MapLayout, sampler: Callable) -> void:
	layout.land.sampler = sampler
	sync_ground(layout)
	layout.surface_version += 1

static func standing_miniatures(layout: MapLayout) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for space: Variant in layout.space_grounds:
		var record: Dictionary = layout.space_grounds[space]
		if record.has("mg"):
			found.append({"space": StringName(str(space)), "rect": FootRead.footprint_rect(layout, StringName(str(space))), "terrain": str(record["mg"])})
	return found

static func climbs_of(layout: MapLayout, id: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if layout == null or not LandRead.has_ledge(layout, id):
		return found
	for direction: String in ["up", "down"]:
		var way: Dictionary = LandRead.border_way(layout, id, direction)
		if bool(way.get("ledge", false)):
			found.append({"side": int(way["side"]), "to": str(way["to"]), "rise": float(way["rise"]),
				"run": float(way.get("run", 0.0)), "along": float(way.get("along", 0.0)), "flank": int(way.get("flank", -1)),
				"kind": str(way.get("kind", "path")), "by": str(way.get("by", "")), "why": str(way.get("why", "")),
				"lay": str(way.get("lay", "flank")), "lanes": int(way.get("lanes", 1))})
	return found
