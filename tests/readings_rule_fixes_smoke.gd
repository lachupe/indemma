# tier: map
extends "res://tests/test_support.gd"

# The two rule fixes the room-reading proofreading found (archive: proofreading/review.md (git tag docs-archive-2026-10-21), group B, 2026-10-03), pinned on
# real rooms of the map by key, with the shipped layers:
#
# - B1: a room MMapper flags SUNDEATH is under the open sky and not indoors, whatever its terrain (INDOORS, TUNNEL), its
#   rock or roof words or its region's stated sky (Moria's) say: tower tops, Zirakzigil's peak, Michel Delving. A hand
#   entry of the room's own still wins over the flag; a deathtrap the map flags SUNDEATH is open too. The rules that
#   find the spaces (SpaceRules.GridSky) do not take the flag yet (reads_sun off; space_rules_map.gd says why).
# - B2: a pair of rooms joined by a way up is a tree (MapElevation's kind "tree", lifted a storey) only where its upper
#   room is up the tree (docs/current/map-knowledge.md, "The dynamic rules"), not for a tree word in either name: The Crown of
#   Weathertop, Beech Forest and A Circle of Trees are not trees; Lorien's flets and talans and Up in the Oak still are,
#   and stand up their trees.
#
#   ./run.sh --headless --script tests/readings_rule_fixes_smoke.gd -- --map=$(tools/store_paths.py map)

