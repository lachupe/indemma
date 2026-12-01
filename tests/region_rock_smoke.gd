# tier: fast
extends "res://tests/local_spaces_base.gd"

# Mountains by region, the client's half (FEAT.91 package 14): a region's or an area's `land` is a valid overlay field and a bad one
# is not (OverlaySchema.valid_land()); MapOverlay.land_of() lays an area's land over its region's and a room's own over both, key by
# key (MAPEDIT.126: one red mountain in a grey area); RegionRock.
# region_rock_image() colours the cells of a region's hill and mountain rooms with its rock and dip, carries them out over the land
# round them and eases them into the palette's rock by REGION_REACH, and gives nothing where no region says; the hand's spots of rock
# (MAPEDIT.149) lay their colour over it round a point. On made-up rooms: no map is read.

const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

func run() -> void:
	check(OverlaySchema.valid_land({"rock": "6a5651", "strata_dip": 1.5, "form": {"ridge": 1.2, "terrace": 0.4}, "evidence": "words"}),
		"a land with a rock, a dip, form knobs and its evidence is valid")
	check(not OverlaySchema.valid_land({"rock": "not a colour"}) and not OverlaySchema.valid_land({"strata_dip": 3.0})
		and not OverlaySchema.valid_land({"form": {"terrace": 1.5}}) and not OverlaySchema.valid_land({"form": {"cliffs": 1.0}})
		and not OverlaySchema.valid_land({"colour": "6a5651"}), "a bad colour, dip, knob or key is not")
	var overlay := MapOverlay.new()
	overlay.data["regions"] = {"high": {"land": {"rock": "5d6064", "strata_dip": 0.6}}}
	overlay.data["areas"] = {"Peaks": {"region": "high"}, "Red Pass": {"region": "high", "land": {"rock": "6a5651"}}, "Fields": {}}
	var map := MapCatalogue.new()
	add_area_room(map, "1", Vector3i(2, 2, 0), "MOUNTAINS", "Peaks")
	add_area_room(map, "2", Vector3i(12, 2, 0), "HILLS", "Red Pass")
	add_area_room(map, "3", Vector3i(20, 2, 0), "MOUNTAINS", "Fields")
	add_area_room(map, "4", Vector3i(2, 6, 0), "FIELD", "Peaks")
	add_area_room(map, "5", Vector3i(26, 2, 0), "MOUNTAINS", "Peaks")
	overlay.data["rooms"] = {"5": {"land": {"rock": "6a5651", "evidence": "the room's words"}}}
	check(overlay.land_of(map, "1") == {"rock": "5d6064", "strata_dip": 0.6}, "a room's land is its region's: %s" % overlay.land_of(map, "1"))
	check(overlay.land_of(map, "2") == {"rock": "6a5651", "strata_dip": 0.6}, "an area's own over its region's, key by key: %s" % overlay.land_of(map, "2"))
	check(overlay.land_of(map, "3").is_empty(), "none where neither says")
	check(overlay.land_of(map, "5") == {"rock": "6a5651", "strata_dip": 0.6, "evidence": "the room's words"},
		"a room's own land over its area's and region's, key by key: %s" % overlay.land_of(map, "5"))
	var box := WorldSurfaceScript.new()
	box.west = 0
	box.north = 10
	box.width = 30
	box.height = 12
	var rock := Color("62625e")
	var image: Image = RegionRock.region_rock_image(map, overlay, box, rock)
	check(image != null and image.get_width() == 30 and image.get_height() == 12, "one texel a cell of the box")
	var peaks: Color = image.get_pixel(2, 10 - 2)
	check(near(peaks, Color(Color("5d6064"), 0.3)), "a mountain room's cell is its region's rock, its dip over 2: %s" % peaks)
	var red: Color = image.get_pixel(12, 8)
	check(red.r > red.b + 0.03 and absf(red.a - 0.3) < 0.01, "a hill room's cell its area's rock over its region's: %s" % red)
	check(near(image.get_pixel(3, 8), peaks), "whole beside the room")
	var far: Color = image.get_pixel(2, 0)
	check(near(far, Color(rock, 0.5)), "the palette's rock and dip past REGION_REACH: %s" % far)
	var mid: Color = image.get_pixel(2 + 4, 8)
	check(mid.b < peaks.b - 0.004 and mid.b > rock.b + 0.004, "easing between: %s" % mid)
	var own: Color = image.get_pixel(26, 8)
	check(own.r > own.b + 0.03 and absf(own.a - 0.3) < 0.01, "a room's own rock in a grey area: %s" % own)
	var none := MapOverlay.new()
	check(RegionRock.region_rock_image(map, none, box, rock, []) == null, "nothing where no region says")
	# A named range (MAPEDIT.162/330, rock_hand.json `ranges`): its area's rock whole over every cell of its summits, whatever room stands
	# there, and eased out round them; its area's land by name (MapOverlay.land_of_area()).
	overlay.data["areas"]["Blue Range"] = {"region": "high", "land": {"rock": "5a6068"}}
	check(overlay.land_of_area("Blue Range") == {"rock": "5a6068", "strata_dip": 0.6}, "an area's land by its name: %s" % overlay.land_of_area("Blue Range"))
	var ranged: Image = RegionRock.region_rock_image(map, overlay, box, rock,
		[{"area": "Blue Range", "summits": [{"at": [12.0, 2.0], "radius": 1.5}, {"at": [16.0, 2.0], "radius": 1.0}]}])
	for cell: Vector2i in [Vector2i(12, 2), Vector2i(11, 2), Vector2i(13, 3), Vector2i(16, 2)]:
		check(near(ranged.get_pixel(cell.x, 10 - cell.y), Color(Color("5a6068"), 0.3)), "the range's rock whole on its summit's cell %s, the hill room's area notwithstanding: %s" % [cell, ranged.get_pixel(cell.x, 10 - cell.y)])
	check(near(ranged.get_pixel(14, 8), Color(Color("5a6068"), 0.3)), "whole between its summits")
	check(RegionRock.range_cells([{"at": [3.0, 2.0], "radius": 1.0}], 0, 10, 30, 12).size() == 5, "a summit's cells: those within its radius")
	# The hand's spots of rock (MAPEDIT.149, data/overlays/rock_hand.json): whole round the middle, easing into the rock there by
	# the reach, nothing past it, the dip kept.
	var spot: Dictionary = {"id": "RH.0", "at": [10.0, 5.0], "rock": "b8b8b3", "whole": 2.0, "reach": 6.0, "reason": "a test",
		"author": "the test", "made": "2026-10-26"}
	check(RegionRock.valid_spot(spot) and not RegionRock.valid_spot({"at": [1.0, 2.0], "rock": "b8b8b3", "whole": 2.0, "reach": 6.0})
		and not RegionRock.valid_spot(spot.merged({"reach": 1.0}, true)), "a spot needs its colour, a reach over its whole, and who said it")
	var canvas := Image.create(30, 12, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(Color("665b54"), 0.75))
	RegionRock.paint_spots(canvas, 0, 10, [spot] as Array[Dictionary])
	check(near(canvas.get_pixel(11, 10 - 6), Color(Color("b8b8b3"), 0.75)), "the spot's rock whole near its middle, the dip kept: %s" % canvas.get_pixel(11, 4))
	var eased: Color = canvas.get_pixel(14, 10 - 5)
	check(eased.r > Color("665b54").r + 0.02 and eased.r < Color("b8b8b3").r - 0.02, "easing between: %s" % eased)
	check(near(canvas.get_pixel(17, 10 - 5), Color(Color("665b54"), 0.75)) and near(canvas.get_pixel(0, 0), Color(Color("665b54"), 0.75)),
		"the rock there past the reach")
	# The shipped spot round Moria's West-gate (data/overlays/rock_hand.json) is read and kept.
	var gate: Array = RegionRock.rock_spots().filter(func(each: Dictionary) -> bool: return str(each["id"]) == "RH.1")
	check(gate.size() == 1, "the West-gate's spot is read")
	# Caradhras' massif has no room, so its land takes the redhorn from a spot (RH.4): whole over the summit and the shoulders.
	var redhorn: Array = RegionRock.rock_spots().filter(func(each: Dictionary) -> bool: return str(each["id"]) == "RH.4")
	check(redhorn.size() == 1 and str(redhorn[0]["rock"]) == "6a5651", "Caradhras' redhorn spot is read")
	if redhorn.size() == 1:
		for hand: Array in [[379.5, -146.5], [377.5, -149.0], [376.0, -150.0], [379.0, -149.0]]:
			check(Vector2(float(hand[0]), float(hand[1])).distance_to(Vector2(float(redhorn[0]["at"][0]), float(redhorn[0]["at"][1]))) <= float(redhorn[0]["whole"]),
				"the summit or a shoulder %s lies whole in the redhorn" % [hand])
	print("region_rock_smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

## Two colours alike within a step of eight bits.
static func near(a: Color, b: Color) -> bool:
	return absf(a.r - b.r) < 0.01 and absf(a.g - b.g) < 0.01 and absf(a.b - b.b) < 0.01 and absf(a.a - b.a) < 0.01

func add_area_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, area: String) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {"area": area},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain], "area": [area]}, "exits": {}})
