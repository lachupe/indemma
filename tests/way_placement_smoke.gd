# tier: parked
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const COLUMN_SLACK: float = 0.1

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
	for end: String in ["exit:up", "exit:down"]:
		check(OverlaySchema.valid_value("places", {end: {"at": [-3.0, 4.3], "facing": 180.0, "size": [2.4, 5.6]}}), "A stair can specify its width and run")
		for invalid: Variant in [[2], [2, 3, 4], [0, 3], [3, -1], [1, 17], [true, 4], [2, "3"], "2x3", null]:
			check(not OverlaySchema.valid_value("places", {end: {"size": invalid}}), "Bad stair dimensions are refused")
	check(not OverlaySchema.valid_value("places", {"baked:x#0": {"size": [2, 3]}}), "Only vertical exits accept flight dimensions")
	WayRules.use_rules(true)
	synthetic_checks()
	landing_checks()
	root_step_checks()
	well_checks()
	plate_checks()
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

static func same_column(layout: MapLayout, id: String, anchor: Dictionary, far: String, partner: Dictionary) -> bool:
	var frame: StringName = layout.frame_of(id)
	if frame != layout.frame_of(far):
		return false
	var origin: Vector3i = layout.cell_of(id)
	var here: Vector3 = RectIndex.room_transform(layout, id, frame, origin) * WayShape.point(anchor)
	var there: Vector3 = RectIndex.room_transform(layout, far, frame, origin) * WayShape.point(partner)
	return maxf(absf(here.x - there.x), absf(here.z - there.z)) <= COLUMN_SLACK

static func plan_frame(layout: MapLayout, id: String, frame: StringName, origin: Vector3i) -> Array:
	var stands: Transform3D = RectIndex.room_transform(layout, id, frame, origin)
	return [Vector2(stands.origin.x, -stands.origin.z), Vector2(stands.basis.x.length(), stands.basis.z.length()), layout.scale_of(id)]

static func spot_in(frame: Array, end: Dictionary) -> Vector2:
	var at: Array = end["at"]
	return (frame[0] as Vector2) + Vector2(float(at[0]), float(at[1])) * (frame[1] as Vector2)

static func box_in(frame: Array, end: Dictionary, key: String) -> Rect2:
	var off: Array = end.get(key, [])
	if off.size() < 4:
		return Rect2()
	var from := Vector2(float(off[0]), float(off[1]))
	return Rect2(spot_in(frame, end) + from * float(frame[2]), (Vector2(float(off[2]), float(off[3])) - from) * float(frame[2]))

static func meets_landing(down: Dictionary, up: Dictionary, deck: Array, below: Array) -> bool:
	if not (bool(down.get("hand", false)) and bool(up.get("hand", false)) and bool(down.get("arrow", false)) and not bool(up.get("arrow", false))):
		return false
	if down.get("way") != "stairs" or up.get("way") != "stairs" or float(down.get("facing", -1.0)) != float(up.get("facing", -2.0)):
		return false
	var facing: int = roundi(float(up["facing"]))
	var tread: Rect2 = box_in(below, up, "footprint_off")
	var opening: Rect2 = box_in(deck, down, "opening_off")
	if not facing in [0, 90, 180, 270] or not tread.has_area() or not opening.has_area():
		return false
	var axis: int = 0 if facing in [90, 270] else 1
	var turn: float = 1.0 if facing in [180, 270] else -1.0
	var foot: Vector2 = spot_in(below, up)
	var back: Vector2 = spot_in(deck, down)
	var rim: float = (deck[0] as Vector2)[axis] - turn * Grid.SIZE * 0.5 * (deck[1] as Vector2)[axis]
	var head: float = tread.end[axis] if turn > 0.0 else tread.position[axis]
	return turn * (rim - foot[axis]) > 0.0 and turn * (back[axis] - rim) >= 0.0 and absf(head - rim) <= COLUMN_SLACK \
		and opening.position[axis] <= rim and rim <= opening.end[axis] \
		and opening.position[1 - axis] <= foot[1 - axis] and foot[1 - axis] <= opening.end[1 - axis] \
		and absf(foot[1 - axis] - back[1 - axis]) <= COLUMN_SLACK

