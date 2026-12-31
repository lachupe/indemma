class_name LandRead
extends RefCounted
const LapSpy_land_read = preload("res://tools/lap_spy.gd")

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const BANKS: String = "banks"

static func land_kind(layout: MapLayout, cell: Vector3i) -> Color:
	LapSpy_land_read.lap("land_read:8")
	var surface: Object = layout.land.sampler.get_object() if layout.land.sampler.is_valid() else null
	LapSpy_land_read.lap("land_read:9")
	if surface == null or not surface.has_method("class_at"):
		LapSpy_land_read.lap("land_read:10")
		return Color(0, 0, 0, 0)
	LapSpy_land_read.lap("land_read:11")
	return surface.call("class_at", cell.x, cell.y)

static func cell_sea(layout: MapLayout, cell: Vector3i) -> bool:
	LapSpy_land_read.lap("land_read:14")
	var facts: LandCellFacts = cell_facts(layout)
	LapSpy_land_read.lap("land_read:15")
	return facts != null and facts.sea(cell.x, cell.y)

static func cell_land(layout: MapLayout, cell: Vector3i) -> bool:
	LapSpy_land_read.lap("land_read:18")
	var facts: LandCellFacts = cell_facts(layout)
	LapSpy_land_read.lap("land_read:19")
	return facts != null and facts.land(cell.x, cell.y)

static func side_bank(layout: MapLayout, id: String, side: int) -> String:
	LapSpy_land_read.lap("land_read:22")
	if not layout.has_land():
		LapSpy_land_read.lap("land_read:23")
		return ""
	LapSpy_land_read.lap("land_read:24")
	if layout.ground.land.side_banks == null:
		LapSpy_land_read.lap("land_read:25")
		return ""
	LapSpy_land_read.lap("land_read:26")
	if not layout.ground.land.side_banks.has(BANKS, id):
		LapSpy_land_read.lap("land_read:27")
		return ""
	LapSpy_land_read.lap("land_read:28")
	var sides: Variant = layout.ground.land.side_banks.value(BANKS, id, "sides")
	LapSpy_land_read.lap("land_read:29")
	return str(sides[side])

static func cell_facts(layout: MapLayout) -> LandCellFacts:
	LapSpy_land_read.lap("land_read:32")
	if not layout.has_land():
		LapSpy_land_read.lap("land_read:33")
		return null
	LapSpy_land_read.lap("land_read:34")
	return layout.ground.land.land_cells

static func land_sampler(layout: MapLayout) -> Callable:
	LapSpy_land_read.lap("land_read:37")
	return layout.land.sampler

static func under_bridge(layout: MapLayout, id: String) -> String:
	LapSpy_land_read.lap("land_read:40")
	return str(layout.land.under[id][0]) if layout.land.under.has(id) else ""

static func facing_in(layout: MapLayout, asker: String, there: Array) -> String:
	LapSpy_land_read.lap("land_read:43")
	for room: Variant in there:
		LapSpy_land_read.lap("land_read:44")
		var id: String = str(room)
		LapSpy_land_read.lap("land_read:45")
		if not layout.land.under.has(id) or not str(layout.land.under[id][0]) in there:
			LapSpy_land_read.lap("land_read:46")
			continue
		LapSpy_land_read.lap("land_read:47")
		var entry: Array = layout.land.under[id]
		LapSpy_land_read.lap("land_read:48")
		if asker.is_empty() or asker == str(entry[1]) or asker == str(entry[2]):
			LapSpy_land_read.lap("land_read:49")
			return id
		LapSpy_land_read.lap("land_read:50")
		return str(entry[0])
	LapSpy_land_read.lap("land_read:51")
	if layout.paths_drawn and not layout.land.under_paths.is_empty():
		LapSpy_land_read.lap("land_read:52")
		for room: Variant in there:
			LapSpy_land_read.lap("land_read:53")
			var waters: Array = layout.land.under_paths.get(str(room), [])
			LapSpy_land_read.lap("land_read:54")
			if waters.is_empty():
				LapSpy_land_read.lap("land_read:55")
				continue
			LapSpy_land_read.lap("land_read:56")
			if asker.is_empty() or asker == str(waters[1]):
				LapSpy_land_read.lap("land_read:57")
				return str(waters[0])
			LapSpy_land_read.lap("land_read:58")
			if asker == str(waters[0]):
				LapSpy_land_read.lap("land_read:59")
				return str(waters[1])
			LapSpy_land_read.lap("land_read:60")
			return str(room)
	LapSpy_land_read.lap("land_read:61")
	return str(there[0]) if not there.is_empty() else ""

