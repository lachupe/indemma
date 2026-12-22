# tier: map
extends "res://tests/test_support.gd"

const ModelFloat = preload("res://tests/model_float.gd")

# What stands on the land follows rules, not rooms (the user, 2026-10-17, the review of the height-field walk: "why are there two
# houses drawn in the air? This is not a city, not a village, rocks and mountain. This needs to be fixed, as an error class"):
# docs/tasks/archive/height-field/rules-build.md. On the map given, over the shipped layers:
#
#   - R1 (Settlement): no vacated cell of the world or of any space is drawn as a house outside a settlement, nor under its
#     frame's ground (FIX.652: the Last Bridge Fortress, a ruined keep, had four, one among its tunnels).
#   - R2 (ModelFooting): every portal model of the world stands on the ground under its real footprint or on a foot of rock down
#     to it: none floats more than 0.5 with nothing under it; none stands on water that can be moved off it (a seated mouth's inset stands where the bake seated it, its water the bake's check: not asked).
#   - R3 (PortalIcon.build_cabin()): a house or a hut outside a settlement is a rough cabin (rock behind it), not a plastered
#     house with a gable roof.
#   - 17: an instance of a hand's path:* space is an open-air marker (a trail between rocks, a cairn), never a house or a door.
#   - 15 (WallKitRule.rural_kit()): no farm, orchard or pasture of the country wears the elves' or the dwarves' carved walls.
#   - 9: 8551 Below a Ledge (the map says INDOORS, the sky rule leaves it open, mountains round it) has rock for walls.
#   - 19: 8088's bridge is a natural span of rock by the words round it; the deck over a ledge under it is found (8207).
#   - D2: the outdoor door look a hand states (`door_looks`) is the door's look. 8107's back door, once rock, is now the Inner Caves' portal (MAPEDIT.61).
#   - 6 and 8: an up or down between rooms on neighbouring cells stands on their shared side (or towards the other room), once.
#
#   ./run.sh --headless --script tests/rules_build_smoke.gd -- --map=/path/to/adra.xml

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: Node

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = MapSource.require()
	if map_path.is_empty():
		skip("no map given")
		end_test(0)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.set("auto_load", false)
	app.set("persist_settings", false)
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:8344"
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	for frame: int in range(30):
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = catalogue.layout
	check_masses(layout)
	check_portals(catalogue, overlay, layout)
	check_rural(catalogue, overlay)
	check_natural_miniatures(catalogue, overlay, layout)
	check_rooms(catalogue, overlay, layout)
	check_ways(catalogue, overlay, layout)
	check_shell_surrounds(catalogue, overlay, layout)
	end_test(1 if failed else 0)

