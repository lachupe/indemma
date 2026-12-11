# tier: map own
extends "res://tests/test_support.gd"

# What hangs over a room seen from inside it: rock over a cave, a vault over a hall cut into stone or a building of stone, boards on beams under any
# other roof, nothing under the sky -- and none of it shown to the map's camera.
#
#   ./run.sh --headless --script tests/ceilings_smoke.gd
#   ./run.sh --headless --script tests/ceilings_smoke.gd -- --map=/path/to/arda.xml
#
# The fixture rooms cover every rule, and rooms open to each other: ceilings of neighbours meet along the opening between them, a ceiling over an
# opening onto nothing roofed is faced there rather than hanging in the air, looking up always shows a ceiling (a way up is a capped shaft), and every
# wall piece stands on the floor. (The fixture's own wall checks, kit walls, skirts and a partition's pieces, went with the game's side builders,
# 1be8ba376: a fixture room has no bake, so no walls; the real map's survey below still reads the skirts.) A real map, when one is supplied, is counted -- every kind occurs, no cave comes out with timber over it -- and the same survey is run over
# windows of it built as the explorer builds them.

const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

## The map as the game lays it out (risen_walls()), null without a map.
var as_laid_rounds: LayoutPipeline.LayoutResult = null

func _initialize() -> void: call_deferred("run")

func room(id: String, terrain: String, description: String, sundeath: String, position: Array) -> Dictionary:
	return {"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": position,
		"fields": {"terrain": [terrain], "description": [description], "sundeath": [sundeath]},
		"exits": {}}

