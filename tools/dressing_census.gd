# ticket: FIX.537
extends SceneTree

# One wall dressing per complex (ComplexRule, FIX.537): what every walled room of every complex (an area whose overlay entry says
# `complex: true` beside its `culture`) wears, and why. For each complex:
#
#   rooms      its walled rooms (ComplexRule.WALLED)
#   complex    those wearing the complex's dressing; `kits` counts them by the kit resolve() gave (the people's, its ruined or defiled one)
#   natural    those in the mountain's natural rock, by reason, each listed with its name and why
#   own        those left to their own words (another people's, walls of wood or cloth, a stated masonry), listed
#   mixed      rooms whose resolved walls are NEITHER what the verdict says: a complex room without the people's kit or with a wall look of
#              its own, a natural room with a kit (but its people's hewn one where they cut their stone, MasonryRule.cuts_caves()), a look, worked masonry
#              or a built floor (CITY, INDOORS). Always 0: the rule's own check (tests/dressing_rule_smoke.gd)
#   other_share  (natural + own) / rooms: the share that is not the complex's, reported only (no limit: the user, 2026-12-02, FIX.803)
#
# Read-only; asks the map and the overlay, not a bake.
#
#   ./run.sh --headless --script tools/dressing_census.gd -- --map=$(tools/store_paths.py map) [--out=FILE.json] [--overlay=PATH ...]
#   ... [--space=SPACE]: every room of one place as resolve() dresses it (masonry, kit, look, builder, verdict) and the looks counted

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

func _initialize() -> void:
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.require(), HeadlessWorld.stack(HeadlessWorld.overlays(OS.get_cmdline_user_args())))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		quit(1)
		return
	var space: String = HeadlessWorld.argument("space")
	if not space.is_empty():
		var listing: Dictionary = space_list(loaded["catalogue"], loaded["overlay"], StringName(space))
		for look: String in listing["looks"]:
			print("%4d  %s" % [int(listing["looks"][look]), look])
		for line: Variant in listing["rooms"]:
			print("  %s" % [line])
		var into: String = HeadlessWorld.argument("out")
		if not into.is_empty():
			var file: FileAccess = FileAccess.open(into, FileAccess.WRITE)
			file.store_string(JSON.stringify(listing, "\t"))
			file.close()
		quit(0)
		return
	var report: Dictionary = census(loaded["catalogue"], loaded["overlay"])
	for area: String in report:
		var row: Dictionary = report[area]
		print("%s (%s): %d walled rooms; complex %d %s; natural %d; own %d; mixed %d; other share %.4f" % [area, row["culture"], row["rooms"],
			row["complex"], row["kits"], row["natural"], row["own"], (row["mixed"] as Array).size(), row["other_share"]])
		for why: String in row["reasons"]:
			print("  %4d  %s" % [int(row["reasons"][why]), why])
		for line: Variant in row["listed"]:
			print("  %s %s [%s] %s: %s" % [line["id"], line["name"], line["terrain"], line["wears"], line["why"]])
		for line: Variant in row["mixed"]:
			print("  MIXED %s" % [line])
	var out: String = HeadlessWorld.argument("out")
	if not out.is_empty():
		var file: FileAccess = FileAccess.open(out, FileAccess.WRITE)
		if file == null:
			push_error("Cannot write " + out)
			quit(1)
			return
		file.store_string(JSON.stringify(report, "\t"))
		file.close()
	quit(0)

## Every room of one place (`space`, the layout's) as resolve() dresses it, complex or not: {"looks": {"masonry kit look": count},
## "rooms": [{id, name, terrain, masonry, kit, look, culture, walls, how_walls, wears, why}]}. The before and after of a dressing change.
static func space_list(catalogue: MapCatalogue, overlay: MapOverlay, space: StringName) -> Dictionary:
	var looks: Dictionary = {}
	var rooms: Array = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: Variant in ids:
		if catalogue.layout.space_of(str(id)) != space:
			continue
		var patch: Dictionary = overlay.resolve(catalogue, str(id))
		var said: Dictionary = patch.get("materials", {}) if patch.get("materials") is Dictionary else {}
		var how: Dictionary = said.get("how", {}) if said.get("how") is Dictionary else {}
		var dressing: Dictionary = patch.get("dressing", {}) if patch.get("dressing") is Dictionary else {}
		var row: Dictionary = {"id": str(id), "name": str(catalogue.rooms[id].get("name", "")), "terrain": PlaceFloor.terrain_of(catalogue, str(id)),
			"masonry": str(patch.get("masonry", "")), "kit": str(patch.get("wall_kit", "")), "look": MaterialRule.wall_look(said),
			"culture": WallKitRule.culture_of(said, str(patch.get("culture", ""))), "walls": str(said.get("walls", "")),
			"how_walls": str(how.get("walls", "")), "wears": str(dressing.get("wears", "")), "why": str(dressing.get("why", ""))}
		rooms.append(row)
		var look: String = "%s %s %s" % [row["masonry"], row["kit"] if not str(row["kit"]).is_empty() else "-", row["look"] if not str(row["look"]).is_empty() else "-"]
		looks[look] = int(looks.get(look, 0)) + 1
	return {"looks": looks, "rooms": rooms}

## The floor terrains laid as built paving (the ground shader's CITY and INDOORS type, GroundEdges.TYPES): never under natural walls.
const BUILT_FLOORS: Array[String] = ["CITY", "INDOORS"]

