# tier: parked
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const MapElevation = preload("res://bake/ground/map_elevation.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, name: String, description: String, position: Array, exits: Dictionary = {}) -> Dictionary:
	var entry: Dictionary = {"room_id": id, "server_id": "", "name": name, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": ["NO_SUNDEATH"]}, "exits": {}}
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [str(exits[direction])], "door_name": "", "flags": ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

func run() -> void:
	WayRules.use_rules(true)
	synthetic_checks()
	well_checks()
	WayRules.use_rules(false)
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		await map_checks()
	if failed:
		end_test(1)
		return
	print("PASS: ways up and down stand where their rules put them, one way for the two rooms it joins")
	end_test(0)

static func plan(anchor: Dictionary) -> Vector2:
	var at: Vector3 = WayShape.point(anchor)
	return Vector2(at.x, at.z)

static func same_turn(a: float, b: float) -> bool:
	return is_zero_approx(wrapf(a - b, -PI, PI))

func synthetic_checks() -> void:
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	catalogue.index_room(room("10", "INDOORS", "Hall", "A bare hall.", [0, 0, 0], {"up": "11"}))
	catalogue.index_room(room("11", "INDOORS", "Landing", "Broad stairs lead down to the hall.", [0, 0, 1], {"down": "10"}))
	catalogue.index_room(room("20", "INDOORS", "Cellar", "A sturdy ladder leads up to the kitchen.", [10, 0, 0], {"up": "21"}))
	catalogue.index_room(room("21", "INDOORS", "Kitchen", "A dusty kitchen.", [10, 0, 1], {"down": "20"}))
	catalogue.index_room(room("30", "INDOORS", "Foot of the Tower", "A spiral staircase winds up.", [20, 0, 0], {"up": "31"}))
	catalogue.index_room(room("31", "INDOORS", "In the Tower", "A spiral staircase winds up and down.", [20, 0, 1], {"up": "32", "down": "30"}))
	catalogue.index_room(room("32", "INDOORS", "Top of the Tower", "A spiral staircase winds down.", [20, 0, 2], {"down": "31"}))
	catalogue.index_room(room("40", "INDOORS", "Ground Floor", "Stairs lead up.", [30, 0, 0], {"up": "41"}))
	catalogue.index_room(room("41", "INDOORS", "First Floor", "Stairs lead up and down.", [30, 0, 1], {"up": "42", "down": "40"}))
	catalogue.index_room(room("42", "INDOORS", "Second Floor", "Stairs lead down.", [30, 0, 2], {"down": "41"}))
	catalogue.index_room(room("50", "INDOORS", "Workshop", "A ladder leans against the east wall, leading up to a loft.", [40, 0, 0], {"up": "51"}))
	catalogue.index_room(room("51", "INDOORS", "Loft", "A loft.", [60, 0, 1], {"down": "50"}))
	catalogue.index_room(room("52", "INDOORS", "Gallery", "A flight of stairs leads down to the west.", [40, 10, 1], {"down": "53"}))
	catalogue.index_room(room("53", "INDOORS", "Vault", "A vault.", [60, 10, 0], {"up": "52"}))
	catalogue.index_room(room("60", "MOUNTAINS", "A Peak", "Rock.", [50, 20, 0], {"down": "61"}))
	catalogue.index_room(room("61", "MOUNTAINS", "Below the Peak", "Rock.", [51, 20, -1], {"up": "60"}))
	catalogue.index_room(room("70", "INDOORS", "Barracks", "Straw mats cover the floor.", [70, 0, 0], {"down": "71", "up": "72"}))
	catalogue.index_room(room("71", "INDOORS", "Storeroom", "Sacks.", [71, 0, -1], {"up": "70"}))
	catalogue.index_room(room("72", "INDOORS", "Attic", "Dust.", [71, 1, 1], {"down": "70"}))
	catalogue.index_room(room("80", "INDOORS", "Study", "A plain room.", [100, 0, 0], {"up": "81"}))
	catalogue.index_room(room("81", "INDOORS", "Bedroom", "A plain room.", [100, 0, 1], {"down": "80"}))
	overlay.set_room_entry("80", {"place": {"exit:up": {"at": [-3.0, -4.0], "facing": 90.0}}})
	catalogue.index_room(room("90", "HILLS", "An Old Wall on a Hillside", "Grass.", [120, 0, 0], {"down": "91"}))
	catalogue.index_room(room("91", "FIELD", "A Pass", "Grass.", [120, -1, 0], {"north": "90"}))
	var meadow: Dictionary = room("100", "FIELD", "Open Meadow", "Grass all round.", [130, 0, 0], {"up": "101"})
	(meadow["exits"]["up"]["flags"] as Array).append("CLIMB")
	catalogue.index_room(meadow)
	catalogue.index_room(room("101", "FIELD", "Over the Meadow", "Grass.", [130, 0, 1], {"down": "100"}))
	bake_made_up(catalogue, overlay)

	var sided: Dictionary = GroundWays.plan(catalogue.layout, "90", "91")
	check(not sided.is_empty() and str(sided["piece"]) == "arrow" and str(sided.get("chosen_by", "")) == "side"
		and str(GroundWays.plan(catalogue.layout, "91", "90").get("piece", "")) == "arrow",
		"A way down whose way back is the side between the two rooms is that side, no piece on it: %s" % [sided.get("piece", "none")])
	var peaked: Dictionary = GroundWays.plan(catalogue.layout, "60", "61")
	check(peaked.is_empty() or str(peaked.get("chosen_by", "")) != "side", "a way down with no side exit back keeps its own piece: %s" % [peaked.get("chosen_by", "none")])
	var hall: Dictionary = RoomLayout.resolve(catalogue, overlay, "10", ["up"])["exit:up"]
	var landing: Dictionary = RoomLayout.resolve(catalogue, overlay, "11", ["down"])["exit:down"]
	check(landing["placed_by"] == "linked" and plan(hall).is_equal_approx(plan(landing)),
		"The landing's way down is the hall's flight up, at one point: %s %s and %s %s" % [hall["placed_by"], hall["at"], landing["placed_by"], landing["at"]])
	check(same_turn(WayShape.exit_turn("up", hall) + PI, WayShape.exit_turn("down", landing)),
		"and the flight is turned end for end, its top the landing's floor")
	var cellar: Dictionary = RoomLayout.resolve(catalogue, overlay, "20", ["up"])["exit:up"]
	var kitchen: Dictionary = RoomLayout.resolve(catalogue, overlay, "21", ["down"])["exit:down"]
	check(plan(cellar).is_equal_approx(plan(kitchen)) and same_turn(WayShape.exit_turn("up", cellar), WayShape.exit_turn("down", kitchen)),
		"The kitchen's way down is the cellar's ladder, in the same frame: %s %s" % [cellar["at"], kitchen["at"]])
	var foot: Dictionary = RoomLayout.resolve(catalogue, overlay, "30", ["up"])["exit:up"]
	var middle: Dictionary = RoomLayout.resolve(catalogue, overlay, "31", ["up", "down"])
	var top: Dictionary = RoomLayout.resolve(catalogue, overlay, "32", ["down"])["exit:down"]
	check(middle["exit:up"]["placed_by"] == "well" and plan(middle["exit:up"]).is_equal_approx(plan(middle["exit:down"]))
		and plan(foot).is_equal_approx(plan(middle["exit:down"])) and plan(top).is_equal_approx(plan(foot)),
		"A winding stair through three storeys is one post: %s %s %s %s" % [foot["at"], middle["exit:down"]["at"], middle["exit:up"]["at"], top["at"]])
	var ground: Dictionary = RoomLayout.resolve(catalogue, overlay, "40", ["up"])["exit:up"]
	var first: Dictionary = RoomLayout.resolve(catalogue, overlay, "41", ["up", "down"])
	var second: Dictionary = RoomLayout.resolve(catalogue, overlay, "42", ["down"])["exit:down"]
	check(plan(ground).is_equal_approx(plan(first["exit:down"])) and plan(first["exit:up"]).is_equal_approx(plan(second)),
		"Each storey's flight down is the flight up of the one under it")
	check(not WayShape.stairwell_rect("up", first["exit:up"]).intersects(WayShape.stairwell_rect("down", first["exit:down"])),
		"and the flight up of the middle storey stands clear of its flight down: %s %s" % [first["exit:up"]["at"], first["exit:down"]["at"]])

	var workshop: Dictionary = RoomLayout.resolve(catalogue, overlay, "50", ["up"])["exit:up"]
	check(workshop["placed_by"] == "described" and float(workshop["at"][0]) > 4.0 and not WayShape.arrow_only(workshop)
		and same_turn(WayShape.exit_turn("up", workshop), deg_to_rad(float(WayShape.EXITS["up"]["facing"]) - RoomWays.facing_to("up", 2))),
		"A ladder up to the loft east of the workshop stands against the east wall, its back to it, as it was: %s %s" % [workshop["placed_by"], workshop["at"]])
	var gallery: Dictionary = RoomLayout.resolve(catalogue, overlay, "52", ["down"])["exit:down"]
	check(gallery["placed_by"] == "described" and float(gallery["at"][0]) < -1.0 and not WayShape.arrow_only(gallery),
		"Stairs down \"to the west\" in the gallery's own words stand on the west, whatever the vault's side (the words win, 20 cells off): %s %s" % [gallery["placed_by"], gallery["at"]])
	var vault: Dictionary = RoomLayout.resolve(catalogue, overlay, "53", ["up"])["exit:up"]
	check(vault["placed_by"] in ["default", "toward"] and not vault.has("ground_way") and not WayShape.arrow_only(vault),
		"and the vault, far off with nothing said, has a flight of its own in a corner: %s" % [vault])
	var peak: Dictionary = RoomLayout.resolve(catalogue, overlay, "60", ["down"])["exit:down"]
	var below: Dictionary = RoomLayout.resolve(catalogue, overlay, "61", ["up"])["exit:up"]
	check(peak["placed_by"] == "ground" and below["placed_by"] == "ground" and peak.has("ground_way") and below.has("ground_way")
		and str(peak["to"]) == "61" and str(below["to"]) == "60" and float(peak["at"][0]) > 1.0 and float(below["at"][0]) < -1.0
		and bool(below["drawn_here"]) and not bool(peak["drawn_here"]) and WayShape.arrow_only(peak),
		"A way down to the room east of this one is a way over the ground: this room's end on its east side, the other's on its west, drawn once, by the lower end, the upper end the arrow alone: %s / %s" % [
			peak, below])
	var alone: Dictionary = RoomLayout.resolve(catalogue, overlay, "10", ["up"])["exit:up"]
	var alone_rect: Rect2 = WayShape.stairwell_rect("up", alone)
	check(alone["placed_by"] == "default" and alone_rect.end.y < 0.0 and alone_rect.get_center().x > 0.0,
		"A way up with nothing to say where it goes stands in the far north-east corner, clear of the south half: %s" % alone_rect)
	var barracks: Dictionary = RoomLayout.resolve(catalogue, overlay, "70", ["up", "down"])
	var to_attic: Dictionary = barracks["exit:up"]
	var to_store: Dictionary = barracks["exit:down"]
	check(to_attic["placed_by"] == "ground" and str(to_attic["to"]) == "72" and to_store["placed_by"] == "ground" and str(to_store["to"]) == "71"
		and not bool(to_attic.get("well", false)) and not bool(to_store.get("well", false))
		and bool(to_attic["drawn_here"]) and not bool(to_store["drawn_here"]),
		"A way up to a room beside and a way down to another are ways over the ground, no well, the one up drawn here, the one down the other room's: %s / %s" % [to_attic, to_store])
	var study: Dictionary = RoomLayout.resolve(catalogue, overlay, "80", ["up"])["exit:up"]
	var bedroom: Dictionary = RoomLayout.resolve(catalogue, overlay, "81", ["down"])["exit:down"]
	check(study["placed_by"] == "hand" and OverlayIO.same(study["at"], [-3.0, -4.0]) and plan(bedroom).is_equal_approx(plan(study)),
		"A way up placed by hand stays there, and the room above follows it: %s %s" % [study["at"], bedroom["at"]])
	lean_checks(catalogue, overlay)
	side_passage_checks()

func lean_checks(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var cellar: Dictionary = RoomLayout.resolve(catalogue, overlay, "20", ["up"])["exit:up"]
	var support: Dictionary = cellar.get("support", {})
	check(str(cellar["way"]) in WayRules.CLIMBS and str(support.get("kind", "")) == "face",
		"The cellar's ladder names the wall it stands against: %s" % [support])
	if support.has("side"):
		var side: int = Grid.SIDES.find(str(support["side"]))
		var back: Vector3 = WayShape.in_room("up", cellar, Vector3(0.0, 0.0, WayShape.size_of(cellar).y / 2.0))
		var spot := Vector2(float(support["at"][0]), float(support["at"][1]))
		check(Vector2(back.x, -back.z).distance_to(spot) <= WayRules.SUPPORT_REACH + 0.01 and side >= 0
			and is_zero_approx(wrapf(float(cellar["facing"]) - RoomWays.facing_to("up", side), -180.0, 180.0)),
			"and its back is against it, facing away from it: back %s, the wall at %s" % [back, spot])
	var meadow: Dictionary = RoomLayout.resolve(catalogue, overlay, "100", ["up"])["exit:up"]
	check(not str(meadow["way"]) in WayRules.CLIMBS and str(meadow.get("branch", "")) == "no support"
		and str((meadow.get("support", {}) as Dictionary).get("kind", "")) == "none" and str(meadow.get("climbed", "")) != "",
		"A climb with nothing in its room to lean on stands free, a walked kind: %s %s (%s)" % [meadow["way"], meadow.get("branch", ""), meadow.get("climbed", "")])

func side_passage_checks() -> void:
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	for pair: Array in [["130", "131", [130, 0, 0], [131, 0, -1], "A low cavern. A slope leads down to the east."],
			["140", "141", [140, 0, 0], [140, -1, -1], "A cramped cavern."]]:
		catalogue.index_room(room(str(pair[0]), "CAVERN", "Dark Cavern", str(pair[4]), pair[2], {"down": str(pair[1])}))
		catalogue.index_room(room(str(pair[1]), "TUNNEL", "Low Tunnel", "A tunnel.", pair[3], {"up": str(pair[0])}))
	catalogue.index_room(room("150", "CAVERN", "Cave", "A cave.", [150, 0, 0], {"down": "151"}))
	catalogue.index_room(room("160", "CAVERN", "Cave", "A cave.", [160, 0, 0], {"down": "161"}))
	catalogue.index_room(room("161", "TUNNEL", "Tunnel", "A tunnel.", [161, 0, -1], {"up": "160"}))
	catalogue.index_room(room("162", "TUNNEL", "Tunnel", "A tunnel.", [160, 0, -1], {}))
	catalogue.index_room(room("170", "CAVERN", "Cave", "A cave.", [170, 0, 0], {"down": "171"}))
	catalogue.index_room(room("171", "TUNNEL", "Tunnel", "A tunnel.", [171, 0, -1], {"up": "170"}))
	catalogue.index_room(room("172", "CAVERN", "Cave", "A cave.", [171, 0, 0], {}))
	catalogue.index_room(room("151", "TUNNEL", "Tunnel", "A tunnel.", [151, 0, -1], {"up": "150"}))
	var was_given: bool = WayRules.shell_given
	var was_rooms: Dictionary = WayRules.shell_rooms
	WayRules.shell_given = true
	WayRules.shell_rooms = {"130": true, "131": true, "140": true, "141": true, "160": true, "161": true, "162": true, "170": true, "171": true,
		"172": true}
	bake_made_up(catalogue, overlay)
	var layout: MapLayout = catalogue.layout
	for pair: Array in [["130", "131"], ["140", "141"]]:
		var upper: Dictionary = RoomLayout.resolve(catalogue, overlay, str(pair[0]), ["down"])["exit:down"]
		var lower: Dictionary = RoomLayout.resolve(catalogue, overlay, str(pair[1]), ["up"])["exit:up"]
		var name: String = "%s / %s" % pair
		check(str(upper.get("branch", "")) == "side passage" and str(lower.get("branch", "")) == "side passage",
			"%s: a pair of the cave shell side by side on two storeys takes the branch side passage: %s / %s" % [name, upper.get("branch", "none"), lower.get("branch", "none")])
		if not upper.has("ground_way") or not lower.has("ground_way"):
			continue
		var way: Dictionary = lower["ground_way"]
		check(var_to_str(way) == var_to_str(upper["ground_way"]), "%s: one plan from either end" % name)
		check(bool(lower.get("drawn_here", false)) and str(way["builder"]) == str(pair[1]) and bool(upper.get("drawn_here", false))
			and bool(upper.get("landing", false)) and not bool(lower.get("landing", false)),
			"%s: the lower room owns the piece and the upper draws its landing" % name)
		var a: Vector3 = way["a"]
		var b: Vector3 = way["b"]
		var foot: Vector3 = a if a.y <= b.y else b
		var head: Vector3 = b if a.y <= b.y else a
		var low_rect: Rect2 = layout.rect_of(str(pair[1]))
		var high_rect: Rect2 = layout.rect_of(str(pair[0]))
		var plan_of := func(p: Vector3) -> Vector2: return Vector2(p.x / Grid.SIZE, -p.z / Grid.SIZE)
		check(low_rect.has_point(plan_of.call(foot)) and high_rect.has_point(plan_of.call(head)),
			"%s: the foot stands in the lower room and the head in the upper: %s %s" % [name, foot, head])
		var side: int = GroundWays.side_toward(layout, str(pair[1]), str(pair[0]))
		var toward := Vector2(Grid.OFFSETS[side].x, Grid.OFFSETS[side].y)
		check((plan_of.call(foot) - low_rect.get_center()).dot(toward) > 0.0 and (plan_of.call(head) - high_rect.get_center()).dot(toward) < 0.0,
			"%s: foot and head stand on the halves of their rooms by the shared side" % name)
		var rise: float = head.y - foot.y
		var run: float = Vector2(head.x - foot.x, head.z - foot.z).length()
		check(absf(foot.y - layout.ground.stand_height(str(pair[1]))) < 0.01 and absf(head.y - layout.ground.stand_height(str(pair[0]))) < 0.01
			and absf(rise - Grid.LEVEL_HEIGHT) < 0.01, "%s: the way climbs its storey, floor to floor: %.2f" % [name, rise])
		check(run > 0.0 and rise / run <= GroundWays.PASSAGE_GRADE + 0.01, "%s: no steeper than a passage runs: %.2f" % [name, rise / maxf(run, 0.001)])
		var straight: bool = true
		for p: Vector3 in (way["profile"] as PackedVector3Array):
			var t: float = Vector2(p.x - a.x, p.z - a.z).length() / maxf(run, 0.001)
			straight = straight and absf(p.y - lerpf(a.y, b.y, t)) < 0.01
		check(straight and str(way["piece"]) in ["path", "steps"], "%s: one straight ramp, a path or steps: %s" % [name, way["piece"]])
		check((upper.get("passage", []) as Array).size() == 6 and (lower.get("passage", []) as Array).size() == 6,
			"%s: each end carries the passage the shell opens" % name)
	var slope: Dictionary = RoomLayout.resolve(catalogue, overlay, "130", ["down"])["exit:down"]
	check(str((slope.get("ground_way", {}) as Dictionary).get("piece", "")) == ("path" if str(slope.get("way_kind", "")) == "slope" else "steps"),
		"the piece is by the way's kind: %s for %s" % [(slope.get("ground_way", {}) as Dictionary).get("piece", ""), slope.get("way_kind", "")])
	var outside: Dictionary = RoomLayout.resolve(catalogue, overlay, "150", ["down"])["exit:down"]
	check(str(outside.get("placed_by", "")) == "ground" and not outside.has("branch"), "a pair the shell does not draw keeps its way over the ground")
	var under: Dictionary = RoomLayout.resolve(catalogue, overlay, "161", ["up"])["exit:up"]
	check(str(under.get("branch", "")) != "side passage", "a pair whose rock holds a room under the upper room is no side passage")
	var crowded_up: Dictionary = RoomLayout.resolve(catalogue, overlay, "170", ["down"])["exit:down"]
	var crowded_low: Dictionary = RoomLayout.resolve(catalogue, overlay, "171", ["up"])["exit:up"]
	check(str(crowded_up.get("branch", "")) == "side passage" and (crowded_low.get("passage", []) as Array).size() == 6
		and bool(crowded_low.get("drawn_here", false)), "a room over the lower room leaves the pair a side passage: %s" % crowded_up.get("branch", "none"))
	var stretch: Array = crowded_up.get("passage", [])
	var clear: bool = stretch.is_empty()
	if not clear:
		var start := Vector2(float(stretch[0]), float(stretch[1])) + layout.rect_of("170").get_center() * Grid.SIZE
		var over: Rect2 = Rect2((layout.rect_of("172").get_center() - Vector2(0.5, 0.5)) * Grid.SIZE, Vector2.ONE * Grid.SIZE)
		clear = not over.grow(GroundWays.PASSAGE_KEEP - 0.01).has_point(start)
	check(clear and bool(crowded_up.get("drawn_here", false)) != stretch.is_empty(),
		"the upper room draws and opens only what its storey's rock holds clear of the room over the lower: %s" % [stretch])
	WayRules.shell_given = was_given
	WayRules.shell_rooms = was_rooms

static func count_into(kept: Dictionary = {}) -> int:
	kept["n"] = int(kept.get("n", 0)) + 1
	return int(kept["n"])

func same_with_cache(catalogue: MapCatalogue, overlay: MapOverlay, ids: Array, compared: Array = []) -> Array[String]:
	var differ: Array[String] = []
	var plain: Dictionary = {}
	for id: String in (ids if compared.is_empty() else compared):
		plain[id] = RoomLayout.resolve(catalogue, overlay, id, ["up", "down"])
	var cache: Dictionary = {}
	for id: String in ids:
		var cached: Dictionary = RoomLayout.resolve(catalogue, overlay, id, ["up", "down"], cache)
		if plain.has(id) and var_to_str(cached) != var_to_str(plain[id]):
			differ.append(id)
	return differ

func well_checks() -> void:
	check(count_into() == 1 and count_into() == 1, "A default argument is made anew for every call")
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	catalogue.index_room(room("100", "INDOORS", "Cellar", "Stairs lead up.", [0, 0, 0], {"up": "101"}))
	catalogue.index_room(room("101", "INDOORS", "Hall", "Stairs lead up and down.", [0, 0, 1], {"up": "102", "down": "100"}))
	catalogue.index_room(room("102", "INDOORS", "Gallery", "Stairs lead up and down.", [0, 0, 2], {"up": "103", "down": "101"}))
	catalogue.index_room(room("103", "INDOORS", "Attic", "Stairs lead down.", [0, 0, 3], {"down": "102"}))
	catalogue.index_room(room("110", "INDOORS", "Landing", "A ladder leans against the east wall, leading up to a loft. Stairs lead down.", [10, 0, 0], {"up": "111", "down": "112"}))
	catalogue.index_room(room("111", "INDOORS", "Loft", "A loft.", [10, 0, 1], {"down": "110"}))
	catalogue.index_room(room("112", "INDOORS", "Store", "A store.", [11, 0, -1], {"up": "110"}))
	catalogue.index_room(room("120", "INDOORS", "Under", "Stairs lead up.", [20, 0, 0], {"up": "121"}))
	catalogue.index_room(room("121", "INDOORS", "Middle", "Stairs lead up and down.", [20, 0, 1], {"up": "122", "down": "120"}))
	catalogue.index_room(room("122", "INDOORS", "Over", "Stairs lead down.", [20, 0, 2], {"down": "121"}))
	overlay.set_room_entry("121", {"place": {"exit:up": {"at": [-4.2, 4.5], "facing": 270.0}}})
	bake_made_up(catalogue, overlay)
	for id: String in ["101", "102"]:
		var ways: Dictionary = RoomLayout.resolve(catalogue, overlay, id, ["up", "down"])
		var up: Dictionary = ways["exit:up"]
		var down: Dictionary = ways["exit:down"]
		check(down["placed_by"] == "linked" and up["placed_by"] == "well" and bool(up.get("well", false)) and bool(down.get("well", false)),
			"Storey %s: its flight down stays linked to the storey under it and its flight up joins it: %s / %s" % [id, up["placed_by"], down["placed_by"]])
		check(not WayShape.stairwell_rect("up", up).intersects(WayShape.stairwell_rect("down", down)),
			"and the two flights do not overlap: %s %s" % [WayShape.stairwell_rect("up", up), WayShape.stairwell_rect("down", down)])
		var gap: float = rect_gap(WayShape.stairwell_rect("up", up), WayShape.stairwell_rect("down", down))
		check(gap <= RoomWays.WELL_GAP + 0.05, "and stand together in one well, %.2f apart" % gap)
		check(not WayRules.in_approach("down", down, WayShape.stairwell_rect("up", up))
			and not WayRules.in_approach("up", up, WayShape.stairwell_rect("down", down)),
			"and neither stands where whoever comes off the other walks into the room")
	var hall: Dictionary = RoomLayout.resolve(catalogue, overlay, "101", ["up", "down"])
	var gallery: Dictionary = RoomLayout.resolve(catalogue, overlay, "102", ["up", "down"])
	var attic: Dictionary = RoomLayout.resolve(catalogue, overlay, "103", ["down"])["exit:down"]
	check(plan(gallery["exit:down"]).is_equal_approx(plan(hall["exit:up"])) and plan(attic).is_equal_approx(plan(gallery["exit:up"])),
		"The storeys' stairs chain up one shaft: %s %s / %s %s" % [hall["exit:up"]["at"], gallery["exit:down"]["at"], gallery["exit:up"]["at"], attic["at"]])
	print("Shaft: hall down %s up %s (%s); gallery down %s up %s (%s)" % [WayShape.stairwell_rect("down", hall["exit:down"]),
		WayShape.stairwell_rect("up", hall["exit:up"]), hall["exit:up"].get("joined", ""), WayShape.stairwell_rect("down", gallery["exit:down"]),
		WayShape.stairwell_rect("up", gallery["exit:up"]), gallery["exit:up"].get("joined", "")])
	var landing: Dictionary = RoomLayout.resolve(catalogue, overlay, "110", ["up", "down"])
	check(landing["exit:down"]["placed_by"] == "ground" and WayShape.arrow_only(landing["exit:down"]) and landing["exit:up"]["placed_by"] == "described"
		and not bool(landing["exit:down"].get("well", false)),
		"A way down to a room beside is the ground's (the arrow alone here, the store's end draws it), the way up stays where the words place it: %s / %s" % [landing["exit:up"]["placed_by"], landing["exit:down"]["placed_by"]])
	var middle: Dictionary = RoomLayout.resolve(catalogue, overlay, "121", ["up", "down"])
	check(middle["exit:up"]["placed_by"] == "hand" and middle["exit:down"]["placed_by"] == "linked"
		and not bool(middle["exit:up"].get("well", false)),
		"A way up placed by hand and a way down linked below both stay: %s / %s" % [middle["exit:up"]["placed_by"], middle["exit:down"]["placed_by"]])
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	var differ: Array[String] = same_with_cache(catalogue, overlay, ids)
	check(differ.is_empty(), "The per-pass cache gives the same places as no cache: %s differ" % [differ])

static func rect_gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dz: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dz).length()


const HOLE_SAMPLE: float = 0.25
func plate_holds_north(plate: Dictionary, anchor: Dictionary) -> bool:
	if plate.is_empty():
		return true
	var half: float = Grid.SIZE * 0.5
	var east: float = -half
	while east <= half:
		var north: float = 0.0
		while north <= half:
			if PlateRim.opening_on(plate, WayRules.opening_outline(anchor, Vector2(east, north))):
				return true
			north += HOLE_SAMPLE
		east += HOLE_SAMPLE
	return false

func map_checks() -> void:
	var app: Node = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), "")
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var by_rule: Dictionary = {}
	var stepped: int = 0
	var pairs: int = 0
	var apart: Array[String] = []
	var south: Array[String] = []
	var plate_south: Array[String] = []
	var ids: Array = catalogue.rooms.keys()
	ids.sort()
	for id: String in ids:
		var ways: Array[String] = []
		for direction: String in ["up", "down"]:
			if MapPresentation.visible_exit(catalogue.exits_of(id).get(direction, {})):
				ways.append(direction)
		if ways.is_empty():
			continue
		var places: Dictionary = RoomLayout.resolve(catalogue, overlay, id, ways)
		for direction: String in ways:
			var anchor: Dictionary = places["exit:" + direction]
			var rule: String = str(anchor.get("placed_by", ""))
			by_rule[rule] = int(by_rule.get(rule, 0)) + 1
			if not str(anchor.get("stepped", "")).is_empty():
				stepped += 1
			if rule == "default" and WayShape.stairwell_rect(direction, anchor).get_center().y > 0.0:
				if direction == "down" and not plate_holds_north(PlateRim.plate_of(layout, id), anchor):
					plate_south.append(id + ":" + direction)
				else:
					south.append(id + ":" + direction)
			var far: String = RoomWays.far_end(catalogue, id, direction)
			if direction == "down" and WayRules.stacked(layout, id, far, direction) \
					and MapPresentation.visible_exit(catalogue.exits_of(far).get("up", {})) and id in ExitRule.of_room(catalogue.rooms, far, "up"):
				var partner: Dictionary = RoomLayout.resolve(catalogue, overlay, far, ["up"])["exit:up"]
				if anchor.has("border") or partner.has("border") or rule == "hand":
					continue
				if anchor.has("spiral") or partner.has("spiral"):
					continue
				pairs += 1
				if not plan(anchor).is_equal_approx(plan(partner)):
					apart.append("%s %s / %s %s" % [id, anchor["at"], far, partner["at"]])
	var seated: int = 0
	var unseated: Array[String] = []
	var supported: Array[String] = []
	var records: WayRecords = WayRecords.of(catalogue)
	for id: String in ids:
		var end: Variant = (records.rooms.get(id, {}) as Dictionary).get("down")
		if not end is Dictionary or not bool((end as Dictionary).get("fit_plate", false)):
			continue
		var at: Array = (end as Dictionary)["at"]
		if str((end as Dictionary).get("plate_fit", "")) == WayRules.SUPPORTED:
			supported.append(id)
		elif str((end as Dictionary).get("plate_fit", "")) != "nowhere":
			var anchor: Dictionary = records.anchor_of(id, "down")
			check(PlateRim.opening_on(PlateRim.plate_of(layout, id), WayRules.opening_outline(anchor, Vector2(float(at[0]), float(at[1])))),
				"%s's way down holds its opening on its plate where the bake stood it" % id)
			seated += 1
		else:
			unseated.append(id)
	print("Way down openings the bake decided: %d on their plates, %d on plates that hold none (named by the bake)%s; %d at their support %s" % [
		seated, unseated.size(), "" if unseated.is_empty() else ": %s" % [unseated.slice(0, 12)], supported.size(), supported.slice(0, 12)])
	print("Ways placed on the map by rule: %s; %d stepped clear of the other way of their room" % [by_rule, stepped])
	var ground_pairs: int = 0
	var ground_bad: Array[String] = []
	var seen: Dictionary = {}
	for id: String in ids:
		for direction: String in ["up", "down"]:
			if not MapPresentation.visible_exit(catalogue.exits_of(id).get(direction, {})):
				continue
			var here: Dictionary = RoomLayout.resolve(catalogue, overlay, id, [direction])["exit:" + direction]
			if str(here.get("placed_by", "")) != "ground":
				continue
			var far: String = str(here["to"])
			var pair: String = "%s|%s" % [mini(int(id), int(far)), maxi(int(id), int(far))]
			if seen.has(pair):
				continue
			seen[pair] = true
			var back_direction: String = "down" if direction == "up" else "up"
			var there: Dictionary = {}
			if MapPresentation.visible_exit(catalogue.exits_of(far).get(back_direction, {})) and id in ExitRule.of_room(catalogue.rooms, far, back_direction):
				there = RoomLayout.resolve(catalogue, overlay, far, [back_direction]).get("exit:" + back_direction, {})
			ground_pairs += 1
			var mine: Dictionary = here["ground_way"]
			if str(mine["builder"]) != id and str(mine["builder"]) != far:
				ground_bad.append("%s %s / %s: drawn by neither" % [id, direction, far])
			elif not there.is_empty() and str(there.get("placed_by", "")) == "ground":
				var theirs: Dictionary = there["ground_way"]
				var drawn: int = int(bool(here["drawn_here"])) + int(bool(there["drawn_here"]))
				var drawers: int = 1 + int(bool(here.get("landing", false)) or bool(there.get("landing", false)))
				if str(mine["piece"]) != str(theirs["piece"]) or str(mine["builder"]) != str(theirs["builder"]) \
						or (drawn != drawers and str(mine["piece"]) != "arrow"):
					ground_bad.append("%s %s / %s: %s/%s by %s/%s, drawn %d" % [id, direction, far, mine["piece"], theirs["piece"], mine["builder"], theirs["builder"], drawn])
	print("Ways over the ground between rooms beside: %d pairs; planned alike from both ends and drawn by one: all but %d" % [ground_pairs, ground_bad.size()])
	check(ground_pairs > 200 and ground_bad.is_empty(), "Every way to a room beside is one way for the pair, the same from either end, drawn by one: %d pairs, bad %s" % [ground_pairs, ground_bad.slice(0, 8)])
	ground_facing_pairs(catalogue, overlay)
	var both: int = 0
	var shared: int = 0
	var overlapping: Array[String] = []
	var apart_by: Dictionary = {}
	for id: String in ids:
		var exits: Dictionary = catalogue.exits_of(id)
		if not (MapPresentation.visible_exit(exits.get("up", {})) and MapPresentation.visible_exit(exits.get("down", {}))):
			continue
		both += 1
		var two: Dictionary = RoomLayout.resolve(catalogue, overlay, id, ["up", "down"])
		var up: Dictionary = two["exit:up"]
		var down: Dictionary = two["exit:down"]
		if bool(up.get("well", false)) and bool(down.get("well", false)):
			shared += 1
		else:
			var why: String = "%s/%s" % [up["placed_by"], down["placed_by"]]
			apart_by[why] = int(apart_by.get(why, 0)) + 1
		if WayShape.stairwell_rect("up", up).intersects(WayShape.stairwell_rect("down", down)) \
				and not WayShape.arrow_only(up) and not WayShape.arrow_only(down) \
				and not (bool(up.get("well", false)) and OverlayIO.same(up["at"], down["at"])):
			overlapping.append("%s %s/%s" % [id, up["placed_by"], down["placed_by"]])
	print("Rooms with a way up and a way down: %d; one well %d; apart %d, by up/down rule %s; overlapping %s" % [both, shared,
		both - shared, apart_by, overlapping])
	if catalogue.rooms.has("37199"):
		var two: Dictionary = RoomLayout.resolve(catalogue, overlay, "37199", ["up", "down"])
		print("37199: up %s %s at %s, down %s %s at %s" % [two["exit:up"]["way"], two["exit:up"]["placed_by"], two["exit:up"]["at"],
			two["exit:down"]["way"], two["exit:down"]["placed_by"], two["exit:down"]["at"]])
		check(not WayShape.stairwell_rect("up", two["exit:up"]).intersects(WayShape.stairwell_rect("down", two["exit:down"])),
			"37199's flight up and its linked flight down do not overlap")
	var placed_ids: Array = []
	var compared: Array = []
	for id: String in ids:
		var has: int = 0
		for direction: String in ["up", "down"]:
			if MapPresentation.visible_exit(catalogue.exits_of(id).get(direction, {})):
				has += 1
		if has == 0:
			continue
		placed_ids.append(id)
		if has == 2 or placed_ids.size() % 10 == 0:
			compared.append(id)
	var differ: Array[String] = same_with_cache(catalogue, overlay, placed_ids, compared)
	print("The cache held against no cache in %d of the %d rooms with a way up or down" % [compared.size(), placed_ids.size()])
	check(compared.size() >= both and compared.size() * 8 > placed_ids.size(),
		"The rooms held against no cache are every room with both ways and a tenth of the rest: %d of %d" % [compared.size(), placed_ids.size()])
	check(differ.is_empty(), "Over the map the per-pass cache gives the same places as no cache: %d differ, %s" % [differ.size(), differ.slice(0, 8)])
	check(apart.is_empty(), "Every stacked pair's two ends stand at one point: %d of %d apart, %s" % [apart.size(), pairs, apart.slice(0, 8)])
	check(pairs > 100, "The map has stacked pairs to check: %d" % pairs)
	check(south.is_empty(), "No way placed by default stands in the south half: %s" % [south.slice(0, 8)])
	if not plate_south.is_empty():
		print("WARNING: %d way(s) down in the south half on a plate that holds the opening nowhere in its north half: %s" % [
			plate_south.size(), plate_south])
	if catalogue.rooms.has("8238") and catalogue.rooms.has("8258"):
		var border: Dictionary = LandRead.border_way(layout, "8238", "down")
		var bend: Dictionary = RoomLayout.resolve(catalogue, overlay, "8238", ["down"])["exit:down"]
		if border.is_empty():
			var east: float = float(bend["at"][0])
			check((str(bend["placed_by"]) == "toward" and east > 3.0)
				or (str(bend["placed_by"]) == "ground" and east > 0.5 and east > absf(float(bend["at"][1]))),
				"With no step to give, the way down from 8238 stands on its east side, towards 8258: %s %s" % [bend["placed_by"], bend["at"]])
		else:
			check(layout.ground.room_floor("8258") < layout.ground.room_floor("8238") - ElevationRead.SAME and float(border["rise"]) < 0.0,
				"The way down from 8238 to 8258 goes down: floors %.2f and %.2f, rise %.2f" % [layout.ground.room_floor("8238"),
					layout.ground.room_floor("8258"), float(border["rise"])])
		print("8238 down: %s at %s, floors %.2f -> %.2f" % [bend["placed_by"], bend["at"], layout.ground.room_floor("8238"), layout.ground.room_floor("8258")])
	var wrong: Array[String] = []
	for key: String in layout.land.border_ways:
		var from: String = key.get_slice(":", 0)
		var to: String = str(layout.land.border_ways[key]["to"])
		var rise: float = layout.ground.room_floor(to) - layout.ground.room_floor(from)
		if layout.realised(from) or layout.realised(to):
			continue
		if (key.ends_with(":up") and rise < -ElevationRead.SAME) or (key.ends_with(":down") and rise > ElevationRead.SAME):
			wrong.append("%s %.2f" % [key, rise])
	check(wrong.is_empty(), "No way up on a side goes down, nor a way down up: %s" % [wrong.slice(0, 8)])
	app.queue_free()
	await process_frame