func run() -> void:
	# The rules on their own.
	check(RoomCeiling.kind_of(SkyRule.UNDERGROUND, "natural", "", "") == RoomCeiling.ROCK, "A cave has rock over it")
	check(RoomCeiling.kind_of(SkyRule.UNDERGROUND, "worked", "worked", "") == RoomCeiling.HEWN, "A hall cut into the rock has a hewn vault")
	# Under a wall kit with colours of its own the vault is the stone its walls come out in, not the base family's
	# dressed blocks (TODO FEAT.3 (6), FEAT.5); without a kit it keeps the family's texture.
	var kit_view := MapRoomView.new()
	kit_view.wall_kit = "dwarven"
	var hewn_plan: Dictionary = {"kind": RoomCeiling.HEWN, "family": "worked"}
	var under_kit: ShaderMaterial = RoomCeiling.material_for(kit_view, hewn_plan) as ShaderMaterial
	check(under_kit != null and not bool(under_kit.get_shader_parameter("use_texture")),
		"A dwarven hall's vault is its walls' stone, not the dungeon kit's texture")
	kit_view.wall_kit = ""
	var plain_hall: ShaderMaterial = RoomCeiling.material_for(kit_view, hewn_plan) as ShaderMaterial
	check(plain_hall != null and bool(plain_hall.get_shader_parameter("use_texture")),
		"A hall without a kit keeps its family's textured stone overhead")
	kit_view.free()
	# Rock cut by hand (`masonry: hewn`): the cut roof where a cave has its rock, and nowhere else.
	check(RoomCeiling.cut_of(RoomCeiling.ROCK, true) == RoomCeiling.CUT and RoomCeiling.cut_of(RoomCeiling.ROCK, false) == RoomCeiling.ROCK
		and RoomCeiling.cut_of(RoomCeiling.HEWN, true) == RoomCeiling.CUT and RoomCeiling.cut_of(RoomCeiling.HEWN, false) == RoomCeiling.HEWN and RoomCeiling.cut_of(RoomCeiling.TIMBER, true) == RoomCeiling.TIMBER,
		"A room of rock cut by hand has the cut roof whichever pieces its walls are, a hall its vault, a hut its boards")
	var cut_plan: Dictionary = {"kind": RoomCeiling.CUT, "edge": 4.0, "rise": float(RoomCeiling.RISE[RoomCeiling.CUT]), "variant": 3,
		"sides": [RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL, RoomCeiling.WALL]}
	var rock_plan: Dictionary = cut_plan.duplicate()
	rock_plan["kind"] = RoomCeiling.ROCK
	rock_plan["rise"] = float(RoomCeiling.RISE[RoomCeiling.ROCK])
	var lowest: float = INF
	var highest: float = -INF
	var roughest: float = 0.0
	for step: int in range(-15, 16):
		var here: float = RoomCeiling.rock_height(cut_plan, step * 0.5, 0.0)
		lowest = minf(lowest, here)
		highest = maxf(highest, here)
		roughest = maxf(roughest, absf(here - RoomCeiling.rock_height(cut_plan, step * 0.5 + 0.25, 0.0)))
	check(highest < 4.0 + float(RoomCeiling.RISE[RoomCeiling.CUT]) + 0.15 and roughest < 0.45,
		"The cut roof is a low even arch: %.2f to %.2f, steps of %.2f at most" % [lowest, highest, roughest])
	# It meets a cave's rock at one height along a side: both come down to their walls alike.
	check(is_equal_approx(RoomCeiling.rock_height(rock_plan, 8.0, 3.0), RoomCeiling.rock_height(cut_plan, 8.0, 3.0)),
		"and stands where a cave's rock does at the room's edge: %.2f, %.2f" % [RoomCeiling.rock_height(cut_plan, 8.0, 3.0), RoomCeiling.rock_height(rock_plan, 8.0, 3.0)])
	# What the roof is built of is the readings' tool's (`materials.roof`, ARCH.26): kind_of() reads no words.
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "") == RoomCeiling.TIMBER, "A house nothing speaks for has timber over it")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "", RoomCeiling.TIMBER, true) == RoomCeiling.TIMBER, "A roof said to be beams is timber")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "", RoomCeiling.VAULT, true) == RoomCeiling.VAULT, "A roof said to be vaulted is stone")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked") == RoomCeiling.VAULT, "A region of stone builds its roofs in stone")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked", RoomCeiling.TIMBER, true) == RoomCeiling.TIMBER, "but a roof said to be timber stays timber in it")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "worked", RoomCeiling.TIMBER, false) == RoomCeiling.VAULT,
		"while a building merely of wood there does not (its roof is not said)")
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "natural", "natural", RoomCeiling.TIMBER, true) == RoomCeiling.ROCK, "A natural cave under a roof has rock over it (FIX.482)")
	check(RoomCeiling.kind_of(SkyRule.OPEN, "worked", "") == "", "The open sky has no ceiling")
	check(RoomCeiling.roof_of({"roof": "stone", "how": {"roof": "desc"}}) == [RoomCeiling.VAULT, true]
		and RoomCeiling.roof_of({"roof": "timber", "how": {"roof": "building"}}) == [RoomCeiling.TIMBER, false]
		and RoomCeiling.roof_of(null) == ["", false], "roof_of() reads `materials.roof` and whether it is said of the roof")

	var catalogue := MapCatalogue.new()
	catalogue.index_room(room("1", "FIELD", "A meadow under the sky.", "SUNDEATH", [0, 0, 0]))
	catalogue.index_room(room("2", "TUNNEL", "A narrow way through the earth.", "NO_SUNDEATH", [1, 0, 0]))
	catalogue.index_room(room("3", "CAVERN", "A vast cavern opens in the dark.", "NO_SUNDEATH", [2, 0, 0]))
	catalogue.index_room(room("4", "INDOORS", "Smoke-blackened beams run along the low ceiling of the kitchen.", "NO_SUNDEATH", [3, 0, 0]))
	catalogue.index_room(room("5", "INDOORS", "A vaulted ceiling arches over the chapel.", "NO_SUNDEATH", [4, 0, 0]))
	catalogue.index_room(room("6", "CITY", "This hall was hewn from the living rock.", "NO_SUNDEATH", [5, 0, 0]))
	# A cave with a room right over it has only the gap up to that room's floor.
	catalogue.index_room(room("7", "TUNNEL", "A low passage.", "NO_SUNDEATH", [6, 0, 0]))
	catalogue.index_room(room("8", "FIELD", "Grass over the passage.", "SUNDEATH", [6, 0, 1]))
	var overlay := MapOverlay.new()
	# What tools/readings_materials.py writes for the kitchen's beams and the chapel's vault (ARCH.26).
	overlay.set_room_entry("4", {"materials": {"roof": "timber", "how": {"roof": "desc"}}})
	overlay.set_room_entry("5", {"materials": {"roof": "stone", "how": {"roof": "desc"}}})
	# The kitchen drawn at half scale, as a hand scales a room or a miniature draws its rooms (MapLayout.scale_of()):
	# its walls stand half as tall, and its ceiling has to come down with them (TODO FIX.17).
	LayoutSpaces.apply_spaces(catalogue.layout, {}, null, {"4": {"scale": 0.5}})
	check(is_equal_approx(catalogue.layout.scale_of("4"), 0.5), "Room 4 is drawn at half scale: %f" % catalogue.layout.scale_of("4"))
	bake_made_up(catalogue, overlay)

	var window := MapWindow.new()
	root.add_child(window)
	window.configure(catalogue, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	check(window.views.size() >= 7, "The window built the rooms: %d" % window.views.size())
	for view: MapRoomView in window.views.values():
		check(view.ceiling == null, "No ceiling is built for the map's camera: room %s" % view.id)

	window.roofing.set_ceilings(true)
	var views: Dictionary = window.views
	check(views["1"].ceiling == null, "A room under the open sky has none")
	var expected: Dictionary = {"2": RoomCeiling.ROCK, "3": RoomCeiling.ROCK, "4": RoomCeiling.TIMBER,
		"5": RoomCeiling.VAULT, "6": RoomCeiling.HEWN, "7": RoomCeiling.ROCK}
	for id: String in expected:
		var view: MapRoomView = views[id]
		check(view.ceiling != null and view.ceiling.visible, "Room %s has a ceiling in first person" % id)
		if view.ceiling == null:
			continue
		check(str(view.ceiling.get_meta("ceiling_kind", "")) == expected[id],
			"Room %s has %s over it, not %s" % [id, expected[id], view.ceiling.get_meta("ceiling_kind", "")])

	# Rock is not a plane: its underside rises and falls, and rock hangs from it.
	var tunnel: MeshInstance3D = views["2"].ceiling
	var plan: Dictionary = tunnel.get_meta("ceiling_plan")
	var box: AABB = tunnel.mesh.get_aabb()
	check(box.size.y > 1.2, "A cave's ceiling is uneven, not flat: %f" % box.size.y)
	var heights: Dictionary = {}
	for point: Vector3 in tunnel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		heights[snappedf(point.y, 0.05)] = true
	check(heights.size() > 30, "and its faces stand at many heights: %d" % heights.size())
	# Hanging, away from the edge where the rock already comes down into the walls.
	var hanging: float = INF
	for point: Vector3 in tunnel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
		if absf(point.x) < 6.0 and absf(point.z) < 6.0:
			hanging = minf(hanging, point.y)
	check(hanging < float(plan["edge"]) - 0.4, "Rock hangs from it: %f under an edge of %f" % [hanging, plan["edge"]])
	check(box.position.y >= RoomCeiling.LOWEST_TIP - 0.01, "but well over anyone's head: %f" % box.position.y)
	# In the rock colour of the walls: the material the room draws its walls with.
	if WallKits.available("natural"):
		check(tunnel.material_override == views["2"].kit_material(CaveKit.mesh("wall", "natural")),
			"A cave's ceiling is drawn in the material of its walls")
	# Higher in a cavern than a tunnel, and lower again under another room.
	var cavern: MeshInstance3D = views["3"].ceiling
	check(cavern.mesh.get_aabb().end.y > box.end.y + 1.0, "A cavern stands higher than a tunnel: %f against %f"
		% [cavern.mesh.get_aabb().end.y, box.end.y])
	var under: MeshInstance3D = views["7"].ceiling
	check(under.mesh.get_aabb().end.y <= Grid.LEVEL_HEIGHT, "A cave under a room stays under its floor: %f"
		% under.mesh.get_aabb().end.y)
	# Timber: boards at the edge, beams hanging under them.
	var timber: MeshInstance3D = views["4"].ceiling
	var timber_box: AABB = timber.mesh.get_aabb()
	check(timber_box.size.y > 0.4 and timber_box.size.y < 0.7, "Boards on beams, not a flat plane: %f" % timber_box.size.y)
	# A vault rises from the walls to its crown.
	var vault: MeshInstance3D = views["5"].ceiling
	check(vault.mesh.get_aabb().size.y > 0.9, "A vault rises: %f" % vault.mesh.get_aabb().size.y)
	var hewn: MeshInstance3D = views["6"].ceiling
	check(hewn.mesh.get_aabb().size.y > 1.2, "A hewn hall's vault rises higher: %f" % hewn.mesh.get_aabb().size.y)
	# Tucked just under the tops of the walls the room was built with, so no sky shows between: the kit's wall pieces, not the taller arch over a
	# doorway.
	var kit: Dictionary[Mesh, bool] = {}
	for family: String in WallKits.packs():
		for piece: String in ["wall", "wall_half"]:
			if CaveKit.mesh(piece, family) != null:
				kit[CaveKit.mesh(piece, family)] = true
	for id: String in expected:
		var view: MapRoomView = views[id]
		var walls: float = 0.0
		for group: Node3D in view.wall_groups:
			walls = maxf(walls, RoomCeiling.tallest_under(group, view, kit))
		var edge: float = float((view.ceiling.get_meta("ceiling_plan") as Dictionary)["edge"])
		# Where the edge is drawn, in the room's own frame: at the room's scale (RoomCeiling.build()).
		edge *= view.ceiling.scale.y
		check(is_equal_approx(edge, RoomCeiling.edge_of(view, catalogue)), "Room %s's ceiling edge is at its scale: %f against %f"
			% [id, edge, RoomCeiling.edge_of(view, catalogue)])
		if walls > 0.0:
			check(edge < walls, "Room %s's ceiling edge sits under its walls' tops: %f against %f" % [id, edge, walls])
	# The half-scale kitchen: its ceiling at half height, and no larger than the room. Its mesh, in the frame the rooms
	# stand in, lies within the room's rectangle (MapLayout.rect_of(), in cells of SIZE units, north being -z).
	var small: MapRoomView = views["4"]
	var drawn: AABB = small.transform * small.ceiling.transform * small.ceiling.mesh.get_aabb()
	var cell: Rect2 = catalogue.layout.rect_of("4")
	var bounds := Rect2(small.position.x - cell.size.x * Grid.SIZE * 0.5, small.position.z - cell.size.y * Grid.SIZE * 0.5,
		cell.size.x * Grid.SIZE, cell.size.y * Grid.SIZE).grow(0.05)
	check(bounds.encloses(Rect2(drawn.position.x, drawn.position.z, drawn.size.x, drawn.size.z)),
		"The half-scale room's ceiling lies within its rectangle: %s in %s" % [drawn, bounds])
	check(drawn.end.y - small.position.y < RoomCeiling.standard_edge() * 0.5 + 0.5,
		"and hangs at half the height, not at full height: its top %f" % (drawn.end.y - small.position.y))
	# One mesh a shape: two rooms asking for the same ceiling share it.
	var again: MeshInstance3D = RoomCeiling.build(views["2"], catalogue, overlay)
	check(again.mesh == tunnel.mesh, "A ceiling is built once and shared")
	again.free()

	window.roofing.set_ceilings(false)
	for id: String in expected:
		check(not views[id].ceiling.visible, "Room %s's ceiling is hidden again outside first person" % id)
	window.queue_free()
	await process_frame

	# Rooms open to each other: a cross of tunnels round a middle with no walls at all, a lone wall, a passage of hewn halls with the open sky off one
	# of them and a way up at its end, and a cave opening into a hall.
	var open_map := MapCatalogue.new()
	open_map.index_room(joined("20", "TUNNEL", "A crossing of tunnels.", [20, 0, 0], {"north": "21", "east": "22", "south": "23", "west": "24"}))
	open_map.index_room(joined("21", "TUNNEL", "A tunnel.", [20, 1, 0], {"south": "20"}))
	open_map.index_room(joined("22", "TUNNEL", "A tunnel.", [21, 0, 0], {"west": "20", "east": "30", "north": "25"}))
	open_map.index_room(joined("23", "TUNNEL", "A tunnel.", [20, -1, 0], {"north": "20"}))
	open_map.index_room(joined("24", "TUNNEL", "A tunnel.", [19, 0, 0], {"east": "20"}))
	open_map.index_room(joined("25", "TUNNEL", "A tunnel.", [21, 1, 0], {"south": "22"}))
	open_map.index_room(joined("30", "CITY", "This hall was hewn from the living rock.", [22, 0, 0], {"west": "22", "east": "31"}))
	open_map.index_room(joined("31", "CITY", "This hall was hewn from the living rock.", [23, 0, 0], {"west": "30", "east": "32", "north": "33"}))
	open_map.index_room(joined("32", "CITY", "This hall was hewn from the living rock.", [24, 0, 0], {"west": "31", "up": "34"}))
	open_map.index_room(joined("33", "FIELD", "Grass under the sky.", [23, 1, 0], {"south": "31"}, "SUNDEATH"))
	open_map.index_room(joined("34", "CITY", "This hall was hewn from the living rock.", [30, 5, 1], {"down": "32"}))
	var open_window := MapWindow.new()
	root.add_child(open_window)
	var open_overlay := MapOverlay.new()
	bake_made_up(open_map, open_overlay)
	open_window.configure(open_map, open_overlay, "20")
	open_window.build_all_pending()
	open_window.update_boundaries()
	open_window.roofing.set_ceilings(true)
	var built: Dictionary = open_window.views
	var middle: Dictionary = built["20"].ceiling.get_meta("ceiling_plan")
	check(middle["room_sides"] == [RoomCeiling.OPEN, RoomCeiling.OPEN, RoomCeiling.OPEN, RoomCeiling.OPEN],
		"A crossing is open on every side: %s" % [middle["room_sides"]])
	for id: String in ["20", "21", "22", "30", "31", "32"]:
		check(is_equal_approx(float((built[id].ceiling.get_meta("ceiling_plan") as Dictionary)["edge"]), RoomCeiling.standard_edge()),
			"Room %s's ceiling edge is the one every room shares, walls or none" % id)
	var hall: Dictionary = built["31"].ceiling.get_meta("ceiling_plan")
	check(hall["room_sides"][1] == RoomCeiling.MOUTH, "A hall open to the sky has nothing to run on into there: %s" % [hall["room_sides"]])
	check(int(hall["axis"]) == 0, "The passage of halls is vaulted along its length")
	var survey: Dictionary = survey_ceilings(open_window)
	print("Open rooms: %s" % survey)
	check(int(survey["joins"]) >= 10, "Open neighbours were compared: %d" % survey["joins"])
	check(int(survey["gaps"]) == 0, "Open neighbours share the edge between them, with no step open: %s" % [survey["gap_at"]])
	check(int(survey["mouths"]) >= 1 and int(survey["hanging"]) == 0,
		"A ceiling over an opening onto nothing roofed is faced there, not hanging: %s" % [survey["hanging_at"]])
	check(int(survey["void"]) == 0, "Looking straight up anywhere in a room with a ceiling shows the ceiling: %s" % [survey["void_at"]])
	check(int(survey["floating"]) == 0, "Every wall piece stands on the floor: %s" % [survey["floating_at"]])
	# The way up is a shaft: over the stairs the ceiling opens and the opening is capped above it.
	var shaft_room: MapRoomView = built["32"]
	var shaft_plan: Dictionary = shaft_room.ceiling.get_meta("ceiling_plan")
	var opening: Rect2 = shaft_plan["room_hole"]
	check(opening.has_area(), "A way up opens the ceiling over its stairs")
	if opening.has_area():
		var over: float = height_over(shaft_room, opening.get_center())
		check(over > float(shaft_plan["edge"]) + RoomCeiling.SHAFT_RISE * 0.9,
			"and the opening is a shaft rising to a cap: %f over the stairs" % over)
		var half: float = Grid.SIZE / 2.0
		check(opening.end.x >= half - 0.01 or opening.end.y >= half - 0.01 or opening.position.x <= -half + 0.01
			or opening.position.y <= -half + 0.01, "A way up at the side of a room opens at that side: %s" % opening)
	open_window.queue_free()
	await process_frame

	await buildings_and_neighbours()

	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="): map_path = argument.trim_prefix("--map=")
	if not map_path.is_empty():
		var opened: BakedMapLoad.Loaded = open_baked_map(map_path)
		if not opened.error.is_empty():
			end_test(1)
			return
		var world: MapCatalogue = opened.catalogue
		var visuals: MapOverlay = opened.overlay
		var counts: Dictionary = {}
		var silent: Dictionary = {}
		var strays: Array = []
		for id: String in world.rooms:
			var sky: String = SkyRule.on(world, visuals).sky(id)
			if sky == SkyRule.OPEN:
				continue
			var terrain: String = world.field(id, "terrain", "")
			var kind: String = RoomCeiling.ceiling_kind(world, visuals, id)
			counts[kind] = int(counts.get(kind, 0)) + 1
			var patch: Dictionary = visuals.resolve(world, id)
			var roof: Array = RoomCeiling.roof_of(patch.get("materials"))
			if sky == SkyRule.ROOFED and not bool(roof[1]):
				silent[kind] = int(silent.get(kind, 0)) + 1
				if SkyRule.on(world, visuals).look_sky(id) == SkyRule.ROOFED and not StoreyRead.open_above(world.layout, id):
					var masonry: String = str(patch.get("masonry", ""))
					var wanted: Array = [RoomCeiling.TIMBER]
					if masonry == "natural":
						wanted = [RoomCeiling.ROCK, RoomCeiling.CUT]
					elif masonry == "worked" or str(roof[0]) == RoomCeiling.VAULT:
						wanted = [RoomCeiling.VAULT]
					if not kind in wanted:
						strays.append("%s %s masonry '%s' roof '%s'" % [id, kind, masonry, roof[0]])
			if CaveRule.applies_to(terrain) and sky == SkyRule.UNDERGROUND:
				var drawn_under: String = SkyRule.on(world, visuals).look_sky(id)
				check(kind != RoomCeiling.TIMBER and kind != RoomCeiling.VAULT or drawn_under != SkyRule.UNDERGROUND,
					"Cave %s has a built ceiling" % id)
		print("Ceilings over the map: %s; roofs the words say nothing of: %s" % [counts, silent])
		for kind: String in [RoomCeiling.ROCK, RoomCeiling.HEWN, RoomCeiling.VAULT, RoomCeiling.TIMBER]:
			check(int(counts.get(kind, 0)) > 20, "Some rooms have %s over them" % kind)
		check(strays.is_empty(), "A silent roof takes its building's masonry: stone vaults, natural rock, timber otherwise: %d do not, %s" % [strays.size(), strays.slice(0, 8)])
		# The rooms of a building joined without a door: the Loft and the Attic by hand, the farmhouse on the
		# road to the Grey Havens by the rule (its living room and bedroom, one name and another).
		for pair: Array in [["982", 3, "17692"], ["1361", -1, "1387"]]:
			var from: String = pair[0]
			if not world.rooms.has(from) or not world.rooms.has(str(pair[2])):
				continue
			var towards: int = int(pair[1])
			if towards < 0:
				for side: int in range(4):
					if str(pair[2]) in world.layout.beside(from, side):
						towards = side
			if towards < 0:
				continue
			var between: Dictionary = MapPresentation.boundary(world, visuals, from, towards)
			check(str(between["kind"]) == "stone" and bool(between["opening"]),
				"%s and %s have a wall with an opening between them: %s" % [world.rooms[from]["name"], world.rooms[str(pair[2])]["name"], between])
		# What lies along the sides of every room with a ceiling.
		var sides: Dictionary = {}
		var walls: Dictionary = {}
		for id: String in world.rooms:
			if RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				continue
			var outline: Dictionary = RoomCeiling.outline_of(world, visuals, id)
			var walled: int = 0
			for side: String in outline["sides"]:
				sides[side] = int(sides.get(side, 0)) + 1
				walled += int(side == RoomCeiling.WALL)
			walls[walled] = int(walls.get(walled, 0)) + 1
		print("Sides of ceilings over the map: %s; rooms by walls: %s" % [sides, walls])
		# The readings' ceilings (TODO FEAT.18, step 1: OverlaySchema.READINGS_CEILINGS_LAYER, tools/readings_ceilings.py):
		# the layer is valid and loaded under readings.json, a room of it gets its rise, a hand's rise wins, and a room
		# overhead still caps it (counted and named, not fought).
		check(MapOverlay.DEFAULTS.find(OverlaySchema.READINGS_CEILINGS_LAYER) >= 0
			and MapOverlay.DEFAULTS.find(OverlaySchema.READINGS_CEILINGS_LAYER) < MapOverlay.DEFAULTS.find(MapOverlay.READINGS),
			"The readings' ceilings are loaded, under readings.json")
		var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_CEILINGS_LAYER))
		var raw_rooms: Dictionary = raw.get("rooms", {}) if raw is Dictionary else {}
		var invalid: Array[String] = []
		for key: String in raw_rooms:
			var error: String = OverlaySchema.patch_error(raw_rooms[key])
			if not error.is_empty() and invalid.size() < 5:
				invalid.append("%s: %s" % [key, error])
		check(raw_rooms.size() > 400 and invalid.is_empty(), "Every room of the readings' ceilings is valid (%d rooms): %s" % [raw_rooms.size(), invalid])
		var read := MapOverlay.new()
		check(OverlayMerge.load_files(read, [OverlaySchema.READINGS_CEILINGS_LAYER], world), read.error)
		var by_hand := MapOverlay.new()
		check(OverlayMerge.load_files(by_hand, [MapOverlay.READINGS], world), by_hand.error)
		var given: int = 0
		var hand_wins: int = 0
		var capped: Array[String] = []
		var roofless: Array[String] = []
		for id: String in read.data["rooms"]:
			var proposed: Variant = (read.data["rooms"][id] as Dictionary).get("ceiling_rise")
			if not world.rooms.has(id) or proposed == null:
				continue
			var resolved: Variant = visuals.resolve(world, id).get("ceiling_rise")
			var hand: Variant = resolved if (resolved is float or resolved is int) and not is_equal_approx(float(resolved), float(proposed)) else null
			var wanted: float = float(hand) if hand != null else float(proposed)
			# One rise a hall, the highest its rooms say (RoomCeiling.hall_of()).
			wanted = maxf(wanted, float(RoomCeiling.hall_of(world, visuals, id).get("rise", 0.0)))
			if RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				roofless.append("%s %s" % [id, world.rooms[id].get("name", "")])
				continue
			var vaulted: Dictionary = RoomCeiling.outline_of(world, visuals, id)
			var limit: float = float(vaulted["cap"]) - (float(vaulted["edge"]) - float(vaulted["lift"])) if vaulted["cap"] != INF else INF
			var whole: float = float(vaulted["lift"]) + float(vaulted["rise"])
			var most: float = minf(wanted, maxf(limit, 0.0))
			if str(vaulted["kind"]) == RoomCeiling.TIMBER:
				most = minf(most, RoomCeiling.LIFT_MOST_ROOFED)
			check(absf(whole - most) < 0.06 and is_equal_approx(float(vaulted["edge"]), snappedf(RoomCeiling.standard_edge() + float(vaulted["lift"]), 0.01)),
				"Room %s's ceiling rises %s as said (%s, cap %s): lift %s and rise %s" % [id, wanted, "by hand" if hand != null else "the reading", limit, vaulted["lift"], vaulted["rise"]])
			given += 1
			hand_wins += int(hand != null and not is_equal_approx(float(hand), float(proposed)))
			if wanted > limit + 0.01:
				capped.append("%s %s (%s -> %s)" % [id, world.rooms[id].get("name", ""), wanted, whole])
		print("The readings' ceilings: %d rooms rise as said, a hand's value over the reading's in %d; under no ceiling (open sky) %d: %s; capped by a room overhead %d: %s"
			% [given, hand_wins, roofless.size(), roofless, capped.size(), capped])
		check(given > 330, "The readings' ceilings reach the rooms: %d" % given)
		# FEAT.18, step 2: a ceiling the reading finds out of sight is no ceiling: the walls up as far as they go, no
		# form over them, and the dark drawn unlit (RoomCeiling.material_for()).
		var unseen: int = 0
		var unseen_wrong: Array[String] = []
		for id: String in read.data["rooms"]:
			if not world.rooms.has(id) or (read.data["rooms"][id] as Dictionary).get("ceiling_unseen") != true \
					or visuals.resolve(world, id).get("ceiling_rise") != null \
					or RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				continue
			var dark: Dictionary = RoomCeiling.outline_of(world, visuals, id)
			unseen += 1
			if not bool(dark["unseen"]) or float(dark["rise"]) != 0.0 or (dark["cap"] == INF and float(dark["lift"]) < 2.0):
				unseen_wrong.append("%s %s" % [id, dark])
		print("The readings' ceilings out of sight: %d rooms" % unseen)
		# Durin's Chimney: the eight rooms of the shaft the readings did not list are out of sight by hand (readings.json).
		for id: String in ["34314", "34315", "37452", "37453", "37520", "37521", "37770", "37771", "37216", "37959"]:
			if world.rooms.has(id) and not RoomCeiling.ceiling_kind(world, visuals, id).is_empty():
				check(bool(RoomCeiling.outline_of(world, visuals, id)["unseen"]), "Durin's Chimney (%s) has the dark over it" % id)
		check(unseen > 60 and unseen_wrong.is_empty(), "A ceiling out of sight has no form and its walls go up (%d rooms): %s" % [unseen, unseen_wrong.slice(0, 3)])
		if world.rooms.has("119186"):
			var stone: Dictionary = RoomCeiling.outline_of(world, visuals, "119186")
			check(hand_wins > 0 and is_equal_approx(float(stone["rise"]) + float(stone["lift"]), 12.0),
				"The Stone Hall keeps the hand's 12 m over the reading's 14: %s" % stone)
		if world.rooms.has("37831"):
			var dining: Dictionary = RoomCeiling.outline_of(world, visuals, "37831")
			check(is_equal_approx(float(dining["rise"]) + float(dining["lift"]), 14.0) and float(dining["lift"]) > 2.0,
				"Moria's Dining Hall rises 14 m by its reading, its walls with it: %s" % dining)
		# A hall is one ceiling at the height of its freest room (RoomCeiling.hall_over(); the user on the Blackened
		# Hall, 2026-10-09: "Two more rooms in blackened hall need their height adjusted to the otherwise perfect
		# level ... 42130 and 42129"): as the game lays the map out, with its places' storeys stacked, the Ceremonial
		# Hall and the Dark Road stand a storey over those two of the hall's nine rooms, and the cap under a room
		# overhead held the two at the walls' height under a vault twice as high.
		check(RoomCeiling.hall_over([0, 0, 1, 1, 3]) == 0 and RoomCeiling.hall_over([1, 2, 1]) == 2 and RoomCeiling.hall_over([1, 1]) == 1
			and RoomCeiling.hall_over([]) == 0, "A hall is capped by the furthest room over any of its rooms, and by none where one of them is free")
		var as_laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.layers())
		as_laid_rounds = as_laid if as_laid.catalogue != null and as_laid.overlay != null else null
		check(as_laid.catalogue != null and as_laid.overlay != null, "The map lays out as the game lays it")
		if as_laid.catalogue != null and as_laid.overlay != null and as_laid.catalogue.rooms.has("42130"):
			var hall_south: Dictionary = RoomCeiling.outline_of(as_laid.catalogue, as_laid.overlay, "42137")
			for id: String in ["42130", "42129"]:
				var hall_member: Dictionary = RoomCeiling.outline_of(as_laid.catalogue, as_laid.overlay, id)
				check(not RectIndex.above(as_laid.catalogue.layout, id).is_empty(), "A room stands over %s of the Blackened Hall" % id)
				check(str(hall_member["hall_id"]) == str(hall_south["hall_id"]) and not str(hall_member["hall_id"]).is_empty()
					and is_equal_approx(float(hall_member["edge"]), float(hall_south["edge"])) and is_equal_approx(float(hall_member["rise"]), float(hall_south["rise"]))
					and float(hall_member["lift"]) > 2.0,
					"%s of the Blackened Hall stands as high as the hall, whatever stands over it: %s against %s" % [id, hall_member, hall_south])
			# Every hall on the map: its rooms of one kind of ceiling at one height.
			var hall_heights: Dictionary = {}
			var hall_uneven: Array[String] = []
			for key: Variant in as_laid.overlay.data["rooms"]:
				if not as_laid.catalogue.rooms.has(str(key)) or RoomCeiling.hall_of(as_laid.catalogue, as_laid.overlay, str(key)).is_empty():
					continue
				var hall_room: Dictionary = RoomCeiling.outline_of(as_laid.catalogue, as_laid.overlay, str(key))
				var hall_group: String = "%s %s" % [RoomCeiling.hall_of(as_laid.catalogue, as_laid.overlay, str(key))["id"], hall_room["kind"]]
				var hall_high: float = float(hall_room["edge"]) + float(hall_room["rise"])
				if hall_heights.has(hall_group) and absf(float(hall_heights[hall_group]) - hall_high) > 0.06 and hall_uneven.size() < 5:
					hall_uneven.append("%s %s: %.2f against %.2f" % [key, hall_group, hall_high, hall_heights[hall_group]])
				hall_heights[hall_group] = hall_heights.get(hall_group, hall_high)
			print("Halls as the game lays them: %d groups of one hall and kind" % hall_heights.size())
			check(hall_heights.size() > 30 and hall_uneven.is_empty(), "The rooms of a hall under one kind of ceiling stand at one height (%d groups): %s" % [hall_heights.size(), hall_uneven])
		# Rooms built as the window builds them, round a dwarven city (Kizdin Crafts, open on three sides with the way up at its side), a pillared
		# hall in Moria, a cavern in the goblins' warren and a crossing of tunnels.
		for centre: String in ["1", "34285", "9232", "747", "37246", "37815", "102655", "9242", "112064"]:
			if not world.rooms.has(centre):
				continue
			var near := MapWindow.new()
			near.radius = 4
			root.add_child(near)
			near.configure(world, visuals, centre)
			near.build_all_pending()
			near.update_boundaries()
			near.roofing.set_ceilings(true)
			var found: Dictionary = survey_ceilings(near)
			print("Round %s (%s): %s" % [centre, world.rooms[centre].get("name", ""), found])
			# FIX.426: open neighbours' ceilings meeting at their edge is listed (gaps), not asserted, until that fix (and in risen_walls()).
			check(int(found["hanging"]) == 0, "Round %s no ceiling hangs over an opening onto nothing: %s" % [centre, found["hanging_at"]])
			check(int(found["void"]) == 0, "Round %s looking up always shows a ceiling: %s" % [centre, found["void_at"]])
			check(int(found["floating"]) == 0, "Round %s every wall piece stands on the floor: %s" % [centre, found["floating_at"]])
			# A room of the bake's cave shell is roofed by the shell (CaveRoomField.takes_ceiling(): its rock, its dark, its one dome over a
			# hall, bake/cave_shell; tests/test_cave_shell.py), not by a ceiling of its own. What follows is RoomCeiling's: for a shell's
			# room it is what the game draws without the shell (no bake), so the round is built again with the shells withheld (FIX.764).
			var centre_view: MapRoomView = near.views.get(centre)
			if centre_view != null and centre_view.has_meta(CaveRoomField.SHELL):
				check(centre_view.ceiling == null or not centre_view.ceiling.visible,
					"Round %s a room of a cave shell shows no ceiling of its own: the shell roofs it" % centre)
				near.queue_free()
				await process_frame
				var shells: Variant = world.get_meta(&"cave_shells")
				world.set_meta(&"cave_shells", CaveShellFile.new())
				near = MapWindow.new()
				near.radius = 4
				root.add_child(near)
				near.configure(world, visuals, centre)
				near.build_all_pending()
				near.update_boundaries()
				near.roofing.set_ceilings(true)
				world.set_meta(&"cave_shells", shells)
			# FEAT.18, step 2: the rooms of one hall are one ceiling: one ridge down the hall's middle, not one a room (the walls
			# against a risen ceiling: risen_walls(), on the game's layout).
			var risen: Dictionary = survey_risen(near, world)
			print("  risen: %s" % risen)
			# The light reaches toward a risen vault (MapRoomView.build_vault_fill()), and none is set on the dark.
			if centre in ["37246", "37815", "102655", "9242", "112064"]:
				var middle_room: MapRoomView = near.views[centre]
				var up_light := middle_room.get_node_or_null(MapRoomView.VAULT_FILL) as SpotLight3D
				var over: Dictionary = middle_room.ceiling.get_meta("ceiling_plan") if middle_room.ceiling != null else {}
				if centre == "112064":
					var dark_lid := middle_room.ceiling.material_override as BaseMaterial3D if middle_room.ceiling != null else null
					check(bool(over.get("unseen", false)) and up_light == null and dark_lid != null
						and dark_lid.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED,
						"Round %s the ceiling out of sight is the dark, unlit, with no light set on it: %s" % [centre, over])
					# The dark reads as depth, not as a lid (the user, 2026-10-09): the sheet is the darkest of it with
					# faint ribs just under it, and a veil hangs inside each walled side, clear at its foot and black
					# where it meets the sheet, so the walls are lost in the dark by degrees.
					var sheet_tones: Dictionary = {}
					var lid_mesh: Mesh = middle_room.ceiling.mesh if middle_room.ceiling != null else null    # (FIX.765: none built is a red, not a crash)
					for tone: Color in ((lid_mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR] as PackedColorArray) if lid_mesh != null else PackedColorArray()):
						sheet_tones[snappedf(tone.v, 0.01)] = true
					check(sheet_tones.size() >= 4 and float(sheet_tones.keys().min()) * dark_lid.albedo_color.v < 0.04,
						"Round %s the dark has faint ribs under its sheet: tones %s" % [centre, sheet_tones.keys()])
					var veil := middle_room.ceiling.get_node_or_null(RoomCeiling.VEIL) as MeshInstance3D if middle_room.ceiling != null else null
					check(veil != null and veil.mesh != null, "Round %s the dark's layers hang in the room" % centre)
					if veil != null and veil.mesh != null:
						# Level sheets across the whole room, each taking more than the one under it, from under the usual
						# ceiling to a little under the sheet: whatever stands in the room is seen through as many as lie
						# under it, so walls, columns and a tower alike go dark with height (no material of their own).
						var veil_points: PackedVector3Array = veil.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
						var veil_tones: PackedColorArray = veil.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]
						var veil_levels: Dictionary = {}
						# The layers are the mesh's first quads; the aprons follow.
						for k: int in range(mini(veil_points.size(), RoomCeiling.VEIL_LAYERS * 6)):
							veil_levels[snappedf(veil_points[k].y, 0.01)] = veil_tones[k].a
						var veil_heights: Array = veil_levels.keys()
						veil_heights.sort()
						var veil_rising: bool = true
						var veil_left: float = 1.0
						for k: int in range(veil_heights.size()):
							veil_rising = veil_rising and (k == 0 or float(veil_levels[veil_heights[k]]) >= float(veil_levels[veil_heights[k - 1]]))
							veil_left *= 1.0 - float(veil_levels[veil_heights[k]])
						check(veil_heights.size() >= RoomCeiling.VEIL_LAYERS and veil_rising and float(veil_heights[0]) < RoomCeiling.standard_edge()
							and float(veil_heights[-1]) < float(over["edge"]) and float(veil_heights[-1]) > float(over["edge"]) - 2.0,
							"Round %s the layers stand from under the usual ceiling (%.2f) to under the sheet (%.2f), each darker: %d of them" % [centre, veil_heights[0], veil_heights[-1], veil_heights.size()])
						check(veil_left < 0.12 and float(veil_levels[veil_heights[0]]) < 0.15, "Round %s through all the layers a tenth is left, through the first nearly all: %.3f, %.2f" % [centre, veil_left, veil_levels[veil_heights[0]]])
						check((veil.material_override as BaseMaterial3D).transparency != BaseMaterial3D.TRANSPARENCY_DISABLED
							and veil.layers == middle_room.ceiling.layers, "Round %s the layers are see-through, on their ceiling's layer" % centre)
						# An apron of shadow in under the lit ceiling across each open side onto a lower one.
						var apron_sides: int = 0
						for side: int in range(4):
							apron_sides += int(float(over["dark_aprons"][side]) >= 0.0)
						var veil_outside: int = 0
						for k: int in range(veil_points.size()):
							veil_outside += int(absf(veil_points[k].x) > 8.05 or absf(veil_points[k].z) > 8.05)
						check((veil_outside > 0) == (apron_sides > 0), "Round %s the dark's shadow reaches in under the lit ceilings beside it: %d sides, %d points past the room's sides" % [centre, apron_sides, veil_outside])
			if centre in ["37246", "9242"]:
				check(int(risen["hall_rooms"]) > 3 and int(risen["crowned"]) > 0 and int(risen["crowned"]) < int(risen["hall_rooms"])
					and int(risen["ridges_apart"]) == 0,
					"Round %s the hall's rooms share one ceiling, its crown over the hall's middle alone: %s" % [centre, risen])
			if centre == "34285":
				check(int(found["meshes"]) * 3 < int(found["rooms"]) * 2,
					"Rooms of a hall share their ceilings' meshes: %d for %d rooms" % [found["meshes"], found["rooms"]])
			near.queue_free()
			await process_frame

	if as_laid_rounds != null:
		await risen_walls(as_laid_rounds)
	if failed:
		end_test(1)
		return
	print("PASS: rock over caves, vaults over halls, timber under roofs, and none of it for the map's camera")
	end_test(0)