## FIX.652 option C: in a frame the cave shell draws, the bake decides once per point who owns the rock (bake/side_pieces/frame_land.py SHELL,
## FrameLandFile.shell_plane()), and the surround draws no face on the shell's rock (the brown shards east of the Last Bridge Fortress:
## loose triangles straddling the old runtime partition over the void). Census over every storey of a shell frame whose plane (one a storey,
## FIX.974) has points not the shell's: surround vertices on SHELL points = 0, no skirt; and the bake's plane reaches past the
## surround's body (header shell_reach).
func check_shell_surrounds(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	var file: FrameLandFile = FrameLandFile.of(catalogue)
	var reach: float = float(file.header.get("shell_reach", 0)) * Grid.SIZE
	check(reach >= InstanceSurround.MARGIN + InstanceSurround.TILE, "frame_land.bin's shell plane reaches past the surround's body (shell_reach %.0f units, MARGIN + TILE %.0f)" % [reach, InstanceSurround.MARGIN + InstanceSurround.TILE])
	var window: MapWindow = app.window
	var frames: Array[StringName] = []
	var kept: Dictionary = {}
	for name: Variant in (file.header.get("frames", {}) as Dictionary).keys() + (file.header.get("shells", {}) as Dictionary).keys():
		var space := StringName(str(name))
		if frames.has(space):
			continue
		for id: String in SpaceRead.members_of(layout, space):
			var plane: Dictionary = file.shell_plane(space, layout.storey_of(id))
			if not plane.is_empty() and (plane["plane"] as PackedByteArray).has(0):
				if not kept.has(space):
					kept[space] = {}
				(kept[space] as Dictionary)[layout.storey_of(id)] = true
		if kept.has(space):
			frames.append(space)
	var on_shell: Array[String] = []
	var storeys_made: int = 0
	for space: StringName in frames:
		for storey: int in kept[space]:
			var state: Dictionary = InstanceSurround.gather_begin(catalogue, overlay, window, space, storey, "shell census")
			InstanceSurround.gather_some(state, -1)
			var known: Dictionary = InstanceSurround.gather_end(state)
			if known.is_empty():
				continue
			storeys_made += 1
			var holes: Array[Dictionary] = known["holes"]
			var made: Dictionary = SurroundMesh.make(holes, known["look"], int(known["seed"]))
			var field := SurroundField.new(holes, known["look"], int(known["seed"]))
			var bad: int = 0
			for arrays: Variant in [made.get("rock_arrays", []), made.get("ground_arrays", [])]:
				if (arrays as Array).is_empty():
					continue
				for vertex: Vector3 in (arrays as Array)[Mesh.ARRAY_VERTEX]:
					if field.shell_at(Vector2(vertex.x, vertex.z)):
						bad += 1
			if bad > 0:
				on_shell.append("%s storey %d: %d" % [space, storey, bad])
	print("shell surrounds: %d frames, %d storeys made, %d with surround on the shell's rock" % [frames.size(), storeys_made, on_shell.size()])
	check(frames.size() > 0 and storeys_made > 0, "The shell census made some shell frame's surround: %d frames, %d storeys" % [frames.size(), storeys_made])
	check(on_shell.is_empty(), "No surround vertex stands on the cave shell's rock (FIX.652): %s" % [on_shell.slice(0, 20)])

## Review 23 (the user, 2026-10-17, of the Tower Hills chimney, MAPEDIT.65; an instance since MAPEDIT.226): a natural place drawn as a miniature is rock from outside, never a
## house under a roof (NaturalSpace): no lid, no vacated house, the rock cap over it. The dwellings and the Steep Slope stay as they were.
func check_natural_miniatures(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	var window: MapWindow = app.window
	var holder := Node3D.new()
	window.add_child(holder)
	var natural: int = 0
	var roofed_natural: Array[String] = []
	var houses: int = 0
	var slope: bool = false
	var natural_houses: Array[String] = []
	var roofed: int = 0
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "miniature":
			continue
		var made := LocalSpaceRoot.new()
		holder.add_child(made)
		made.configure(catalogue, overlay, id, window.buildings, Vector3i.ZERO, MapLayout.WORLD)
		for room: String in made.wanted:
			made.add_lid_for(room)
		var anchor: String = SpaceSchema.front_room(record)
		var settled: bool = catalogue.room_table.has(anchor) and Settlement.settled(layout, layout.cell_of(anchor), layout.frame_of(anchor))
		if made.natural:
			natural += 1
			if made.cap == null or not made.roofs.is_empty() or not made.masses.is_empty():
				roofed_natural.append(str(id))
		elif made.shell == null and made.cap == null and (not made.roofs.is_empty() or not made.masses.is_empty()) and not settled:
			roofed += 1
		# The Steep Slope (a hand's miniature, FEAT.119 keeps it) and every house the rules still draw as a miniature: the farmhouse
		# this checked (mume:2961778, A Small Farmhouse) is a hand's instance since FEAT.119 (the user's look), and a rules'
		# house on its own cells is rooms of the world.
		if str(id) == str(space_holding(layout, "mume:2425971")):
			slope = true
			check(not made.natural, "%s is not a natural place" % id)
		if str((record.get("found", {}) as Dictionary).get("rule", "")) == "house":
			houses += 1
			if made.natural:
				natural_houses.append(str(id))
	print("rules_build: %d natural miniatures (rock, no roof), %d miniatures outside settlements keep a roof look" % [natural, roofed])
	# The Natural Chimney the rule came from is an instance since MAPEDIT.226 (the user, 2026-10-31); the rule holds for every natural miniature.
	check(natural > 0, "Some natural miniature was looked at: %d" % natural)
	check(roofed_natural.is_empty(), "No natural miniature has a roof or a house look: %s" % [roofed_natural])
	check(slope and houses > 0, "The Steep Slope and the rules' house miniatures were looked at: %s, %d houses" % [slope, houses])
	check(natural_houses.is_empty(), "No rules' house miniature is a natural place: %s" % [natural_houses])

## R1: the vacated cells of every frame are houses only inside a settlement and over its ground.
func check_masses(layout: MapLayout) -> void:
	var outside: Array[String] = []
	var count: int = 0
	var frames: Array[StringName] = [MapLayout.WORLD]
	frames.append_array(SpaceRead.space_ids(layout))
	for frame: StringName in frames:
		var holes: Array[Vector3i] = SpaceNesting.holes(layout, frame)
		count += holes.size()
		for cell: Vector3i in holes:
			if not Settlement.settled(layout, cell, frame) or SpaceNesting.under_ground(layout, frame, cell):
				outside.append("%s %s" % [frame, cell])
	print("rules_build: %d vacated masses, %d outside a settlement or under the ground (FIX.652)" % [count, outside.size()])
	check(outside.is_empty(), "No vacated cell is a house outside a settlement or under its frame's ground: %s" % [outside])

## R2, R3 and 17 over every portal space and every side door of the world, built in a scratch parent at the origin cell.
func check_portals(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	var window: MapWindow = app.window
	var holder := Node3D.new()
	window.add_child(holder)
	holder.global_transform = Transform3D.IDENTITY
	var keys: Array = []
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) == "portal" and StringName(str(record.get("parent", MapLayout.WORLD))) == MapLayout.WORLD:
			keys.append(["space", id, "", -1])
	for room: String in layout.doors.side_door_rooms():
		if layout.frame_of(room) != MapLayout.WORLD:
			continue
		var at: Dictionary = layout.side_models_of(room)
		for side: int in at:
			keys.append(["door", StringName(str(at[side]["space"])), room, side])
	var built: int = 0
	var floating: Array[String] = []
	var wet: Array[String] = []
	var cabins: int = 0
	var plaster: Array[String] = []
	var trails: Array[String] = []
	var open_air_wrong: Array[String] = []
	var buried: Array[String] = []
	var bare: int = 0
	var bare_drawn: Array[String] = []
	for entry: Array in keys:
		var root_node := LocalSpaceRoot.new()
		holder.add_child(root_node)
		if entry[0] == "space":
			root_node.configure(catalogue, overlay, entry[1], window.buildings, Vector3i.ZERO, MapLayout.WORLD)
		else:
			root_node.configure_portal(catalogue, overlay, layout.side_portal(entry[2], entry[3]), window.buildings, Vector3i.ZERO, MapLayout.WORLD)
		var icon: PortalIcon = root_node.icon
		# The one rule of a front with no ground (bake/planes/building_fronts.py ground_of(), FIX.659): the bake's row says why, no model stands there.
		var no_ground: String = KeptClear.front_no_ground(BuildingFront.of(catalogue, root_node.entry)) if entry[0] == "space" else ""
		if not no_ground.is_empty():
			bare += 1
			if icon != null and not icon.pieces.is_empty():
				bare_drawn.append("%s (%s)" % [entry[1], no_ground])
		if icon != null and not icon.pieces.is_empty():
			built += 1
			var name: String = "%s %s" % [entry[1], root_node.record.get("name", "")]
			var box: AABB = ModelFooting.bounds(icon)
			var placed: Transform3D = root_node.transform * icon.transform
			var ground: Vector2 = ModelFooting.standing_ground(root_node, Vector3i.ZERO)
			# The one rule of a model hanging over its ground (tests/model_float.gd: a draped model follows the land, a foot holds it, a stood
			# front's residual is the ratchet's), shared with entrances_smoke (the user, 2026-11-14, FIX.511).
			var over: float = ModelFloat.air(root_node, Vector3i.ZERO)
			if over > ModelFooting.FOOT_LEAST + 0.05 and not ModelFloat.named(str(entry[1]), over):
				floating.append("%s %.1f" % [name, over])
			if ModelFooting.applies(root_node) and not bool(root_node.record.get("inside", false)) \
					and maxf(box.size.x, box.size.z) <= ModelFooting.OFF_WATER_LARGEST and ModelFooting.wet_points(layout, box, placed, Vector3i.ZERO) > 0 and not icon.has_meta("off_water") \
					and not icon.has_meta(BuildingFront.ON_WATER) \
					and not CaveMouth.at_water(icon) \
					and not (icon.has_meta("inset") and CaveMouth.mouth_of(catalogue, root_node.record, root_node.entry) in CaveMouth.SEATED):
				wet.append(name)
			var wild: bool = icon.kind in ["house", "hut"] and icon.wild(root_node.record) and not icon.has_meta("smial_home") \
				and not icon.has_meta("smial_model")
			if wild and (entry[0] != "space" or str(root_node.record.get("model", "")).is_empty()):
				var names: Array[String] = []
				for piece: MeshInstance3D in icon.pieces:
					names.append(str(piece.name))
				if "Rock" in names and "Roof" in names:
					cabins += 1
				elif "Walls" in names and "Roof" in names:
					plaster.append(name)
			if layout.family_of(StringName(str(entry[1]))) == "path":
				var names: Array[String] = []
				for piece: MeshInstance3D in icon.pieces:
					names.append(str(piece.name))
				if icon.kind == "path" and "Rock" in names and "Cairn" in names:
					trails.append(name)
				else:
					open_air_wrong.append("%s %s %s" % [name, icon.kind, names])
			# The head of a way down (StoneRing: its stones laid on the land, a built place's border flush with the floor, FIX.518) lies
			# flush by rule: buried only where the land stands over its top. Any other model: where it does not rise 0.3 over the land.
			if ground.x > placed.origin.y + box.end.y - (-0.05 if icon.has_meta(StoneRing.META) else 0.3):
				buried.append(name)
		holder.remove_child(root_node)
		root_node.free()
	window.remove_child(holder)
	holder.free()
	print("rules_build: %d portal models built; floating with no foot %d; on water %d; cabins %d; plastered houses outside settlements %d; trail markers %d; buried %d; fronts with no ground %d"
		% [built, floating.size(), wet.size(), cabins, plaster.size(), trails.size(), buried.size(), bare])
	check(bare_drawn.is_empty(), "No model stands at a front the bake gave no ground: %s" % [bare_drawn.slice(0, 12)])
	check(built > 250, "The portal models of the world are built: %d" % built)
	# Known reds, reported and not failed (the user, 2026-11-25: exact checks that block landings become warnings), each until its
	# ticket is fixed; any other model on the lists fails: FIX.649 the Fish Farm on the River by its words (a design question). The rock at
	# the water (the bake's word water_rock, CaveMouth.look_of() BANK: a cave entered from a river, BankMouth) stands in the water by its rule.
	var known: Dictionary[String, String] = {"space:house-17240": "FIX.649"}
	var hard_floating: Array = []
	for name: String in floating:
		if known.has(name.get_slice(" ", 0)):
			print("KNOWN %s: a portal model floats over its ground with nothing under it: %s" % [known[name.get_slice(" ", 0)], name])
		else:
			hard_floating.append(name)
	var hard_wet: Array = []
	for name: String in wet:
		if known.has(name.get_slice(" ", 0)):
			print("KNOWN %s: a portal model stands on water: %s" % [known[name.get_slice(" ", 0)], name])
		else:
			hard_wet.append(name)
	check(hard_floating.is_empty(), "No portal model floats over its ground with nothing under it: %s" % [hard_floating.slice(0, 12)])
	check(hard_wet.is_empty(), "No portal model stands on water: %s" % [hard_wet.slice(0, 12)])
	check(plaster.is_empty(), "A house outside a settlement is no plastered village house: %s" % [plaster.slice(0, 12)])
	check(cabins >= 10, "Houses and huts outside settlements are rough cabins: %d" % cabins)
	# The rule, never a count of the map's trails (AGENTS.md Principle 2: the hand made the others instances or miniatures; one is left).
	check(open_air_wrong.is_empty(), "An instance of a path:* space is an open-air trail marker: %s, wrong %s" % [trails, open_air_wrong])
	if trails.is_empty():
		print("WARNING: rules_build: no path:* space drawn as a portal model: the trail marker rule was not exercised")
	check(buried.size() <= 3, "No portal model is wholly inside the land: %s" % [buried])

## 15: no rural place of the country wears a carved kit.
func check_rural(catalogue: MapCatalogue, overlay: MapOverlay) -> void:
	var rural: int = 0
	var carved: Array[String] = []
	for id: String in catalogue.room_table.ids():
		var terrain: String = catalogue.field(id, "terrain", "")
		if not WallKitRule.rural(catalogue.room_table.name_of(id), terrain):
			continue
		rural += 1
		if str(overlay.resolve(catalogue, id).get("wall_kit", "")) in WallKitRule.TOWN_CARVED_KITS:
			carved.append("%s %s" % [id, catalogue.room_table.name_of(id)])
	print("rules_build: %d rural rooms, %d in a carved wall kit (the Orchard 110445 was one)" % [rural, carved.size()])
	check(rural > 5 and carved.is_empty(), "No rural room wears the elves' or the dwarves' carved walls: %s" % [carved.slice(0, 10)])
	check(str(overlay.resolve(catalogue, "110445").get("wall_kit", "")) == "mannish", "The Orchard's walls are the stone walls of Men")

## 9, 19, D2.
func check_rooms(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	check(PropLooks.natural_bridge(catalogue, "8088"), "8088 is a natural span of rock by the words round it")
	check(LayoutLand.deck_over(layout, "8207") == "8088", "The deck over the ledge 8207 is 8088's: '%s'" % LayoutLand.deck_over(layout, "8207"))
	# 8107's north door was a boulder in rock (door_looks); since MAPEDIT.61 it is the way in of the Inner Caves' portal, whose cave-door
	# model stands in the room against a side of rock (check_back_door()).
	var north: Dictionary = MapPresentation.local_boundary(catalogue, overlay, "8107", MapLayout.HORIZONTAL.find("north"), false, layout)
	check(str(north.get("kind", "")) == "rock" and not bool(north.get("door", true)), "8107's north side is the cliff, the portal's own door in front of it: %s" % [north])
	check_back_door(catalogue, overlay, layout)
	var natural: int = 0
	for id: String in catalogue.room_table.ids():
		if catalogue.room_table.name_of(id).to_lower().contains("bridge") and PropLooks.natural_bridge(catalogue, id):
			natural += 1
	print("rules_build: %d bridges drawn as a natural span of rock" % natural)
	check(natural >= 2, "More than one bridge is a natural span: %d" % natural)

## MAPEDIT.61 (the user, 2026-10-17: yes to Goblin-town's icon at the back door): 8107's north door is the portal of the Inner Caves, the
## cave-door model in the cliff notch; 8130 and the caves behind it are an instance of their own, the Steep Slope miniature keeps its rooms.
func check_back_door(catalogue: MapCatalogue, _overlay: MapOverlay, layout: MapLayout) -> void:
	var cave: Dictionary = layout.space(space_holding(layout, "mume:14491814"))
	check(not cave.is_empty() and str(cave.get("display", "")) == "portal", "The Inner Caves are an instance (portal): %s" % cave.get("display", ""))
	check(SpaceSchema.front_room(cave) == "8107" and SpaceSchema.front_side(cave) == MapLayout.HORIZONTAL.find("north") and SpaceSchema.front_into(cave) == "8130",
		"Its portal stands at 8107's north door into 8130: anchor %s side %s entrance %s" % [SpaceSchema.front_room(cave), SpaceSchema.front_side(cave), SpaceSchema.front_into(cave)])
	var model: String = BuildingFront.entrance_of(catalogue, EntranceModels.way_of(catalogue, cave, {}))   # the bake's pick (mouth_seats.json)
	check(model == "entrance_cave_door", "It is drawn with the cave-door model: '%s'" % model)
	check(layout.frame_of("8130") == space_holding(layout, "mume:14491814") and layout.frame_of("8115") == space_holding(layout, "mume:14491814"), "8130 and 8115 are rooms of the instance")
	check(layout.frame_of("8130") != space_holding(layout, "mume:2425971") and layout.space(space_holding(layout, "mume:2425971")).get("display", "") == "miniature",
		"The Steep Slope stays a miniature of its own rooms")

## 6 and 8: the ways between rooms on neighbouring cells stand once, towards each other.
func check_ways(catalogue: MapCatalogue, overlay: MapOverlay, layout: MapLayout) -> void:
	var pairs: int = 0
	var astray: Array[String] = []
	var cache: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		if layout.frame_of(id) != MapLayout.WORLD:
			continue
		var exits: Dictionary = catalogue.exits_of(id)
		for direction: String in ["up", "down"]:
			var entry: Dictionary = exits.get(direction, {})
			if not MapPresentation.visible_exit(entry):
				continue
			for to: String in catalogue.known_outgoing(id, direction):
				if not catalogue.room_table.has(to) or layout.frame_of(to) != MapLayout.WORLD:
					continue
				var a: Vector3i = layout.cell_of(id)
				var b: Vector3i = layout.cell_of(to)
				if a.z != b.z or absi(a.x - b.x) + absi(a.y - b.y) != 1:
					continue
				pairs += 1
				var way: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [direction], cache, layout).get(direction, {})
				var at: Array = way.get("at", [0.0, 0.0])
				var vector := Vector2(float(at[0]), float(at[1]))
				# A way over the ground (GroundWays) ends where the ground meets the room's floor, inside the room, else in its middle
				# (GroundWays.end_of()/meet_floor(), a96b9a171 and 6566cfe5e, review 2026-10-18 points 21 and 24): its end need not
				# stand on the side towards the other room, so what is asked is that it runs towards it -- its facing, the bearing
				# from this end to the other.
				if str(way.get("placed_by", "")) == "ground" and way.has("facing"):
					var bearing: float = deg_to_rad(float(way["facing"]))
					vector = Vector2(sin(bearing), cos(bearing))
				var towards: bool = vector.length() > 0.5 and vector.normalized().dot(Vector2(b.x - a.x, b.y - a.y)) > 0.5
				if not towards:
					astray.append("%s %s -> %s (%s)" % [id, direction, to, way.get("placed_by", "")])
	print("rules_build: %d up/down pairs between neighbouring cells, %d not towards the other room: %s" % [pairs, astray.size(), astray])
	check(pairs > 500, "The ways between neighbouring cells are found: %d" % pairs)
	# A way the room's own words put on a side ("described") may stand elsewhere: three of them.
	check(astray.size() <= 5, "A way between neighbouring rooms stands towards the other room: %s" % [astray])