## {area: {culture, rooms, complex, natural, own, kits, reasons, listed, mixed, other_share}} for every complex of `overlay` (the header).
static func census(catalogue: MapCatalogue, overlay: MapOverlay) -> Dictionary:
	var report: Dictionary = {}
	var areas: Dictionary = overlay.data["areas"]
	var names: Array = areas.keys()
	names.sort()
	for area: Variant in names:
		var culture: String = ComplexRule.culture_of(areas[area])
		if not culture.is_empty():
			report[str(area)] = {"culture": culture, "rooms": 0, "complex": 0, "natural": 0, "own": 0, "kits": {}, "reasons": {},
				"listed": [], "mixed": [], "other_share": 0.0}
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return a.naturalnocasecmp_to(b) < 0)
	for id: String in ids:
		var area: String = catalogue.field(id, "area", "")
		# The terrain the rule itself reads (MapOverlay.map_facts(): a natural place is its land's terrain, not a walled room).
		if not report.has(area) or not str(overlay.map_facts(catalogue, id)[0]) in ComplexRule.WALLED:
			continue
		var row: Dictionary = report[area]
		var patch: Dictionary = overlay.resolve(catalogue, id)
		var found: Dictionary = patch.get("dressing", {})
		var wears: String = str(found.get("wears", ""))
		var kit: String = str(patch.get("wall_kit", ""))
		row["rooms"] += 1
		row[wears] = int(row.get(wears, 0)) + 1
		var room_patch: Variant = overlay.data["rooms"].get(id)
		var stated: String = str((room_patch as Dictionary).get("masonry", "")) if room_patch is Dictionary else ""
		var wrong: String = mixed_of(str(row["culture"]), wears, patch, stated)
		# A room in the natural rock stands on the rock's floor, never a street's paving or a people's tiles (PlaceFloor.terrain_of()
		# of a room stated natural, FIX.537): a built floor under natural walls is mixed too.
		var ground: String = PlaceFloor.terrain_of(catalogue, id)
		if wrong.is_empty() and wears == ComplexRule.NATURAL and ground in BUILT_FLOORS:
			wrong = "a natural room on a built floor (%s)" % ground
		if not wrong.is_empty():
			(row["mixed"] as Array).append("%s %s: %s" % [id, str(catalogue.rooms[id].get("name", "")), wrong])
		if wears == ComplexRule.COMPLEX:
			row["kits"][kit] = int(row["kits"].get(kit, 0)) + 1
			continue
		var why: String = "%s: %s" % [wears, generic(str(found.get("why", "")))]
		row["reasons"][why] = int(row["reasons"].get(why, 0)) + 1
		(row["listed"] as Array).append({"id": id, "name": str(catalogue.rooms[id].get("name", "")), "terrain": catalogue.field(id, "terrain", ""),
			"wears": wears, "why": str(found.get("why", ""))})
	for area: String in report:
		var row: Dictionary = report[area]
		row["other_share"] = float(int(row["natural"]) + int(row["own"])) / maxf(1.0, float(row["rooms"]))
	return report

## A reason without the room's own quoted words, to count by.
static func generic(why: String) -> String:
	var at: int = why.find(": \"")
	return why.left(at) if at >= 0 else why

## Why room `patch` (resolved) is drawn in neither dressing its verdict `wears` names, or "".
## `stated` the room's own entry's masonry: a hand's `natural` keeps a cave the mountain's own rock (MasonryRule.cuts_caves()).
static func mixed_of(culture: String, wears: String, patch: Dictionary, stated: String = "") -> String:
	var kit: String = str(patch.get("wall_kit", ""))
	var look: String = MaterialRule.wall_look(patch.get("materials"))
	var masonry: String = str(patch.get("masonry", ""))
	var of_people: String = str(WallKitRule.CULTURE_KITS.get(culture, ""))
	match wears:
		ComplexRule.COMPLEX:
			if not look.is_empty():
				return "a complex room in the wall look %s" % look
			# The people's kit, or what its state or a roof turns it into (WallKitRule.STATE_KITS, ROOFED_KITS).
			var kits: Array = [of_people, WallKitRule.under_roof(of_people)]
			for state: Variant in WallKitRule.STATE_KITS:
				kits.append(str((WallKitRule.STATE_KITS[state] as Dictionary).get(of_people, of_people)))
			# Its people's rock left as the picks cut it (ComplexRule's `cut`): their cut kit (WallKitRule.hewn_kit()).
			kits.append(WallKitRule.hewn_kit(culture))
			if not kit in kits:
				return "a complex room wearing \"%s\" (masonry %s)" % [kit, masonry]
		ComplexRule.NATURAL:
			# A cave of a people who cut their stone is their cut rock (the user, 2026-12-02, FIX.803): straight walls in the
			# hewn kit, the rock's family; anywhere else, or stated natural by hand, the natural rock with no kit.
			var cut: bool = MasonryRule.cuts_caves(culture, stated)
			if bool(patch.get("hewn", false)) != cut or masonry != "natural" or not look.is_empty() \
					or not (kit.is_empty() if not cut else kit in WallKitRule.HEWN_KITS.values()):
				return "a natural room wearing \"%s\", look \"%s\", masonry %s" % [kit, look, masonry]
		ComplexRule.OWN:
			pass
		_:
			return "no verdict"
	return ""