## TODO 5.6: what a silent building is roofed with, walls between the rooms of a building and at its way in from the open, the room across a side
## where a cell holds several, beams run on from room to room, and the rib along the line side-by-side vaults spring from.
func buildings_and_neighbours() -> void:
	# What its building says: the tool's `materials.roof` with how it was said (tests/test_readings_materials.py's Roofs
	# pins how it is worked out); the client takes it as it stands.
	check(RoomCeiling.kind_of(SkyRule.ROOFED, "worked", "", RoomCeiling.VAULT, false) == RoomCeiling.VAULT,
		"A silent room takes what its building says")
	var map := MapCatalogue.new()
	# What a building is built of, where its words say nothing of the roof.
	map.index_room(joined("40", "INDOORS", "The cold stone walls are bare.", [40, 0, 0], {}))
	map.index_room(joined("41", "INDOORS", "A plain room with a table.", [42, 0, 0], {"east": "42"}))
	map.index_room(joined("42", "INDOORS", "A vaulted ceiling arches over the chapel.", [43, 0, 0], {"west": "41"}))
	map.index_room(joined("43", "INDOORS", "A small hut of mud and reeds.", [45, 0, 0], {}))
	map.index_room(in_area(joined("44", "INDOORS", "A plain room with a table.", [47, 0, 0], {}), "Stoneland"))
	for k: int in range(4):
		map.index_room(in_area(joined(str(45 + k), "INDOORS", "Stone walls rise round a cold hearth.", [49 + 2 * k, 0, 0], {}), "Stoneland"))
	map.index_room(joined("49", "INDOORS", "A plain room with a table.", [58, 0, 0], {}))
	# Rooms of one building joined without a door: two names, one name, and a way in from the open.
	map.index_room(named(joined("50", "INDOORS", "Pots hang over the hearth.", [40, 4, 0], {"east": "51"}), "Kitchen"))
	map.index_room(named(joined("51", "INDOORS", "Chairs stand by the window.", [41, 4, 0], {"west": "50"}), "The Parlour"))
	map.index_room(named(joined("52", "INDOORS", "Long tables.", [43, 4, 0], {"east": "53"}), "Great Hall"))
	map.index_room(named(joined("53", "INDOORS", "Long tables.", [44, 4, 0], {"west": "52"}), "The Great Hall"))
	map.index_room(named(joined("54", "INDOORS", "A shed of tools.", [46, 4, 0], {"east": "55"}), "Tool Shed"))
	map.index_room(joined("55", "FIELD", "A yard under the sky.", [47, 4, 0], {"west": "54"}, "SUNDEATH"))
	# A covered street and a covered bridge drawn roofed stay open to the open ground; an inn named for a
	# bridge is still a building.
	map.index_room(named(joined("56", "INDOORS", "Stalls line the way.", [49, 4, 0], {"east": "57"}), "Trader's Way"))
	map.index_room(joined("57", "FIELD", "A park under the sky.", [50, 4, 0], {"west": "56"}, "SUNDEATH"))
	map.index_room(named(joined("58", "INDOORS", "A roof of shingles over the span.", [52, 4, 0], {"east": "59"}), "Covered Bridge over Loseithel"))
	map.index_room(joined("59", "FIELD", "The bank under the sky.", [53, 4, 0], {"west": "58"}, "SUNDEATH"))
	map.index_room(named(joined("64", "INDOORS", "A warm common room.", [55, 4, 0], {"east": "65"}), "The Inn at the Last Bridge"))
	map.index_room(joined("65", "FIELD", "The road under the sky.", [56, 4, 0], {"west": "64"}, "SUNDEATH"))
	# Two rooms in one cell beside a room: the first under the open sky, the one the way leads to roofed.
	map.index_room(named(joined("60", "INDOORS", "A passage.", [40, 8, 0], {"east": "62"}), "Passage"))
	map.index_room(joined("61", "FIELD", "Grass under the sky.", [41, 8, 0], {}, "SUNDEATH"))
	map.index_room(named(joined("62", "INDOORS", "A passage.", [41, 8, 0], {"west": "60"}), "Passage"))
	# A hall of two timber rooms of one name, open to each other east and west.
	map.index_room(named(joined("70", "INDOORS", "Beams run under the roof.", [40, 12, 0], {"east": "71"}), "Long Hall"))
	map.index_room(named(joined("71", "INDOORS", "Beams run under the roof.", [41, 12, 0], {"west": "70"}), "Long Hall"))
	# Four hewn halls in a square, each open to the next both ways: vaults side by side.
	var hewn: String = "This hall was hewn from the living rock."
	map.index_room(joined("80", "CITY", hewn, [40, 16, 0], {"east": "81", "north": "82"}))
	map.index_room(joined("81", "CITY", hewn, [41, 16, 0], {"west": "80", "north": "83"}))
	map.index_room(joined("82", "CITY", hewn, [40, 17, 0], {"east": "83", "south": "80"}))
	map.index_room(joined("83", "CITY", hewn, [41, 17, 0], {"west": "82", "south": "81"}))
	var overlay := MapOverlay.new()
	# As tools/readings_materials.py writes these rooms (its Roofs test has the same rooms); 42 says nothing here, so
	# 41 beside it is what the tool said of it and no walk of the client's.
	var roofs: Dictionary = {"40": ["stone", "implied"], "41": ["stone", "building"], "43": ["timber", "implied"],
		"44": ["stone", "region"]}
	for id: String in roofs:
		overlay.set_room_entry(id, {"materials": {"roof": roofs[id][0], "how": {"roof": roofs[id][1]}}})
	# The contract: walls of wood beside a stone room stay timber (the tool says timber; the client walks nothing).
	overlay.set_room_entry("42", {"materials": {"roof": "stone", "how": {"roof": "desc"}}})
	map.index_room(joined("39", "INDOORS", "A plain room.", [39, 0, 0], {"east": "40"}))
	overlay.set_room_entry("39", {"materials": {"walls": "timber", "roof": "timber", "how": {"walls": "stated", "roof": "implied"}}})
	bake_made_up(map, overlay)

	var built_of: Dictionary = {"40": RoomCeiling.VAULT, "41": RoomCeiling.VAULT, "43": RoomCeiling.TIMBER,
		"44": RoomCeiling.VAULT, "49": RoomCeiling.TIMBER, "39": RoomCeiling.TIMBER}
	var reasons: Dictionary = {"40": "its words say its walls are stone", "41": "a room of its building says its roof is stone",
		"43": "it is a hut", "44": "its area's roofed rooms say stone", "49": "nothing says otherwise",
		"39": "its walls are timber, whatever is beside it"}
	for id: String in built_of:
		check(RoomCeiling.ceiling_kind(map, overlay, id) == built_of[id], "Room %s is roofed with %s, as %s: %s"
			% [id, built_of[id], reasons[id], RoomCeiling.ceiling_kind(map, overlay, id)])

	var partition: Dictionary = MapPresentation.boundary(map, overlay, "50", 2)
	check(str(partition["kind"]) == "stone" and bool(partition["opening"]) and not bool(partition["door"]),
		"Two rooms of a building under different names have a wall with an opening between them: %s" % partition)
	check(str(MapPresentation.boundary(map, overlay, "51", 0)["kind"]) == "stone", "and from the other side too")
	check(str(MapPresentation.boundary(map, overlay, "52", 2)["kind"]) == "none", "Rooms of one name are one hall, open to each other")
	var way_in: Dictionary = MapPresentation.boundary(map, overlay, "54", 2)
	check(str(way_in["kind"]) == "stone" and bool(way_in["opening"]),
		"A way in from the open without a door is the building's wall with an opening: %s" % way_in)
	check(str(MapPresentation.boundary(map, overlay, "55", 0)["kind"]) == "stone", "seen from the open as well")
	check(RoomCeiling.outline_of(map, overlay, "54")["sides"][2] == RoomCeiling.WALL, "and the ceiling rests on it there")
	for pair: Array in [["56", "a covered street"], ["58", "a covered bridge"]]:
		var open_side: Dictionary = MapPresentation.boundary(map, overlay, str(pair[0]), 2)
		check(str(open_side["kind"]) == "none" and bool(open_side["opening"]),
			"%s drawn roofed keeps its side onto the open open: %s" % [pair[1], open_side])
	check(str(MapPresentation.boundary(map, overlay, "64", 2)["kind"]) == "stone",
		"but an inn named for a bridge is a building, walled at its way in")

	var crowded: Dictionary = RoomCeiling.outline_of(map, overlay, "60")
	check(crowded["sides"][2] == RoomCeiling.OPEN and str(crowded["across"][2]) == "62",
		"With two rooms in the cell beside, the ceiling runs on into the one the way leads to: %s %s" % [crowded["sides"], crowded["across"]])

	var window := MapWindow.new()
	root.add_child(window)
	window.radius = 30
	window.configure(map, overlay, "70")
	window.build_all_pending()
	window.update_boundaries()
	window.roofing.set_ceilings(true)
	var views: Dictionary = window.views
	for id: String in ["50", "70", "71", "80"]:
		check(views.has(id) and views[id].ceiling != null, "Room %s is built with a ceiling" % id)
	if views.has("50") and views["50"].ceiling != null:
		var kitchen: Dictionary = views["50"].ceiling.get_meta("ceiling_plan")
		check(kitchen["room_sides"][2] == RoomCeiling.WALL, "The kitchen's ceiling rests on the partition")
	if views.has("70") and views.has("71") and views["70"].ceiling != null and views["71"].ceiling != null:
		for id: String in ["70", "71"]:
			var hall: Dictionary = views[id].ceiling.get_meta("ceiling_plan")
			var towards: int = 2 if id == "70" else 0
			check(int(hall["turn"]) % 2 == 1, "Room %s's beams run east and west, across the opening: turn %d" % [id, hall["turn"]])
			var mesh_side: int = posmod(towards + int(hall["turn"]), 4)
			check(bool(hall["through"][mesh_side]), "Room %s's beams run on into the next room: %s" % [id, hall["through"]])
		# At the opening the beams of the two rooms hang at the same places: under each, the underside of a beam.
		var edge: float = float((views["70"].ceiling.get_meta("ceiling_plan") as Dictionary)["edge"])
		for z: float in [-6.0, -2.0, 2.0, 6.0]:
			var mine: float = height_over(views["70"], Vector2(7.9, z))
			var theirs: float = height_over(views["71"], Vector2(-7.9, z))
			check(mine < edge - 0.3 and absf(mine - theirs) < 0.02, "A beam meets its fellow across the opening at %.0f: %.2f and %.2f"
				% [z, mine, theirs])
	if views.has("80") and views["80"].ceiling != null:
		var bay: Dictionary = views["80"].ceiling.get_meta("ceiling_plan")
		check(int(bay["axis"]) == 0 and bay["room_sides"][1] == RoomCeiling.OPEN, "The hewn halls are vaulted east and west, side by side: %s" % [bay["room_sides"]])
		var springing: float = height_over(views["80"], Vector2(0.0, -7.8))
		check(springing < float(bay["edge"]) - 0.1, "A rib runs along the line two vaults side by side spring from: %.2f under an edge of %.2f"
			% [springing, bay["edge"]])
		# Past the rib's inner edge a haunch slopes on up into the vault: the ceiling there is lower than the
		# vault itself, where a rib alone would leave the vault bare.
		var over_haunch: float = height_over(views["80"], Vector2(2.0, -7.2))
		var bare: float = RoomCeiling.course_height(bay, -7.2)
		check(over_haunch < bare - 0.1, "and a haunch slopes from the rib on up into the vault: %.2f under the vault's %.2f"
			% [over_haunch, bare])
	var survey: Dictionary = survey_ceilings(window)
	print("Buildings and neighbours: %s" % survey)
	check(int(survey["gaps"]) == 0, "Ribs, beams and partitions leave no step open between neighbours: %s" % [survey["gap_at"]])
	check(int(survey["void"]) == 0, "and looking up always shows a ceiling: %s" % [survey["void_at"]])
	window.queue_free()
	await process_frame

