extends SceneTree

# Today's rules' answers on the decisive verdicts for EVERY room of the map, for the proofreading's step 6
# (docs/current/map-knowledge.md, "Proofreading"): the zone pilot's
# tools/room_reading_probe.gd generalised to the whole map, with which branch of each rule gave its answer so that
# a disagreement can be traced to a file and line. Read only: the shipped layers, nothing written but --out.
# tools/proofreading_rules.py joins the result with the stored readings.
#
#   ./run.sh --headless --no-header --script tools/proofreading_rules_probe.gd -- \
#       --map=$(tools/store_paths.py map) --out=<readings-runs>/proofreading/rules/rules.jsonl
#
# One JSON object a line, per room:
#   id, key (SpaceNesting.key_of), name, terrain, sun (the map's sun flag), z (MMapper's), frame, space
#   sky        RoomSky.sky_of(), and `sky_by`: the branch of SkyRule.sky() that answered (sky_rule.gd, the line
#              numbers in SKY_LINE), worked out by asking a SkyRule.OnLayout over the same map, overlay and layout
#              the same questions in the same order; `sky_check` is false where that second asking disagrees with
#              RoomSky's answer (it should never be); `sky_stated_by` names the layer entry
#              behind a stated sky (the room's own, its region's, its terrain's)
#   indoor     MapPresentation.is_indoor() and `indoor_by` (SkyRule.indoor(): environment, deathtrap, terrain,
#              city_no_sun, none)
#   aloft      RoomFacts.stands_aloft() and `aloft_by` (the veto that stopped it or the branch that said yes)
#   height     GroundHeight.raise_of() (the room's raising off its level), `surface` (the land under it),
#              `floor` (floor_of(): both), the elevation record's kind, origin, evidence and group
#   storey     MapLayout.storey_of() (its cell's storey in its frame) and storey_in_space() (a miniature's storey
#              less its entrance's), in_open_space(), and whether its space is a miniature
#   ways       per exit direction, the targets' ids, frames, floors and storeys (for the reading's rises and the room's
#              height against the rooms right round it)
#   maze       MazeRule.is_maze() (the map's one maze rule, MapCatalogue.maze) and `random` (MazeMist's: any side
#              RANDOM, the user's "stored maze fact")
#   spans      the span props (bridges) the overlay gives the room

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const GeoTool = preload("res://tools/geo_tool.gd")
const MazeMist = preload("res://src/runtime/world/maze_mist.gd")

## Where in src/shared/map/sky_rule.gd each branch of SkyRule.sky() returns (checked 2026-10-03 after the B1 fix: the
## sun flag's branch).
const SKY_LINE: Dictionary = {"stated": 151, "sundeath": 154, "deathtrap": 157, "cave_terrain": 159, "town_under_rock": 162,
	"town_enclosed_by_rock": 162, "town_roofed_words": 166, "indoor": 168, "sealed_by_rock": 170,
	"sunless_water": 172, "open": 173}
const WAYS: Array[String] = ["north", "east", "south", "west", "up", "down"]

func _initialize() -> void:
	var map_path: String = ""
	var out_path: String = ""
	map_path = HeadlessWorld.argument("map", map_path)
	out_path = HeadlessWorld.argument("out", out_path)
	if map_path.is_empty() or out_path.is_empty():
		printerr("proofreading_rules_probe needs --map= and --out=")
		quit(2)
		return
	var started: int = Time.get_ticks_msec()
	var tool := GeoTool.new()
	var stack: Dictionary = GeoTool.stack_for(PackedStringArray(["--shipped"]))
	var trouble: String = tool.load_world(map_path, stack["layers"], "")
	if not trouble.is_empty():
		printerr(trouble)
		quit(1)
		return
	var loaded: int = Time.get_ticks_msec()
	var catalogue: MapCatalogue = tool.catalogue
	var overlay: MapOverlay = tool.overlay
	var layout: MapLayout = catalogue.layout
	catalogue.maze.adopt(overlay)
	var explain := SkyRule.OnLayout.new(catalogue, overlay, layout, true)
	var out := FileAccess.open(out_path, FileAccess.WRITE)
	if out == null:
		printerr("cannot write " + out_path)
		quit(1)
		return
	var ids: Array = catalogue.rooms.keys()
	ids.sort_custom(func(a: String, b: String) -> bool: return int(a) < int(b))
	var mismatches: int = 0
	for id: String in ids:
		var sky: String = RoomSky.sky_of(catalogue, overlay, id, layout)
		var by: String = sky_branch(explain, id)
		var check: bool = explain.sky(id) == sky
		if not check:
			mismatches += 1
		var record: Dictionary = layout.elevation_record(id)
		var ways: Dictionary = {}
		for direction: String in WAYS:
			var targets: Array = []
			for target: String in ExitRule.of_room(catalogue.rooms, id, direction):
				if catalogue.rooms.has(target):
					targets.append([target, str(layout.frame_of(target)), snappedf(layout.ground.room_floor(target), 0.01), layout.storey_of(target)])
			if not targets.is_empty():
				ways[direction] = targets
		var spans: Array = []
		for prop: String in overlay.room_props(catalogue, id):
			if MapOverlay.is_span(RoomProps.kind_of(prop)):
				spans.append(prop)
		out.store_line(JSON.stringify({"id": id, "key": SpaceNesting.key_of(layout, id),
			"name": str(catalogue.rooms[id].get("name", "")), "terrain": catalogue.field(id, "terrain", "FIELD"),
			"sun": catalogue.field(id, "sundeath", ""), "frame": str(layout.frame_of(id)), "space": str(layout.space_of(id)),
			"sky": sky, "sky_by": by, "sky_stated_by": stated_source(overlay, catalogue, explain, id) if by == "stated" else "", "sky_line": SKY_LINE.get(by, 0), "sky_check": check,
			"indoor": MapPresentation.is_indoor(catalogue, overlay, id, layout), "indoor_by": indoor_branch(explain, id),
			"aloft": RoomFacts.stands_aloft(catalogue, overlay, id, layout), "aloft_by": aloft_branch(catalogue, overlay, id, layout),
			"height": snappedf(layout.ground.raise_of(id), 0.01), "surface": snappedf(layout.ground.ground_under(id), 0.01),
			"floor": snappedf(layout.ground.room_floor(id), 0.01),
			"elevation": {"kind": record.get("kind"), "origin": record.get("origin"), "evidence": record.get("evidence"),
				"group": record.get("group")},
			"storey": layout.storey_of(id), "storey_in_space": layout.storey_in_space(id), "open_space": layout.in_open_space(id),
			"miniature": layout.miniature_space(layout.space_of(id)),
			"ways": ways, "maze": catalogue.maze.is_maze(id), "random": MazeMist.random_sides(catalogue, id).has(true),
			"spans": spans}))
	out.close()
	var done: int = Time.get_ticks_msec()
	printerr("proofreading_rules_probe: %d rooms; load %.1f s, rules %.1f s; %d sky answers the explanation did not reproduce" % [
		ids.size(), (loaded - started) / 1000.0, (done - loaded) / 1000.0, mismatches])
	quit(0)