func landing_checks() -> void:
	var deck: Array = [Vector2.ZERO, Vector2(0.5, 0.5), 0.5]
	var below: Array = [Vector2.ZERO, Vector2.ONE, 1.0]
	for side: Array in [[270, Vector2(1, 0)], [90, Vector2(-1, 0)], [180, Vector2(0, 1)], [0, Vector2(0, -1)]]:
		var facing: int = side[0]
		var along: Vector2 = side[1]
		var reach: Vector2 = Vector2.ONE + along.abs()
		var down: Dictionary = {"at": [-7.0 * along.x, -7.0 * along.y], "hand": true, "arrow": true, "way": "stairs", "facing": facing,
			"opening_off": [-1.2, -1.2, 1.2, 1.2]}
		var up: Dictionary = {"at": [-6.0 * along.x, -6.0 * along.y], "hand": true, "way": "stairs", "facing": facing,
			"footprint_off": [-reach.x, -reach.y, reach.x, reach.y]}
		check(meets_landing(down, up, deck, below), "A flight facing %d that ends at the rim of a raised floor meets its landing" % facing)
		for change: Dictionary in [{"at": [-6.3 * along.x, -6.3 * along.y]}, {"at": [-6.0 * along.x + along.y, -6.0 * along.y + along.x]},
				{"facing": (facing + 180) % 360}, {"hand": false}]:
			check(not meets_landing(down, up.merged(change, true), deck, below), "A flight facing %d off its landing is caught: %s" % [facing, change])
		check(not meets_landing(down.merged({"at": [-5.0 * along.x, -5.0 * along.y]}, true), up, deck, below),
			"An opening facing %d that does not reach the rim is caught" % facing)

static func ends_at_landing(layout: MapLayout, id: String, down: Dictionary, under: String, up: Dictionary) -> bool:
	var frame: StringName = layout.frame_of(id)
	if frame != layout.frame_of(under) or str(down.get("far", "")) != under or str(up.get("far", "")) != id:
		return false
	var origin: Vector3i = layout.cell_of(id)
	return meets_landing(down, up, plan_frame(layout, id, frame, origin), plan_frame(layout, under, frame, origin))

static func same_turn(a: float, b: float) -> bool:
	return is_zero_approx(wrapf(a - b, -PI, PI))