## A room given a name of its own.
func named(entry: Dictionary, name: String) -> Dictionary:
	entry["name"] = name
	return entry

## A room given an area.
func in_area(entry: Dictionary, area: String) -> Dictionary:
	entry["fields"]["area"] = [area]
	return entry

## A room of the map with ways out, each to one room: {direction: room}.
func joined(id: String, terrain: String, description: String, position: Array, exits: Dictionary,
		sundeath: String = "NO_SUNDEATH") -> Dictionary:
	var entry: Dictionary = room(id, terrain, description, sundeath, position)
	for direction: String in exits:
		entry["exits"][direction] = {"outgoing": [exits[direction]], "door_name": "", "flags": ["EXIT"],
			"door_flags": [], "fields": {}, "attributes": {"dir": direction}}
	return entry

## A ceiling mesh's triangles in its own frame, filed by the square unit of floor they lie over, so a ray only meets the few that could be in its way.
var _probes: Dictionary = {}

## A ceiling with no mesh (built empty) has nothing to meet: no faces (FIX.765: the 718 script errors that hid the hall checks).
func probe_of(mesh: Mesh) -> Dictionary:
	if mesh == null:
		return {"faces": PackedVector3Array(), "buckets": {}}
	var key: int = mesh.get_instance_id()
	if _probes.has(key):
		return _probes[key]
	var faces: PackedVector3Array = mesh.get_faces()
	var buckets: Dictionary = {}
	for t: int in range(0, faces.size(), 3):
		var a: Vector3 = faces[t]
		var b: Vector3 = faces[t + 1]
		var c: Vector3 = faces[t + 2]
		for x: int in range(floori(minf(a.x, minf(b.x, c.x))), floori(maxf(a.x, maxf(b.x, c.x))) + 1):
			for z: int in range(floori(minf(a.z, minf(b.z, c.z))), floori(maxf(a.z, maxf(b.z, c.z))) + 1):
				var cell := Vector2i(x, z)
				if not buckets.has(cell):
					buckets[cell] = []
				(buckets[cell] as Array).append(t)
	var probe: Dictionary = {"faces": faces, "buckets": buckets}
	_probes[key] = probe
	return probe