const MapReportTool = preload("res://tools/map_report.gd")
const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay
var layout: MapLayout

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	var loaded: Dictionary = MapReportTool.load_map(map_path, MapSource.stack([MapSource.OVERLAY]))
	if loaded.has("error"):
		push_error(str(loaded["error"]))
		failed = true
		end_test(1)
		return
	catalogue = loaded["catalogue"]
	overlay = loaded["overlay"]
	layout = catalogue.layout
	sun_flag()
	hand_over_flag()
	sunlit_deathtraps()
	trees()
	print("Readings rule fixes smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func room(key: String) -> String:
	return SpaceNesting.resolve_key(layout, key) if key.begins_with("mume:") else catalogue.room_of_key(key)

# --- B1 ---

func sun_flag() -> void:
	# key: [name, terrain, what roofed it before]
	var rooms: Dictionary = {
		"mume:7991517": ["The Top of the Tower", "INDOORS", "the INDOORS terrain"],
		"mume:5672285": ["Top of the Tower", "INDOORS", "its roof words"],
		"mume:3234970": ["Battlements of a Tower", "INDOORS", "the INDOORS terrain"],
		"mume:1829749": ["Upon the Peak of Zirakzigil", "MOUNTAINS", "Moria's stated sky and environment"],
		"mume:11555257": ["Michel Delving", "CITY", "its rock words"],
		"mume:15679114": ["Crevice in the Rock", "TUNNEL", "the TUNNEL terrain"],
	}
	for key: String in rooms:
		var id: String = room(key)
		var want: Array = rooms[key]
		if not catalogue.rooms.has(id):
			check(false, "%s (%s) is on the map" % [want[0], key])
			continue
		check(str(catalogue.rooms[id].get("name", "")) == want[0] and catalogue.field(id, "terrain", "") == want[1]
			and catalogue.field(id, "sundeath", "") == "SUNDEATH", "%s (%s) is %s and SUNDEATH on the map" % [want[0], key, want[1]])
		check(RoomSky.sky_of(catalogue, overlay, id) == RoomSky.OPEN,
			"%s is under the open sky, %s notwithstanding: %s" % [want[0], want[2], RoomSky.sky_of(catalogue, overlay, id)])
		check(not MapPresentation.is_indoor(catalogue, overlay, id), "%s is not indoors" % want[0])
	# The region still says underground for Moria's rooms the sun does not reach, a cave's terrain or not.
	var moria: Array[String] = []
	var said := SkyRule.OnLayout.new(catalogue, overlay, layout)
	for id: String in catalogue.rooms:
		if overlay.region_of(catalogue, id) == "moria" and catalogue.field(id, "sundeath", "") != "SUNDEATH" \
				and not catalogue.field(id, "terrain", "") in SkyRule.CAVE_TERRAIN and said.own_stated(id, "sky").is_empty():
			moria.append(id)
			if moria.size() >= 20:
				break
	var under: int = moria.filter(func(id: String) -> bool: return RoomSky.sky_of(catalogue, overlay, id) == RoomSky.UNDERGROUND).size()
	check(not moria.is_empty() and under == moria.size(), "Moria's tunnels the sun does not reach stay under rock: %d of %d" % [under, moria.size()])

## A hand entry of the room's own (its `sky`, its `environment`) still says what is over a SUNDEATH room; its region's
## and its terrain's do not.
func hand_over_flag() -> void:
	var id: String = room("mume:7991517")
	if not catalogue.rooms.has(id):
		check(false, "The Top of the Tower is on the map")
		return
	var rooms: Dictionary = overlay.data["rooms"]
	var kept: Variant = rooms.get(id)
	rooms[id] = {"sky": "roofed", "environment": "interior"}
	var rule := SkyRule.OnLayout.new(catalogue, overlay, layout)
	check(rule.sky(id) == SkyRule.ROOFED and rule.indoor(id),
		"A hand entry of the room's own roofs a SUNDEATH room: %s, indoor %s" % [rule.sky(id), rule.indoor(id)])
	if kept == null:
		rooms.erase(id)
	else:
		rooms[id] = kept
	rule = SkyRule.OnLayout.new(catalogue, overlay, layout)
	check(rule.sky(id) == SkyRule.OPEN and not rule.indoor(id), "and without it the flag stands: %s" % rule.sky(id))
	var unread := SkyRule.OnLayout.new(catalogue, overlay, layout)
	unread.reads_sun = false
	check(unread.sky(id) == SkyRule.ROOFED and unread.indoor(id),
		"A reader that does not take the flag (the rules' GridSky) roofs it as before: %s" % unread.sky(id))

func sunlit_deathtraps() -> void:
	var found: int = 0
	var open: int = 0
	var rule := SkyRule.OnLayout.new(catalogue, overlay, layout)
	for id: String in catalogue.rooms:
		if catalogue.field(id, "sundeath", "") == "SUNDEATH" and rule.deathtrap(id):
			found += 1
			if rule.deathtrap_sky(id) == SkyRule.OPEN and rule.sky(id) == SkyRule.OPEN and not rule.indoor(id):
				open += 1
	check(found > 0 and open == found, "Every deathtrap the map flags SUNDEATH is in the open: %d of %d" % [open, found])

# --- B2 ---

func trees() -> void:
	for key: String in ["mume:10158749", "mume:10600568", "mume:7418198", "mume:11828517", "mume:8460574"]:
		var id: String = room(key)
		var record: Dictionary = layout.elevation_record(id)
		check(catalogue.rooms.has(id) and str(record.get("kind", "")) != "tree"
				and not RoomFacts.stands_aloft(catalogue, overlay, id),
			"%s (%s) is not a tree climb: %s, raised %.2f" % [catalogue.rooms.get(id, {}).get("name", "?"), key, record.get("kind"),
				layout.ground.raise_of(id)])
	# Real climbs: Lorien's flets and talans, an oak's branches.
	# A room a space carries takes its raise from the space, not from the survey's pair: a perch stands over its
	# foot a storey up (cb1cf1b9d, 2026-10-09, the user's answer "Over the foot": OverlaySchema.LAYOUT_OVER), so
	# its two rooms stand in two frames and the survey's find_pairs() counts the pair a crossing and leaves it;
	# the aloft reading is unchanged (FIX.156).
	for key: String in ["mume:2401953", "mume:14241063", "mume:4804875", "mume:11083176"]:
		var id: String = room(key)
		var record: Dictionary = layout.elevation_record(id)
		var carried: bool = layout.space_of(id) != MapLayout.WORLD
		# Adapted (step 2b): it also held "raised over 2.0 and kind tree (or carried by a space)". The raise was the old
		# second solver's; no room of the world frame is raised any more (elevation_of() is 0, the tree climb is the
		# bake's / the space's, step 3/4), so only the aloft reading (RoomFacts.stands_aloft(), unchanged) is held for
		# the rooms the survey no longer pairs. A room a space carries still has its raise from the space.
		check(catalogue.rooms.has(id) and RoomFacts.stands_aloft(catalogue, overlay, id)
				and (not carried or layout.ground.raise_of(id) > 2.0),
			"%s (%s) is still a tree climb, aloft (and a storey up where a space carries it): %s, raised %.2f" % [catalogue.rooms.get(id, {}).get("name", "?"), key,
				str(record.get("kind", "the space " + str(layout.space_of(id)))), layout.ground.raise_of(id)])