static func border_way(layout: MapLayout, id: String, direction: String) -> Dictionary:
	LapSpy_land_read.lap("land_read:64")
	if layout.land.border_ways.is_empty():
		LapSpy_land_read.lap("land_read:65")
		return {}
	LapSpy_land_read.lap("land_read:66")
	return layout.land.border_ways.get(id + ":" + direction, {})

static func has_ledge(layout: MapLayout, id: String) -> bool:
	LapSpy_land_read.lap("land_read:69")
	return layout.land.ledge_rooms.has(id)

static func deck_banks(layout: MapLayout, id: String) -> Array[String]:
	LapSpy_land_read.lap("land_read:72")
	if not layout.is_deck(id):
		LapSpy_land_read.lap("land_read:73")
		return []
	LapSpy_land_read.lap("land_read:74")
	var banks: Array = layout.land.decks[id][0]
	LapSpy_land_read.lap("land_read:75")
	return [str(banks[0]), str(banks[1])]

static func sync_ground(layout: MapLayout) -> void:
	LapSpy_land_read.lap("land_read:78")
	var land: Object = layout.land.sampler.get_object() if layout.land.sampler.is_valid() else null
	LapSpy_land_read.lap("land_read:79")
	if land != null and land.get_script() == WorldSurfaceScript:
		LapSpy_land_read.lap("land_read:80")
		layout.ground.attach(land)
	else:
		LapSpy_land_read.lap("land_read:82")
		layout.ground.attach_sampler(layout.land.sampler)

static func take_land(layout: MapLayout, sampler: Callable) -> void:
	LapSpy_land_read.lap("land_read:85")
	layout.land.sampler = sampler
	LapSpy_land_read.lap("land_read:86")
	sync_ground(layout)
	LapSpy_land_read.lap("land_read:87")
	layout.surface_version += 1

static func standing_miniatures(layout: MapLayout) -> Array[Dictionary]:
	LapSpy_land_read.lap("land_read:90")
	var found: Array[Dictionary] = []
	LapSpy_land_read.lap("land_read:91")
	for space: Variant in layout.space_grounds:
		LapSpy_land_read.lap("land_read:92")
		var record: Dictionary = layout.space_grounds[space]
		LapSpy_land_read.lap("land_read:93")
		if record.has("mg"):
			LapSpy_land_read.lap("land_read:94")
			found.append({"space": StringName(str(space)), "rect": FootRead.footprint_rect(layout, StringName(str(space))), "terrain": str(record["mg"])})
	LapSpy_land_read.lap("land_read:95")
	return found

static func climbs_of(layout: MapLayout, id: String) -> Array[Dictionary]:
	LapSpy_land_read.lap("land_read:98")
	var found: Array[Dictionary] = []
	LapSpy_land_read.lap("land_read:99")
	if layout == null or not LandRead.has_ledge(layout, id):
		LapSpy_land_read.lap("land_read:100")
		return found
	LapSpy_land_read.lap("land_read:101")
	for direction: String in ["up", "down"]:
		LapSpy_land_read.lap("land_read:102")
		var way: Dictionary = LandRead.border_way(layout, id, direction)
		LapSpy_land_read.lap("land_read:103")
		if bool(way.get("ledge", false)):
			LapSpy_land_read.lap("land_read:104")
			found.append({"side": int(way["side"]), "to": str(way["to"]), "rise": float(way["rise"]),
				"run": float(way.get("run", 0.0)), "along": float(way.get("along", 0.0)), "flank": int(way.get("flank", -1)),
				"kind": str(way.get("kind", "path")), "by": str(way.get("by", "")), "why": str(way.get("why", "")),
				"lay": str(way.get("lay", "flank")), "lanes": int(way.get("lanes", 1))})
	LapSpy_land_read.lap("land_read:108")
	return found