## Where a room's ceiling is drawn, as a transform from the world into its mesh's own frame.
func into_mesh(view: MapRoomView) -> Transform3D:
	return (view.global_transform * view.ceiling.transform).affine_inverse()

## How high over the world point `at` a place's canopy stands (its mesh hit straight up), INF where it does not cover it.
func canopy_over(canopy: MeshInstance3D, at: Vector3) -> float:
	var local: Vector3 = canopy.global_transform.affine_inverse() * at
	var faces: PackedVector3Array = canopy.mesh.get_faces()
	var lowest: float = INF
	for t: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.segment_intersects_triangle(Vector3(local.x, local.y - 1.0, local.z), Vector3(local.x, local.y + 500.0, local.z),
			faces[t], faces[t + 1], faces[t + 2])
		if hit != null:
			lowest = minf(lowest, (hit as Vector3).y - local.y)
	return lowest

func height_over(view: MapRoomView, at: Vector2) -> float:
	var local: Vector3 = view.ceiling.transform.affine_inverse() * Vector3(at.x, DrawnGround.in_room(view, Vector3(at.x, 0.0, at.y)) - 1.0, at.y)
	var probe: Dictionary = probe_of(view.ceiling.mesh)
	var faces: PackedVector3Array = probe["faces"]
	var lowest: float = INF
	for t: int in probe["buckets"].get(Vector2i(floori(local.x), floori(local.z)), []):
		var y: float = straight_over(faces[t], faces[t + 1], faces[t + 2], local.x, local.z)
		if y >= local.y and y <= 50.0:
			lowest = minf(lowest, y)
	return lowest