## The branch of SkyRule.sky() that answers for a room: the same questions in the same order (sky_rule.gd:148-173).
func sky_branch(rule: SkyRule.OnLayout, id: String) -> String:
	if rule.sky_said(id) in SkyRule.SKIES:
		return "stated"
	if rule.sunlit(id) and rule.environment_said(id) != "interior":
		return "sundeath"
	var ground: String = rule.terrain(id)
	if ground == "INDOORS" and rule.deathtrap(id):
		return "deathtrap"
	if ground in SkyRule.CAVE_TERRAIN:
		return "cave_terrain"
	if ground in SkyRule.TOWN_TERRAIN:
		if rule.under_rock(id):
			return "town_under_rock"
		if rule.enclosed_by_rock(id):
			return "town_enclosed_by_rock"
		if rule.roofed_words(id):
			return "town_roofed_words"
	if rule.indoor(id):
		return "indoor"
	if ground in SkyRule.TOWN_TERRAIN and rule.sealed_by_rock(id):
		return "sealed_by_rock"
	if rule.reads_water and ground in SkyRule.WATER_TERRAIN and rule.sunless_water(id):
		return "sunless_water"
	return "open"

## Which layer entry states a room's sky (SkyRule.OnLayout.stated()): the room's own, its
## region's or its terrain's.
func stated_source(overlay: MapOverlay, catalogue: MapCatalogue, rule: SkyRule.OnLayout, id: String) -> String:
	var own: Variant = (overlay.data.get("rooms", {}) as Dictionary).get(id)
	if own is Dictionary and (own as Dictionary).has("sky"):
		return "room"
	var region: Variant = (overlay.data.get("regions", {}) as Dictionary).get(overlay.region_of(catalogue, id))
	if region is Dictionary and (region as Dictionary).has("sky"):
		return "region:" + overlay.region_of(catalogue, id)
	return "terrain:" + rule.terrain(id)

## Why SkyRule.indoor() answers as it does (SkyRule.indoor()).
func indoor_branch(rule: SkyRule.OnLayout, id: String) -> String:
	if not rule.environment_said(id).is_empty():
		return "environment:" + rule.environment_said(id)
	if rule.sunlit(id):
		return "sundeath"
	var ground: String = rule.terrain(id)
	if ground == "INDOORS" and rule.deathtrap(id):
		return "deathtrap"
	if ground in SkyRule.INDOOR_TERRAIN:
		return "terrain"
	if ground == "CITY" and rule.sundeath(id) == "NO_SUNDEATH":
		return "city_no_sun"
	return "none"

## Why RoomFacts.stands_aloft() answers as it does: the veto, what the overlay says (the readings' layer or a hand), or the climb.
func aloft_branch(catalogue: MapCatalogue, overlay: MapOverlay, id: String, layout: MapLayout) -> String:
	if MapPresentation.is_indoor(catalogue, overlay, id, layout):
		return "veto:indoor"
	for prop: String in overlay.room_props(catalogue, id):
		if MapOverlay.is_span(RoomProps.kind_of(prop)):
			return "veto:span"
	var said: Variant = RoomFacts.said_up_a_tree(overlay, id)
	if said != null:
		return "said:%s" % str(said)
	var found: Array[String] = []
	if RoomFacts.climbed_into_tree(catalogue, id):
		found.append("climbed")
	return "+".join(found) if not found.is_empty() else "none"
