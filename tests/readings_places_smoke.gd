# tier: map
extends "res://tests/test_support.gd"

# The place readings' generated layer (data/overlays/readings_places.json, tools/readings_places.py;
# archive: tasks/place-readings/APPLY-PLAN.md (git tag docs-archive-2026-10-21)) as the game takes it up, over the whole map with the shipped layers: every
# room the layer names is a room of the map; a room it gives a `sky` stands under that sky (RoomSky.sky_of()); a room
# it gives a `masonry` (batch M1: natural rock or laid stone for a room read under rock) resolves to that masonry
# through the stack of layers, so no layer over it says another, and stands under the ground, which is what the
# batch was picked by: a wall's stone is stated only where the game draws rock overhead already. And a side of a room
# said to be natural rock is rock from the room across it too (MapPresentation.cave_masonry(), in_rock()).
#
#   ./run.sh --headless --script tests/readings_places_smoke.gd -- --map=/path/to/arda.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	check(not map_path.is_empty(), "A map is given")
	if map_path.is_empty():
		end_test(1)
		return
	var map := MapCatalogue.new()
	check(map.load_map(map_path), map.error)
	var overlay := MapOverlay.new()
	check(OverlayIO.load_files(overlay, MapOverlay.DEFAULTS, map), "The overlay loads: " + overlay.error)
	LayoutSpaces.apply_spaces(map.layout, overlay.spaces())
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_PLACES_LAYER))
	check(layer is Dictionary and (layer as Dictionary).get("rooms") is Dictionary, "The layer reads: %s" % OverlaySchema.READINGS_PLACES_LAYER)
	if not layer is Dictionary:
		end_test(1)
		return
	var rooms: Dictionary = layer["rooms"]
	var lost: Array[String] = []
	var skies: Array[String] = []
	var stones: Array[String] = []
	var above: Array[String] = []
	var faces: Array[String] = []
	var count: Dictionary = {"sky": 0, "masonry": 0, "natural": 0, "worked": 0, "hewn": 0}
	for key: String in rooms:
		var entry: Dictionary = rooms[key]
		var id: String = SpaceNesting.resolve_key(map.layout, SpaceIds.bound_key(key, map))
		if id.is_empty() or not map.rooms.has(id):
			lost.append(key)
			continue
		var name: String = "%s %s (%s)" % [key, map.rooms[id].get("name", ""), id]
		var sky: String = RoomSky.sky_of(map, overlay, id)
		if entry.has("sky"):
			count["sky"] += 1
			if sky != str(entry["sky"]):
				skies.append("%s: %s, the layer's %s" % [name, sky, entry["sky"]])
		if entry.has("masonry"):
			count["masonry"] += 1
			count[str(entry["masonry"])] += 1
			var terrain: String = str(map.field(id, "terrain", ""))
			var patch: Dictionary = overlay.resolve(map, id)
			var drawn: String = str(patch.get("masonry", CaveRule.default_family(terrain)))
			# Walls the room's own words say nobody cut win over the layer's masonry (FIX.476; the user, 2026-11-13: "words decide the
			# look"): a mine the place reading calls hewn whose room says living rock is natural. The owner answers (MasonryRule, FIX.803).
			var wanted: String = MasonryRule.of_words(str(entry["masonry"]), patch.get("materials"), str(map.field(id, "description", "")))
			# Rock cut by hand is drawn in the natural pieces, cut, or in a kit made for cut rock on worked stone (check_hewn()).
			if wanted == "hewn":
				drawn = "hewn" if bool(patch.get("hewn", false)) and (drawn == "natural" or not str(patch.get("wall_kit", "")).is_empty()) else drawn
			if drawn != wanted:
				stones.append("%s: %s, the layer's %s%s" % [name, drawn, entry["masonry"], "" if wanted == str(entry["masonry"]) else " (its words' %s)" % wanted])
			# Under the ground as it is DRAWN: since the look-only sky (8788bee0, 2026-10-10, the user: "Look-only sky")
			# a room's `look_sky` sets the look alone -- the dark of rock, the roof, the walls' stone -- while sky_of() keeps
			# the sky the spaces, frames and storeys are decided by, and a P3b-look masonry line stands under a look of rock.
			var look: String = RoomSky.look_sky_of(map, overlay, id)
			if look != RoomSky.UNDERGROUND:
				above.append("%s: %s%s" % [name, look, "" if look == sky else " (its sky %s)" % sky])
			# A room said to be natural rock has rock on both faces of each side: the room across builds the same wall.
			if str(entry["masonry"]) == "natural":
				for side: int in range(4):
					if MapPresentation.cave_masonry(map, overlay, id, side) != "natural":
						faces.append("%s side %d, its own" % [name, side])
					for other: String in map.layout.beside(id, side):
						var theirs: String = MapPresentation.cave_masonry(map, overlay, other, (side + 2) % 4, [id])
						# A cave across builds its face in its own stone, as between any two caves.
						if theirs != "natural" and not MapPresentation.in_rock(map, overlay, other):
							faces.append("%s side %d from %s (%s): '%s'" % [name, side, other, map.rooms[other].get("name", ""), theirs])
	check(lost.is_empty(), "Every room of the layer is a room of the map (%d are not: %s)" % [lost.size(), ", ".join(lost.slice(0, 8))])
	check(skies.is_empty(), "Every room the layer gives a sky stands under it (%d do not: %s)" % [skies.size(), "; ".join(skies.slice(0, 8))])
	check(stones.is_empty(), "Every room the layer gives a masonry is drawn in it (%d are not: %s)" % [stones.size(), "; ".join(stones.slice(0, 8))])
	check(above.is_empty(), "Every room the layer gives a masonry stands under the ground (%d do not: %s)" % [above.size(), "; ".join(above.slice(0, 30))])
	check(faces.is_empty(), "A side of a room said to be natural rock is rock from both rooms (%d are not: %s)" % [faces.size(), "; ".join(faces.slice(0, 8))])
	# Black Lake (111249, WATER, natural by batch M1) and the open Narrow Valley north of it (110395): the valley's south side.
	if map.rooms.has("110395") and map.rooms.has("111249"):
		check(MapPresentation.cave_masonry(map, overlay, "110395", 2, ["111249"]) == "natural" and MapPresentation.in_rock(map, overlay, "111249")
			and not MapPresentation.in_rock(map, overlay, "110395"), "Black Lake's north wall is rock from the valley's side too")
	check_over(map, layer as Dictionary)
	check_hewn(map, overlay)
	check(int(count["sky"]) >= 8, "The layer states skies: %d" % int(count["sky"]))
	check(int(count["natural"]) > 50 and int(count["worked"]) > 20, "Batch M1 states both stones: %s" % count)
	print("Readings places smoke: %d rooms, %s" % [rooms.size(), count])
	print("Readings places smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## Rock cut by hand (`masonry: hewn`, a place reading's `made: hewn`) as MapOverlay.resolve() hands it on: the place's
## natural rock with `hewn` set for the wall builder, the ceiling and the dressing; for a culture with a kit made for
## cut rock (the orcs' hacked pieces) that kit on worked stone; never a culture's dressed kit, which is `built`.
## Deep Corridor within the Mine (20556, dwarven), Orc Living Area (9331, orcish), Dark Tunnel (7586, a barrow's).
func check_hewn(map: MapCatalogue, overlay: MapOverlay) -> void:
	check("hewn" in OverlaySchema.MASONRY and OverlaySchema.valid_value("masonry", "hewn"), "A layer may say a room's rock is hewn")
	for row: Array in [["20556", "natural", true, ""], ["9331", "worked", true, "orcish_hewn"], ["7586", "natural", true, ""]]:
		var id: String = str(row[0])
		if not map.rooms.has(id):
			check(false, "Room %s is in the map" % id)
			continue
		var entry: Dictionary = overlay.room_entry(id)
		entry["masonry"] = "hewn"
		overlay.set_room_entry(id, entry)
		var patch: Dictionary = overlay.resolve(map, id)
		var kit: String = str(patch.get("wall_kit", ""))
		check(str(patch.get("masonry", "")) == str(row[1]) and bool(patch.get("hewn", false)) == bool(row[2])
			and (kit.begins_with(str(row[3])) if not str(row[3]).is_empty() else WallKitRule.base(kit) != "worked"),
			"%s (%s) said hewn is drawn in %s, hewn %s, kit '%s': %s, %s, '%s'" % [id, map.rooms[id].get("name", ""), row[1], row[2], row[3],
				patch.get("masonry", ""), patch.get("hewn", false), kit])
		check(MapPresentation.in_rock(map, overlay, id), "and its sides are rock from both rooms")

## The perches the layer lays over their foot (`spaces`, `"layout": "over"`: a flet up the ladder of its tree; the
## user, 2026-10-09: "Over the foot"): every room of such a space stands on the foot's spot, each on a storey of its
## own, and a tree's perch is up its tree (RoomFacts.up_a_tree(): the readings say so, ARCH.26), so it is drawn among the boughs.
func check_over(_light: MapCatalogue, layer: Dictionary) -> void:
	# The map as the game lays it out (the rules' spaces are the pipeline's to find).
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(MapSource.require(), MapSource.layers())
	check(result.error.is_empty(), "The map lays out: %s" % result.error)
	if not result.error.is_empty():
		return
	LayoutPipeline.commit(result)
	var map: MapCatalogue = result.catalogue
	var spaces: Dictionary = layer.get("spaces", {})
	var wrong: Array[String] = []
	var trees: int = 0
	# a perch the hand rejects (spaces.json `"state": "rejected"`, MAPEDIT.75: Rocky Plains 8429 is a plain room with its pit under it)
	# is no space of the map: the hand outranks the reading
	var hand: Dictionary = (JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/layout_hand.json")) as Dictionary).get("spaces", {})
	for key: String in spaces:
		# readings_places.json names its perches by the ids before FEAT.83's rekey; the load reads it through the table.
		var now: String = SpaceSchema.rekeyed(key)
		if str((hand.get(now, {}) as Dictionary).get("state", "")) == "rejected":
			continue
		var record: Dictionary = map.layout.space(StringName(SpaceIds.bound_space_id(now, map)))
		if record.is_empty() or str((spaces[key] as Dictionary).get("layout", "")) != OverlaySchema.LAYOUT_OVER:
			wrong.append("%s: not a space of the map laid over" % key)
			continue
		var foot: String = SpaceEntries.front_into(record)
		var storeys: Dictionary = {}
		for id: String in record["members"]:
			if not map.layout.centre_of(id).is_equal_approx(map.layout.centre_of(foot)) or storeys.has(map.layout.storey_in_space(id)):
				wrong.append("%s: %s stands at %s on storey %d, its foot at %s" % [key, map.rooms[id].get("name", ""), map.layout.centre_of(id),
					map.layout.storey_in_space(id), map.layout.centre_of(foot)])
			storeys[map.layout.storey_in_space(id)] = true
			if id != foot and RoomFacts.up_a_tree(map, result.overlay, id):
				trees += 1
	check(wrong.is_empty(), "Every perch laid over its foot stands on its foot's spot, a storey of its own (%d of %d do not: %s)" % [wrong.size(), spaces.size(), "; ".join(wrong.slice(0, 5))])
	check(spaces.size() >= 18 and trees >= 14, "The layer lays %d perches over their foot, %d of them up a tree" % [spaces.size(), trees])