func root_step_checks() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "ROAD", "Trail", "Scramble up using the roots and branches as steps.", [0, 0, 0]))
	catalogue.index_room(room("2", "ROAD", "Track", "A stairway of tree roots and branches.", [1, 0, 1]))
	catalogue.index_room(room("3", "ROAD", "Path", "Roots lie beside the stone steps.", [2, 0, 0]))
	catalogue.index_room(room("4", "ROAD", "Path", "An ordinary trail.", [3, 0, 0]))
	var way: Dictionary[String, String] = {"lo": "1", "hi": "4", "piece": "arrow", "chosen_by": "hillside"}
	check(WayBuilder.root_steps(catalogue, way), "Roots used as steps dress a hillside arrow")
	way["lo"] = "3"
	check(not WayBuilder.root_steps(catalogue, way), "Incidental roots do not dress an ordinary trail")
	way["hi"] = "2"
	check(WayBuilder.root_steps(catalogue, way), "The other end can describe the stairway")
	way["chosen_by"] = "side"
	check(not WayBuilder.root_steps(catalogue, way), "A side arrow remains bare")
	var view := MapRoomView.new()
	var slope := func(at: Vector3) -> float: return 0.32 * at.x + 0.16 * at.z
	view.set_meta(DrawnGround.WALKED_FLOOR, slope)
	for side: float in [-1.0, 1.0]:
		var start := Vector3(side * 1.5, 6.0, 0.0)
		var basis := Basis.from_scale(Vector3(2.0, 1.0, 0.33) if side > 0 else Vector3(1.0, 1.0, 0.5))
		var mesh: ArrayMesh = WayBuilder.root_mesh(view, basis, PackedVector3Array([start, -start]))
		var vertices: PackedVector3Array = GpuReadback.arrays(mesh, 0)[Mesh.ARRAY_VERTEX]
		var inside: bool = true
		var highest: float = -INF
		var lowest: float = INF
		for point: Vector3 in vertices:
			inside = inside and point.x * side > 0.0 and point.x * side < 1.5
			var floor_y: float = slope.call(basis * point)
			highest = maxf(highest, point.y - floor_y)
			lowest = minf(lowest, point.y - floor_y)
		check(inside and highest > 0.05 and highest < 0.2 and lowest < 0.0 and lowest > -0.25,
			"Root treads straddle the drawn floor in their own half of the crossing")
	view.free()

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
	var layout: MapLayout = catalogue.layout
	check(landing["placed_by"] == "linked" and same_column(layout, "10", hall, "11", landing),
		"The landing's way down is the hall's flight up, at one point: %s %s and %s %s" % [hall["placed_by"], hall["at"], landing["placed_by"], landing["at"]])
	check(same_turn(WayShape.exit_turn("up", hall) + PI, WayShape.exit_turn("down", landing)),
		"and the flight is turned end for end, its top the landing's floor")
	var cellar: Dictionary = RoomLayout.resolve(catalogue, overlay, "20", ["up"])["exit:up"]
	var kitchen: Dictionary = RoomLayout.resolve(catalogue, overlay, "21", ["down"])["exit:down"]
	check(same_column(layout, "20", cellar, "21", kitchen) and same_turn(WayShape.exit_turn("up", cellar), WayShape.exit_turn("down", kitchen)),
		"The kitchen's way down is the cellar's ladder, in the same frame: %s %s" % [cellar["at"], kitchen["at"]])
	var foot: Dictionary = RoomLayout.resolve(catalogue, overlay, "30", ["up"])["exit:up"]
	var middle: Dictionary = RoomLayout.resolve(catalogue, overlay, "31", ["up", "down"])
	var top: Dictionary = RoomLayout.resolve(catalogue, overlay, "32", ["down"])["exit:down"]
	check(middle["exit:up"]["placed_by"] == "well" and same_column(layout, "31", middle["exit:up"], "31", middle["exit:down"])
		and same_column(layout, "30", foot, "31", middle["exit:down"]) and same_column(layout, "32", top, "30", foot),
		"A winding stair through three storeys is one post: %s %s %s %s" % [foot["at"], middle["exit:down"]["at"], middle["exit:up"]["at"], top["at"]])
	var ground: Dictionary = RoomLayout.resolve(catalogue, overlay, "40", ["up"])["exit:up"]
	var first: Dictionary = RoomLayout.resolve(catalogue, overlay, "41", ["up", "down"])
	var second: Dictionary = RoomLayout.resolve(catalogue, overlay, "42", ["down"])["exit:down"]
	check(same_column(layout, "40", ground, "41", first["exit:down"]) and same_column(layout, "41", first["exit:up"], "42", second),
		"Each storey's flight down is the flight up of the one under it")
	check(not WayShape.stairwell_rect("up", first["exit:up"]).intersects(WayShape.stairwell_rect("down", first["exit:down"])),
		"and the flight up of the middle storey stands clear of its flight down: %s %s" % [first["exit:up"]["at"], first["exit:down"]["at"]])

	var workshop: Dictionary = RoomLayout.resolve(catalogue, overlay, "50", ["up"])["exit:up"]
	check(workshop["placed_by"] == "described" and float(workshop["at"][0]) > 4.0 and not WayShape.arrow_only(workshop)
		and same_turn(WayShape.exit_turn("up", workshop), deg_to_rad(float(WayShape.exit_place("up")["facing"]) - RoomWays.facing_to("up", 2))),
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
	var plan_up: Dictionary = below.get("ground_way", {})
	var plan_down: Dictionary = peak.get("ground_way", {})
	check(not plan_up.is_empty() and plan_up == plan_down and str(plan_up.get("builder", "")) == "61"
		and absf(float(plan_up.get("rise", 0.0))) > 0.0 and str(plan_up.get("piece", "")) != "arrow",
		"The ground piece climbs the gap and both ends carry the same plan, owned by the lower room")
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
	check(study["placed_by"] == "hand" and OverlayIO.same(study["at"], [-3.0, -4.0]) and same_column(layout, "80", study, "81", bedroom),
		"A way up placed by hand stays there, and the room above follows it: %s %s" % [study["at"], bedroom["at"]])
	lean_checks(catalogue, overlay)
	side_passage_checks()
	layout.rects.centres["11"] = layout.centre_of("10") + Vector2(0.0, -0.25)
	layout.rects.sizes["11"] = Vector2(1.0, 0.5)
	var south_up: Dictionary = RoomLayout.resolve(catalogue, overlay, "10", ["up"])["exit:up"]
	var south_down: Dictionary = RoomLayout.resolve(catalogue, overlay, "11", ["down"])["exit:down"]
	var south_piece: Rect2 = WayRules.piece_rect(layout, "10", "up", south_up)
	check(south_up["placed_by"] == "default" and WayShape.stairwell_rect("up", south_up).get_center().y > 0.0
		and layout.rect_of("11").grow(WayRules.ENCLOSE_SLACK).encloses(south_piece),
		"The default way up stands in the south half when its landing is there: %s in %s" % [south_piece, layout.rect_of("11")])
	check(south_down["placed_by"] == "linked" and same_column(layout, "10", south_up, "11", south_down),
		"The unequal rooms still share one column: %s / %s" % [south_up["at"], south_down["at"]])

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
	check(str(meadow["way"]) in WayRules.CLIMBS and str(meadow.get("branch", "")) == "free"
		and str((meadow.get("support", {}) as Dictionary).get("kind", "")) == "none" and not meadow.has("climbed"),
		"A climb with nothing in its room to lean on stands free as its own climbed kind, as the bake's way_lean.stand_free(): %s %s" % [meadow["way"], meadow.get("branch", "")])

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
	floor_step_checks()
	WayRules.shell_given = was_given
	WayRules.shell_rooms = was_rooms

func floor_step_checks() -> void:
	const STEP: float = 2.0
	var catalogue := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var cases: Array[Dictionary] = [
		{"id": 200, "open": true, "step": STEP, "flag": "", "back": true, "said": "A low cavern."},
		{"id": 210, "open": false, "step": 0.0, "flag": "", "back": true, "said": "A low cavern."},
		{"id": 220, "open": false, "climb": true, "step": STEP, "flag": "DOOR", "back": true, "said": "A low cavern."},
		{"id": 230, "open": false, "climb": true, "step": STEP, "flag": "CLIMB", "back": true, "said": "A low cavern."},
		{"id": 240, "open": false, "climb": true, "step": STEP, "flag": "", "back": false, "said": "A low cavern."},
		{"id": 250, "open": false, "climb": true, "step": 4.6, "flag": "", "back": true, "said": "A ladder leads down."}]
	WayRules.shell_rooms = {}
	var raised: Dictionary = {}
	for one: Dictionary in cases:
		var at: int = int(one["id"])
		var high: Dictionary = room(str(at), "CAVERN", "Low Cavern", str(one["said"]), [at, 0, 0], {"down": str(at + 1)})
		var low: Dictionary = room(str(at + 1), "CAVERN", "Lower Cavern", "A cavern.", [at + 1, 0, 0], {"up": str(at)} if bool(one["back"]) else {})
		for entry: Dictionary in [high, low]:
			for direction: String in (entry["exits"] as Dictionary):
				if not str(one["flag"]).is_empty():
					(entry["exits"][direction]["flags"] as Array).append(str(one["flag"]))
			catalogue.index_room(entry)
			WayRules.shell_rooms[str(entry["room_id"])] = true
		raised[at] = float(one["step"])
	BakedFixture.land(catalogue.layout, func(x: int, _y: int) -> float: return 5.0 + float(raised.get(x, 0.0)))
	bake_made_up(catalogue, overlay)
	var layout: MapLayout = catalogue.layout
	for one: Dictionary in cases:
		var high: String = str(one["id"])
		var low: String = str(int(one["id"]) + 1)
		var name: String = "floor step %s / %s" % [high, low]
		check(layout.storey_of(high) == layout.storey_of(low)
			and absf(layout.ground.stand_height(high) - layout.ground.stand_height(low) - float(one["step"])) < 0.01,
			"%s: one storey, %.1f between the floors: %.2f" % [name, float(one["step"]), layout.ground.stand_height(high) - layout.ground.stand_height(low)])
		var upper: Dictionary = RoomLayout.resolve(catalogue, overlay, high, ["down"])["exit:down"]
		if bool(one.get("climb", false)):
			var lower_end: Dictionary = RoomLayout.resolve(catalogue, overlay, low, ["up"])["exit:up"]
			var lower_climbs: bool = str(lower_end.get("branch", "")) == "climb at side" if bool(one["back"]) else not lower_end.has("branch")
			check(str(upper.get("branch", "")) == "climb at side" and str(upper.get("placed_by", "")) == "shell"
				and lower_climbs and not upper.has("passage"),
				"%s climbs at its side: %s / %s" % [name, upper.get("branch", "none"), lower_end.get("branch", "none")])
			continue
		if not bool(one["open"]):
			check(not str(upper.get("branch", "")) in ["side passage", "climb at side"] and not upper.has("passage"),
				"%s keeps its plain way: %s" % [name, upper.get("branch", "none")])
			continue
		var lower: Dictionary = RoomLayout.resolve(catalogue, overlay, low, ["up"])["exit:up"]
		check(str(upper.get("branch", "")) == "side passage" and str(lower.get("branch", "")) == "side passage",
			"%s takes the side passage: %s / %s" % [name, upper.get("branch", "none"), lower.get("branch", "none")])
		check(bool(lower.get("drawn_here", false)) and not bool(upper.get("drawn_here", false)) and WayShape.arrow_only(upper)
			and not lower.has("landing") and not upper.has("landing"), "%s: one room draws the piece, with no landing" % name)
		check((lower.get("passage", []) as Array).size() == 6 and not upper.has("passage"), "%s: the room that draws it gives the shell the passage" % name)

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
	check(same_column(catalogue.layout, "101", hall["exit:up"], "102", gallery["exit:down"])
		and same_column(catalogue.layout, "102", gallery["exit:up"], "103", attic),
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
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	var differ: Array[String] = same_with_cache(catalogue, overlay, ids)
	check(differ.is_empty(), "The per-pass cache gives the same places as no cache: %s differ" % [differ])

static func rect_gap(a: Rect2, b: Rect2) -> float:
	var dx: float = maxf(0.0, maxf(a.position.x - b.end.x, b.position.x - a.end.x))
	var dz: float = maxf(0.0, maxf(a.position.y - b.end.y, b.position.y - a.end.y))
	return Vector2(dx, dz).length()


func plate_checks() -> void:
	var radii: Array = []
	radii.resize(PlateRim.BEARINGS)
	radii.fill(3.55)
	var plate: Dictionary = PlateRim.plate_from({"rim": radii, "c": [0.0, -2.0 / Grid.SIZE]}, Vector2.ZERO)
	var hole: Dictionary = {"at": [0.0, 3.0], "way": "hole", "size": [1.7, 1.55], "facing": 180.0}
	var north := Vector2(0.0, 0.05)
	check(PlateRim.opening_on(plate, WayRules.opening_outline(hole, north)) and not WayRules.clear_at(hole, north),
		"The plate can hold a north opening that overlaps a standing spot")
	var fitted: Dictionary = WayRules.fit_on(plate, hole)
	var point: Vector3 = WayShape.point(fitted)
	check(point.z > 0.0 and WayRules.clear_at(fitted, Vector2(point.x, -point.z)) and not plate_holds_north(plate, fitted),
		"A clear opening in the south wins when the northern fits overlap standing spots")
	radii.fill(6.0)
	var wide: Dictionary = PlateRim.plate_from({"rim": radii, "c": [0.0, -2.0 / Grid.SIZE]}, Vector2.ZERO)
	check(plate_holds_north(wide, fitted), "The north slot rule still catches a south opening when the plate can hold a clear north opening")

func plate_holds_north(plate: Dictionary, anchor: Dictionary) -> bool:
	if plate.is_empty():
		return true
	var point: Vector3 = WayShape.point(anchor)
	var spot := Vector2(point.x, -point.z)
	var outline: Rect2 = WayRules.opening_outline(anchor, spot)
	var room: float = WayRules.opening_search_radius(plate, outline, spot)
	var people: Dictionary = anchor if WayRules.clear_at(anchor, spot) else {}
	return room >= 0.0 and WayRules.nearest_opening(plate, outline, spot, room, 1.0, people) != null

func map_checks() -> void:
	var app: MapExplorer = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(MapSource.require(), "")
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		app.queue_free()
		return
	var catalogue: MapCatalogue = app.catalogue
	if catalogue == null:
		check(false, "The map failed to load: %s" % app.contexts.ui.notice())
		app.queue_free()
		return
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	var records: WayRecords = WayRecords.of(catalogue)
	var by_rule: Dictionary = {}
	var stepped: int = 0
	var south: Array[String] = []
	var outside_above: Array[String] = []
	var plate_south: Array[String] = []
	var columns: int = 0
	var columns_apart: Array[String] = []
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		var ways: Array[String] = []
		for direction: String in ["up", "down"]:
			if MapPresentation.visible_exit(catalogue.exits_of(id).get(direction, {})):
				ways.append(direction)
		if ways.is_empty():
			continue
		var places: Dictionary = RoomAnchors.placed_ways(catalogue, id, ways)
		for direction: String in ways:
			var anchor: Dictionary = places.get(direction, {})
			if anchor.is_empty():
				check(false, "%s:%s has a way anchor in the game" % [id, direction])
				continue
			var rule: String = str(anchor.get("placed_by", ""))
			by_rule[rule] = int(by_rule.get(rule, 0)) + 1
			if not str(anchor.get("stepped", "")).is_empty():
				stepped += 1
			if direction == "down":
				var end: Dictionary = (records.rooms.get(id, {}) as Dictionary).get(direction, {})
				var under: String = str(end.get("column", ""))
				if not under.is_empty():
					var lower_end: Dictionary = (records.rooms.get(under, {}) as Dictionary).get("up", {})
					var partner: Dictionary = RoomAnchors.placed_ways(catalogue, under).get("up", {})
					if partner.is_empty() or not layout.room_table.has(under):
						columns_apart.append("%s down: missing way up in %s" % [id, under])
					elif not shell_or_spiral(end) and not shell_or_spiral(lower_end):
						columns += 1
						if not same_column(layout, id, anchor, under, partner) and not ends_at_landing(layout, id, end, under, lower_end):
							columns_apart.append("%s down %s / %s up %s" % [id, anchor["at"], under, partner["at"]])
			if rule == "default" and WayShape.stairwell_rect(direction, anchor).get_center().y > 0.0:
				var far: String = RoomWays.far_end(catalogue, id, direction)
				if direction == "up" and WayRules.stacked(layout, id, far, direction):
					var piece: Rect2 = WayRules.piece_rect(layout, id, direction, anchor)
					if not layout.rect_of(far).grow(WayRules.ENCLOSE_SLACK).encloses(piece):
						outside_above.append("%s up to %s: %s" % [id, far, anchor["at"]])
				elif direction == "down" and bool(anchor.get("fit_plate", false)) and not plate_holds_north(PlateRim.plate_of(layout, id), anchor):
					plate_south.append(id + ":" + direction)
				else:
					south.append(id + ":" + direction)
	check(columns > 0 and columns_apart.is_empty(), "Linked ends share one point of the plan, or meet at a raised floor's rim: %d checked, %d bad %s" % [
		columns, columns_apart.size(), columns_apart.slice(0, 8)])
	var seated: int = 0
	var walled: Array[String] = []
	var unseated: Array[String] = []
	var supported: Array[String] = []
	for id: String in ids:
		var end: Variant = (records.rooms.get(id, {}) as Dictionary).get("down")
		if not end is Dictionary or not bool((end as Dictionary).get("fit_plate", false)):
			continue
		var at: Array = (end as Dictionary)["at"]
		if str((end as Dictionary).get("plate_fit", "")) == WayRules.SUPPORTED:
			supported.append(id)
		elif str((end as Dictionary).get("plate_fit", "")) != "nowhere":
			var anchor: Dictionary = records.anchor_of(id, "down")
			var spot: Vector2 = layout.dims_of(id) * Vector2(float(at[0]), float(at[1]))
			var shape: Rect2 = WayRules.opening_outline(anchor, Vector2.ZERO)
			var outline := Rect2(spot + shape.position * layout.scale_of(id), shape.size * layout.scale_of(id))
			if layout.ground.land_holds(id):
				check(PlateRim.opening_on(PlateRim.plate_of(layout, id), outline),
					"%s's way down holds its opening on its plate where the bake stood it" % id)
				seated += 1
			else:
				var half: Vector2 = layout.dims_of(id) * Grid.SIZE * 0.5
				check(Rect2(-half, half * 2.0).encloses(outline),
					"%s's way down holds its opening inside its walls, the land not making its floor" % id)
				walled.append(id)
		else:
			unseated.append(id)
	print("Way down openings the bake decided: %d on their plates, %d on plates that hold none (named by the bake)%s; %d at their support %s" % [
		seated, unseated.size(), "" if unseated.is_empty() else ": %s" % [unseated.slice(0, 12)], supported.size(), supported.slice(0, 12)])
	print("Way down openings on a floor the land does not make, checked against the room's walls: %d %s" % [walled.size(), walled.slice(0, 12)])
	print("Ways placed on the map by rule: %s; %d stepped clear of the other way of their room" % [by_rule, stepped])
	ground_pair_checks(catalogue, ids)
	map_well_and_cache_checks(catalogue, overlay, ids)
	check(outside_above.is_empty(), "A default way up in the south half stands under the room it leads to: %s" % [outside_above.slice(0, 8)])
	check(south.is_empty(), "Default ways subject to the north slot rule stand in the north half: %s" % [south.slice(0, 8)])
	if not plate_south.is_empty():
		print("WARNING: %d way(s) down in the south half where the plate has no north opening with the same standing clearance: %s" % [
			plate_south.size(), plate_south])
	border_checks(catalogue, overlay)
	app.queue_free()
	await process_frame

static func shell_or_spiral(end: Dictionary) -> bool:
	return bool(end.get("spiral", false)) or str(end.get("seated_by", "")) == "shell"

func ground_pair_checks(catalogue: MapCatalogue, ids: Array) -> void:
	var layout: MapLayout = catalogue.layout
	var ground_pairs: int = 0
	var ground_bad: Array[String] = []
	var seen: Dictionary = {}
	for id: String in ids:
		for direction: String in ["up", "down"]:
			if not ExitRule.exit_of(catalogue.exits_of(id).get(direction, {})):
				continue
			var here: Dictionary = RoomAnchors.placed_ways(catalogue, id).get(direction, {})
			if str(here.get("placed_by", "")) != "ground":
				continue
			var far: String = str(here["to"])
			var pair: String = "%s|%s" % [mini(int(id), int(far)), maxi(int(id), int(far))]
			if seen.has(pair):
				continue
			seen[pair] = true
			ground_pairs += 1
			var mine: Dictionary = here["ground_way"]
			var a: Vector3 = mine["a"]
			var b: Vector3 = mine["b"]
			var lower: String = str(mine["lo"] if a.y <= b.y else mine["hi"])
			var higher: String = far if lower == id else id
			if lower not in [id, far] or not layout.room_table.has(lower) or not layout.room_table.has(higher):
				ground_bad.append("%s %s / %s: plan names the wrong endpoints" % [id, direction, far])
				continue
			var builder: String = GroundWays.drawer(layout, lower, higher)
			if str(mine["builder"]) != builder or not is_equal_approx(float(mine["rise"]), b.y - a.y):
				ground_bad.append("%s %s / %s: wrong builder or rise" % [id, direction, far])
				continue
			if not ground_draws_as_planned(here, id, builder):
				ground_bad.append("%s %s / %s: the end disagrees with its plan's drawer" % [id, direction, far])
			var back_direction: String = MapPresentation.opposite(direction)
			if id not in catalogue.room_table.leads(far, back_direction):
				continue
			var there: Dictionary = RoomAnchors.placed_ways(catalogue, far).get(back_direction, {})
			if str(there.get("placed_by", "")) == "ground":
				var theirs: Dictionary = there["ground_way"]
				if str(there.get("to", "")) != id or str(mine["piece"]) != str(theirs["piece"]) or str(mine["builder"]) != str(theirs["builder"]) \
						or a != theirs["a"] or b != theirs["b"] \
						or not is_equal_approx(float(mine["rise"]), float(theirs["rise"])):
					ground_bad.append("%s %s / %s: ends disagree on piece, rise, or builder" % [id, direction, far])
				elif not ground_draws_as_planned(there, far, builder):
					ground_bad.append("%s %s / %s: the return end disagrees with its plan's drawer" % [id, direction, far])
	check(ground_pairs > 0 and ground_bad.is_empty(), "Ground ways agree on one plan and drawer, with a landing when needed: %d pairs, %d bad %s" % [
		ground_pairs, ground_bad.size(), ground_bad.slice(0, 8)])

static func ground_draws_as_planned(anchor: Dictionary, id: String, builder: String) -> bool:
	var plan: Dictionary = anchor["ground_way"]
	var draws: bool = str(plan["piece"]) != "arrow" and (id == builder or bool(anchor.get("landing", false)))
	return bool(anchor["drawn_here"]) == draws and WayShape.arrow_only(anchor) != draws

func map_well_and_cache_checks(catalogue: MapCatalogue, overlay: MapOverlay, ids: Array) -> void:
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
	if catalogue.room_table.has("37199"):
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

func border_checks(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var layout: MapLayout = catalogue.layout
	if catalogue.room_table.has("8238") and catalogue.room_table.has("8258"):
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