func straight_over(a: Vector3, b: Vector3, c: Vector3, x: float, z: float) -> float:
	var area: float = (b.x - a.x) * (c.z - a.z) - (c.x - a.x) * (b.z - a.z)
	if absf(area) < 0.000001:
		return NAN
	var u: float = ((b.x - x) * (c.z - z) - (c.x - x) * (b.z - z)) / area
	var v: float = ((c.x - x) * (a.z - z) - (a.x - x) * (c.z - z)) / area
	var w: float = 1.0 - u - v
	const SEAM: float = -0.00001
	if u < SEAM or v < SEAM or w < SEAM:
		return NAN
	return u * a.y + v * b.y + w * c.y

## The world's height of height_over(): neighbours compare so, whatever their floors (37232, 37233 in Moria: 2 m apart) and ceiling scales.
func world_over(view: MapRoomView, at: Vector2) -> float:
	var over: float = height_over(view, at)
	return INF if over == INF else view.to_global(Vector3(at.x, over * view.ceiling.scale.y, at.y)).y

## Whether a short line in the world crosses any part of a room's ceiling.
func crosses(view: MapRoomView, from: Vector3, to: Vector3) -> bool:
	var into: Transform3D = into_mesh(view)
	var a: Vector3 = into * from
	var b: Vector3 = into * to
	var probe: Dictionary = probe_of(view.ceiling.mesh)
	var faces: PackedVector3Array = probe["faces"]
	var seen: Dictionary = {}
	for x: int in range(floori(minf(a.x, b.x)), floori(maxf(a.x, b.x)) + 1):
		for z: int in range(floori(minf(a.z, b.z)), floori(maxf(a.z, b.z)) + 1):
			for t: int in probe["buckets"].get(Vector2i(x, z), []):
				if seen.has(t):
					continue
				seen[t] = true
				if Geometry3D.segment_intersects_triangle(a, b, faces[t], faces[t + 1], faces[t + 2]) != null:
					return true
	return false