func ground_facing_pairs(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	for row: Array in [["14975", "116235", 9.1], ["108025", "109181", 0.5]]:
		var lower: String = row[0]
		var upper: String = row[1]
		if not catalogue.rooms.has(lower) or not catalogue.rooms.has(upper):
			check(false, "%s and %s are on the map" % [lower, upper])
			continue
		var one: Dictionary = GroundWays.plan(layout, lower, upper)
		var other: Dictionary = GroundWays.plan(layout, upper, lower)
		var up: Dictionary = RoomLayout.resolve(catalogue, overlay, lower, ["up"]).get("exit:up", {})
		var down: Dictionary = RoomLayout.resolve(catalogue, overlay, upper, ["down"]).get("exit:down", {})
		check(not one.is_empty() and str(one["piece"]) == str(other.get("piece", "")) and str(one["builder"]) == lower,
			"%s (%s) up to %s (%s) is one way over the ground, the same from either end, drawn by the lower: %s" % [
				catalogue.field(lower, "name", ""), lower, catalogue.field(upper, "name", ""), upper, one.get("piece", "none")])
		check(not one.is_empty() and absf(float(one["rise"])) >= float(row[2]) and str(one["piece"]) != "arrow",
			"and it climbs the gap, %.2f at least: rise %.2f, a %s" % [float(row[2]), absf(float(one.get("rise", 0.0))), one.get("piece", "none")])
		check(str(up.get("placed_by", "")) == "ground" and bool(up.get("drawn_here", false)) and str(down.get("placed_by", "")) == "ground"
			and WayShape.arrow_only(down), "the lower end's way up is drawn there and the upper's way down is the arrow alone: %s / %s" % [
				up.get("placed_by", ""), down.get("placed_by", "")])
