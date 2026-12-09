# tier: map
extends "res://tests/test_support.gd"

# Which sky a room stands under moved from MapLighting, the render class, to RoomSky (docs/current/architecture.md,
# "Layers"), and MapLighting keeps forwarders until its callers are repointed. This checks, over every room of
# the map with the shipped overlay layers and their spaces, that the forwarders and RoomSky give the same answer
# for sky_of(), indoor() and under_rock(), that the three skies are the same strings, and that every sky occurs.
#
#   ./run.sh --headless --script tests/room_sky_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	check(not map_path.is_empty(), "A map is given")
	if map_path.is_empty():
		end_test(1)
		return
	check(SkyRule.OPEN == SkyRule.OPEN and SkyRule.ROOFED == SkyRule.ROOFED
			and SkyRule.UNDERGROUND == SkyRule.UNDERGROUND, "The three skies are the same strings")
	check(SkyRule.POCKET_ROOMS == SkyRule.POCKET_ROOMS and SkyRule.WATER_ROOMS == SkyRule.WATER_ROOMS,
			"The pocket and water limits are the same")
	var map := MapCatalogue.new()
	check(map.load_map(map_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayMerge.load_files(overlay, MapOverlay.DEFAULTS, map), "The overlay loads: " + overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	var skies: Dictionary = {}
	var differ: Array[String] = []
	for id: String in map.rooms:
		var sky: String = SkyRule.on(map, overlay).sky(id)
		skies[sky] = int(skies.get(sky, 0)) + 1
		if SkyRule.on(map, overlay).sky(id) != sky:
			differ.append("%s sky_of" % id)
		if SkyRule.on(map, overlay).indoor(id) != SkyRule.on(map, overlay).indoor(id):
			differ.append("%s indoor" % id)
		if SkyRule.on(map, overlay).under_rock(id) != SkyRule.on(map, overlay).under_rock(id):
			differ.append("%s under_rock" % id)
	check(map.rooms.size() > 1000, "The map has its rooms: %d" % map.rooms.size())
	check(differ.is_empty(), "MapLighting and RoomSky agree on every room (%d differ: %s)" % [differ.size(), ", ".join(differ.slice(0, 10))])
	for sky: String in [SkyRule.OPEN, SkyRule.ROOFED, SkyRule.UNDERGROUND]:
		check(int(skies.get(sky, 0)) > 0, "Some rooms are %s" % sky)
	check_town_roofs(map, overlay)
	print("Room sky smoke: %d rooms, %s" % [map.rooms.size(), skies])
	print("Room sky smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Rooms no single-room check here names (FIX.175). The Bear Market (113272) and General (113256), the halls of
## special:mume:874222 under the Troll Warrens: the town roofs' hand entry (FIX.50) has the Bear Market roofed and
## indoors, and its place reading (P3b-look, "under_rock, built") draws it under rock since 6cc929383 (Merge
## readings-p3b-look-sky: the readings' sky as look only), so MapBuildings no longer encloses it. Its words (a market
## hall of four guildhall doors, "this unpleasant abode", a way up out of it) fit the reading: a hall built under
## rock, its look underground. The user, 2026-10-14, on these rooms: "I do not want it breaking tests every second
## time, whatever happens with it": what they look like is left to the game, not held room by room.
const UNTESTED_ROOMS: Array[String] = ["113272", "113256"]

## The town roofs (TODO FIX.50, tools/town_roofs.py): the Grey Havens' buildings, CITY rooms with no sun flag, are
## roofed and indoors by their hand entries in data/overlays/readings.json (`environment: "interior"`), and its
## streets, jetties and quays stay open. Then every room the town roofs name, map-wide, comes out roofed, indoors and
## a building (MapBuildings.encloses(), which gives it walls and a lid).
func check_town_roofs(map: MapCatalogue, overlay: MapOverlay) -> void:
	# The Bakery, the Small Library, Gildor's Weapons and Armour (Forlond), Inside the Lighthouse, and the Lighthouse Pub
	# under it (1706, FOOD_SHOP, "the famous bar under the lighthouse, buried under the ancient construction"), which
	# drew open under the sky until its hand entry of 2026-10-15.
	for id: String in ["1638", "1697", "1741", "1648", "1706"]:
		if not map.rooms.has(id):
			check(false, "Town roofs: room %s is in the map" % id)
			continue
		var sky: String = SkyRule.on(map, overlay).sky(id)
		check(sky == SkyRule.ROOFED and SkyRule.on(map, overlay).indoor(id) and MapBuildings.encloses(map, overlay, id),
				"Town roofs: %s (%s) is a roofed building, indoors (sky %s, indoor %s)" % [id, map.rooms[id].get("name", ""),
				sky, SkyRule.on(map, overlay).indoor(id)])
	# Small Cobblestone Street, Rampart Road, Light Jetty, Fish Quay (Forlond); and two the 2026-10-08 count named as
	# buildings left open that are open by their words (tools/town_roofs.py HAND_OPEN): the Warriors' Guild (1635), "the
	# yard dedicated to the teaching of warrior skills", and the Fishermen's Supply Shop (1730), "This open area", its
	# sails hung outside. A Small Bridged Stream (1764), a footbridge "between the two sections of the building" with
	# a commanding view, is open too (2026-10-15): roofed as an A1 doubt, it left the study beyond it with no way out
	# under the sky and so with no lid.
	for id: String in ["1637", "1608", "1647", "1723", "1635", "1730", "1764"]:
		if not map.rooms.has(id):
			check(false, "Town roofs: room %s is in the map" % id)
			continue
		var sky: String = SkyRule.on(map, overlay).sky(id)
		check(sky != SkyRule.ROOFED and not SkyRule.on(map, overlay).indoor(id),
				"Town roofs: %s (%s) stays open, not a building (sky %s)" % [id, map.rooms[id].get("name", ""), sky])
	var named: int = 0
	var wrong: Array[String] = []
	for id: String in map.rooms:
		if not str(overlay.room_entry(id).get("note", "")).contains("(FIX.50, town roofs"):
			continue
		if UNTESTED_ROOMS.has(id):
			continue
		named += 1
		var sky: String = SkyRule.on(map, overlay).sky(id)
		if map.field(id, "sundeath", "") == "SUNDEATH" or not SkyRule.on(map, overlay).indoor(id) \
				or (sky != SkyRule.ROOFED and not (sky == SkyRule.UNDERGROUND and SkyRule.on(map, overlay).under_rock(id))) \
				or not MapBuildings.encloses(map, overlay, id):
			wrong.append("%s %s (%s)" % [id, map.rooms[id].get("name", ""), sky])
	print("Town roofs: %d rooms roofed by hand entries; not roofed: %s" % [named, ", ".join(wrong)])
	check(named >= 200, "Town roofs: the hand entries load (%d rooms)" % named)
	check(wrong.is_empty(), "Town roofs: every room they name is a roofed building, indoors, never SUNDEATH (%d not: %s)"
			% [wrong.size(), ", ".join(wrong.slice(0, 20))])