## The thing on a door of furniture that a mesh of a wall group is part of (RoomDoors.hang_furniture_leaf() names it
## "Furniture1" or "Furniture2"), or null for a wall piece.
func furniture_of(piece: Node, group: Node) -> Node:
	var node: Node = piece
	while node != null and node != group:
		if str(node.name).begins_with("Furniture") and node.has_meta("face"):
			return node
		node = node.get_parent()
	return null

## Looks over every room of a window with a ceiling, as the first-person view would see them:
## - joins: points along an opening between two rooms with ceilings, and gaps where the two
##   ceilings stand at different heights with nothing closing the step between them;
## - mouths: points along an opening onto nothing roofed, and hanging where the ceiling ends
##   there with no face over the opening;
## - void: points of a room's floor with nothing overhead, and ways up (shafts) open at the top
##   or no higher than the ceiling round them;
## - floating: wall pieces standing clear of the ground under them, in any room.
## FEAT.18, step 2: round a risen room no slot between a wall's top and the ceiling (the wall goes up to its edge, or the ceiling
## comes down to the wall: a bake's kit wall, FEAT.67 S4c), round the rounds with risen rooms as the game lays the map out (the bake's
## side pieces are laid on that layout; on the map's own cells a side met another room's facts).
func risen_walls(laid: LayoutPipeline.LayoutResult) -> void:
	for centre: String in ["1", "34285", "9232", "747", "37246", "37815", "102655", "9242", "112064"]:
		if not laid.catalogue.rooms.has(centre):
			continue
		var near := MapWindow.new()
		near.radius = 4
		root.add_child(near)
		near.configure(laid.catalogue, laid.overlay, centre)
		near.build_all_pending()
		near.update_boundaries()
		near.roofing.set_ceilings(true)
		# Open neighbours' ceilings on the layout the game draws: listed, not asserted, until FIX.426.
		var found: Dictionary = survey_ceilings(near)
		print("Round %s as laid: gaps %d %s" % [centre, found["gaps"], found["gap_at"]])
		var risen: Dictionary = survey_risen(near, laid.catalogue)
		print("Round %s as laid, risen: %s" % [centre, risen])
		check(int(risen["short"]) == 0, "Round %s every wall reaches its risen ceiling: %s" % [centre, risen["short_at"]])
		near.queue_free()
		await process_frame

## Round the risen rooms of a window (a `ceiling_rise` lifting the ceiling's edge): "rooms" of them, their walled sides
## whose wall reaches the ceiling there ("walls") or stops short of it with nothing closing the slot ("short"), the
## "courses" stacked for it; and of the centre room's hall its "hall_rooms", those whose ceiling reaches the hall's
## crown ("crowned": the ones on the hall's middle line) and those that stand higher or lower than the hall's one
## profile says at their middle ("ridges_apart").
func survey_risen(window: MapWindow, world: MapCatalogue) -> Dictionary:
	var found: Dictionary = {"rooms": 0, "walls": 0, "courses": 0, "short": 0, "short_at": [], "hall_rooms": 0, "crowned": 0, "ridges_apart": 0}
	var centre: MapRoomView = window.views.get(window.current)
	var hall: String = ""
	if centre != null and centre.ceiling != null:
		hall = str((centre.ceiling.get_meta("ceiling_plan") as Dictionary).get("hall_id", ""))
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		for group: Node3D in view.wall_groups:
			for child: Node in group.get_children():
				found["courses"] += int(child.has_meta(RoomSides.RISEN))
		if view.ceiling == null:
			continue
		var plan: Dictionary = view.ceiling.get_meta("ceiling_plan")
		var scale: float = float(plan["scale"])
		if not hall.is_empty() and str(plan.get("hall_id", "")) == hall and drawn_ceiling(view):
			found["hall_rooms"] += 1
			var highest: float = 0.0
			for i: int in range(9):
				for j: int in range(9):
					var over: float = height_over(view, Vector2(-7.6 + 1.9 * i, -7.6 + 1.9 * j))
					if over != INF:
						highest = maxf(highest, over)
			var crown: float = float(plan["edge"]) + float(plan["rise"])
			found["crowned"] += int(highest > crown - 0.6)
			# Its middle in the hall's one profile (a vault's; a cave's dome is rough, and is held to its crown only).
			if str(plan["kind"]) != RoomCeiling.ROCK:
				var said: float = RoomCeiling.vault_height(plan, 0.0)
				var middle: float = height_over(view, Vector2.ZERO)
				found["ridges_apart"] += int(middle != INF and absf(middle - said) > 0.6)
		if float(plan.get("lift", 0.0)) <= 0.0:
			continue
		found["rooms"] += 1
		for side: int in range(4):
			if plan["room_sides"][side] != RoomCeiling.WALL or side >= view.wall_groups.size():
				continue
			# Through the one accessor (ARCH.15): a copy the window does not show is freed, its height kept.
			# Over the floor where the side stands, as the ceiling reads it (RoomCeiling.plan()'s skirts).
			var top: float = RoomSides.side_top(view, side, false)
			top -= GroundHeight.room_lift_at(view.ground_facts.relief, Vector2(RoomCeiling.NORMALS[side].x, RoomCeiling.NORMALS[side].z) * Grid.SIZE * 0.5) if top > 0.0 else 0.0
			var meets: float = float(plan["tops"][side]) * scale
			if top >= meets - 0.1:
				found["walls"] += 1
			elif float(plan["skirts"][side]) < 0.0 or float(plan["skirts"][side]) * scale > top + 0.1:
				found["short"] += 1
				if (found["short_at"] as Array).size() < 4:
					found["short_at"].append("%s side %d: wall %.2f under %.2f" % [id, side, top, meets])
	return found

## Whether `view` draws a ceiling of its own: a room of a vast place under its dark has a ceiling with no mesh, the place's canopy over it
## (RoomCeiling.build(), "envelope_dark"; Kizdin Crafts' round in the Blue Mountains), and what is looked at overhead there is the place's.
func drawn_ceiling(view: MapRoomView) -> bool:
	return view.ceiling != null and view.ceiling.mesh != null

func survey_ceilings(window: MapWindow) -> Dictionary:
	var found: Dictionary = {"rooms": 0, "meshes": 0, "shafts": 0, "joins": 0, "gaps": 0, "gap_at": [], "mouths": 0,
		"hanging": 0, "hanging_at": [], "void": 0, "void_at": [], "floating": 0, "floating_at": []}
	var meshes: Dictionary = {}
	var half: float = Grid.SIZE / 2.0
	# The places' canopies are made in threaded jobs on a frame (PlaceEnvelope.process_frame_work()): have them made and taken up.
	window.place_envelope.process_frame_work()
	window.place_envelope.finish()
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		for group: Node3D in view.wall_groups:
			# The thing that stands on a door of furniture (RoomDoors.hang_furniture_leaf(): "Furniture1", "Furniture2" under
			# the leaf) is one object of several meshes, a statue's body and head over its plinth, a bookcase's boards over
			# its foot: its parts are not wall pieces, and it is the whole of it that stands on the floor. Each part was
			# counted alone, and the statue of A Great Hall's statuary door (34276 south, by The Central Gathering Hall)
			# was four pieces in the air.
			var things: Dictionary = {}
			for child: Node in group.find_children("*", "MeshInstance3D", true, false):
				var piece := child as MeshInstance3D
				if piece.mesh == null:
					continue
				var box: AABB = RoomCeiling.box_in(piece, view)
				var thing: Node = furniture_of(piece, group)
				if thing != null:
					things[thing] = box if not things.has(thing) else (things[thing] as AABB).merge(box)
					continue
				# A course carrying a wall up to a risen ceiling stands on the wall (RoomSides.raise_walls()).
				if piece.has_meta(RoomSides.RISEN):
					continue
				if box.position.y > DrawnGround.in_room(view, box.get_center()) + 0.05:
					found["floating"] += 1
					if (found["floating_at"] as Array).size() < 4:
						found["floating_at"].append("%s %s at %.2f" % [id, group.get_path_to(piece), box.position.y])
			for thing: Node in things:
				var whole: AABB = things[thing]
				if whole.position.y > DrawnGround.in_room(view, whole.get_center()) + 0.05:
					found["floating"] += 1
					if (found["floating_at"] as Array).size() < 4:
						found["floating_at"].append("%s %s at %.2f" % [id, group.get_path_to(thing), whole.position.y])
		if not drawn_ceiling(view):
			continue
		found["rooms"] += 1
		# A room of a vast place whose ceiling is out of sight (RoomCeiling.build(): `envelope_dark`, no mesh of its own): looking up shows
		# the place's one dark, its canopy (PlaceEnvelope, FEAT.29; Gabil Felak 62-68 under "the ceiling is lost in darkness").
		if view.ceiling.has_meta("envelope_dark"):
			var envelope: Dictionary = window.overlay.resolve(window.catalogue, id).get("envelope", {})
			var key: String = "%s@%d" % [envelope.get("place", ""), window.catalogue.layout.storey_of(id)]     # PlaceEnvelope.gather()'s key
			var canopy: MeshInstance3D = window.place_envelope.canopies.get(key, null)
			for i: int in range(5):
				for j: int in range(5):
					var at := Vector2(-7.0 + 3.5 * i, -7.0 + 3.5 * j)
					if canopy == null or canopy_over(canopy, view.to_global(Vector3(at.x, 0.0, at.y))) == INF:
						found["void"] += 1
						if (found["void_at"] as Array).size() < 4:
							found["void_at"].append("%s at %s: %s" % [id, at, "no canopy %s (of %d)" % [key, window.place_envelope.canopies.size()]
								if canopy == null else "its canopy %s not over it" % key])
			continue
		meshes[view.ceiling.mesh] = true
		var plan: Dictionary = view.ceiling.get_meta("ceiling_plan")
		# Over a way up: a shaft, closed at the top, rising clear of the ceiling round it.
		var opening: Rect2 = plan["room_hole"]
		if opening.has_area():
			found["shafts"] += 1
			var over: float = height_over(view, opening.get_center())
			var least: float = float(plan["edge"]) + (0.3 if float(plan["cap"]) < INF else RoomCeiling.SHAFT_RISE * 0.9)
			if over == INF or over < least:
				found["void"] += 1
				if (found["void_at"] as Array).size() < 4:
					found["void_at"].append("%s over its way up: %.2f" % [id, over])
		for i: int in range(5):
			for j: int in range(5):
				var at := Vector2(-7.0 + 3.5 * i, -7.0 + 3.5 * j)
				if height_over(view, at) == INF:
					found["void"] += 1
					if (found["void_at"] as Array).size() < 4:
						found["void_at"].append("%s at %s" % [id, at])
		var coordinate: Vector3i = window.catalogue.coordinate(id)
		for side: int in range(4):
			var state: String = plan["room_sides"][side]
			if state == RoomCeiling.WALL:
				continue
			var normal: Vector3 = RoomCeiling.NORMALS[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			var other: MapRoomView = null
			for candidate: String in window.catalogue.cells.get(coordinate + Grid.OFFSETS[side], []):
				if window.views.has(candidate):
					other = window.views[candidate]
			if state == RoomCeiling.OPEN and (other == null or not drawn_ceiling(other) or int(other.id) < int(id)):
				continue
			for k: int in range(8):
				var along: float = -7.0 + 2.0 * k
				var inside: Vector3 = normal * (half - 0.05) + tangent * along
				# Under a way up the shaft takes the edge, and it is looked at on its own.
				if (plan["room_hole"] as Rect2).grow(0.1).has_point(Vector2(inside.x, inside.z)):
					continue
				var mine: float = world_over(view, Vector2(inside.x, inside.z))
				if mine == INF:
					continue
				# Through the room's drawn frame: the game's layout stretches a room over its rectangle (9308 in Goblin-town: half a cell deep).
				var edge: Vector3 = view.to_global(normal * half + tangent * along)
				var out: Vector3 = (view.global_basis * normal).normalized()
				if state == RoomCeiling.MOUTH:
					found["mouths"] += 1
					var level: float = mine + 0.2
					var outside := Vector3(edge.x, level, edge.z) + out * 0.4
					if not crosses(view, outside, Vector3(edge.x, level, edge.z) - out * 0.02):
						found["hanging"] += 1
						if (found["hanging_at"] as Array).size() < 4:
							found["hanging_at"].append("%s side %d at %.1f" % [id, side, along])
					continue
				var beyond: Vector3 = other.to_local(edge + out * 0.05)
				var theirs: float = world_over(other, Vector2(beyond.x, beyond.z))
				if theirs == INF:
					continue
				found["joins"] += 1
				if absf(mine - theirs) <= 0.06:
					continue
				var level: float = (mine + theirs) / 2.0
				var from := Vector3(edge.x, level, edge.z) - out * 0.3
				var to := Vector3(edge.x, level, edge.z) + out * 0.3
				if not crosses(view, from, to) and not crosses(other, from, to):
					found["gaps"] += 1
					if (found["gap_at"] as Array).size() < 4:
						found["gap_at"].append("%s|%s side %d at %.1f: %.2f against %.2f" % [id, other.id, side, along, mine, theirs])
	found["meshes"] = meshes.size()
	return found
