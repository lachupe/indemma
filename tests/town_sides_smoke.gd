# tier: map timeout=1500
extends "res://tests/test_support.gd"


const MapSource = preload("res://tests/map_source.gd")
const TownEdges = preload("res://tests/town_edges.gd")
const STATED_OPEN_ROOM: String = "mume:1184793"
const RoofFit = preload("res://tests/roof_fit.gd")
var feet: Dictionary = {}
const WallStretch = preload("res://tests/wall_stretch.gd")
const CHASM_HEAD: String = "60219"
const CHASM_FOOT: String = "60220"
const LIFTED_BY_OTHERS: Dictionary = {}
const WEST: int = 0
const NORTH: int = 1
const EAST: int = 2
const SOUTH: int = 3

var app: Node
var failed: bool = false
var lap_started: int = Time.get_ticks_msec()

func _initialize() -> void: call_deferred("run")

func lap(what: String) -> void:
	var now: int = Time.get_ticks_msec()
	print("town sides: %s: %.1f s" % [what, (now - lap_started) / 1000.0])
	lap_started = now

func check_opening_rule() -> void:
	var doorway: Array[Vector2] = [Vector2(-8, -2), Vector2(2, 8)]
	check(covers(doorway, -8, -4) and covers(doorway, 4, 8) and uncovered(doorway) == [Vector2(-2, 2)],
		"two walls reach the corners and leave one doorway")
	doorway.pop_back()
	check(not covers(doorway, 4, 8) and uncovered(doorway) == [Vector2(-2, 8)], "a wall missing beyond a door leaves its corner open")

func run() -> void:
	check_opening_rule()
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	var map: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	DiscoveryPolicy.of(map).configure(map, {}, false)
	lap("the map load")

	if map.room_table.has("1679") and map.room_table.has("1636"):
		var square: Dictionary = MapPresentation.boundary(map, overlay, "1679", EAST)
		check("1636" in map.layout.beside("1679", EAST) and not MapPresentation.stray_way(map, overlay, "1679", EAST,
			map.layout.beside("1679", EAST)), "Starlight Square's way east meets Starlight Garden, no stray way")
		check(bool(square["opening"]), "From the square the side east is the way into the garden (%s)" % square)
	if map.room_table.has("1697") and map.room_table.has("1636"):
		var library: Dictionary = MapPresentation.boundary(map, overlay, "1697", WEST)
		check("1636" in map.layout.beside("1697", WEST), "The garden stands west of the library, in its cell")
		check(str(library["kind"]) == "stone" and not bool(library["opening"]), "From the library the side is a wall (%s)" % library)
		await show("1697")
		var shown: String = shown_style("1697", WEST, "1636", EAST)
		check(shown == "stone", "The copy the window shows of the library's west side is stone (%s)" % shown)

	if map.room_table.has("102568"):
		check(not MapPresentation.named_opening(map, "102568", WEST).is_empty(), "102568's words name an opening west")
		check(MapPresentation.named_opening(map, "102568", EAST).is_empty(), "...and none east")
	for case: Array in [["3902", WEST, true], ["117677", WEST, true], ["117676", NORTH, true]]:
		var id: String = case[0]
		if not map.room_table.has(id):
			continue
		var side: int = case[1]
		var door: bool = case[2]
		var label: String = "%s %s (%s) %s" % [id, map.room_table.name_of(id), "door" if door else "named opening", Grid.SIDES[side]]
		var told: Dictionary = MapPresentation.boundary(map, overlay, id, side)
		var kind: String = "fence" if door and Settlements.palisade_gate(map, overlay, id, side) > 0 else "stone"
		check(str(told["kind"]) == kind and bool(told["opening"]) and bool(told["door"]) == door
			and (door or bool(told.get("named", false))), "%s is a wall with an opening (%s)" % [label, told])
		await show(id)
		var view: MapRoomView = app.window.view_of(id)
		if view == null:
			check(false, "%s is built" % label)
			continue
		check(not view.wide_sides[side], "%s is not open across half the side" % label)
		var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
		check(not RoomSides.lone_door(view, side, true, door, view.boundary_styles[side], bool(step.get("face", false))),
			"%s is no free door in a short piece of wall" % label)
		if SidePieces.drawer_of(map, id, side) == "bake":
			print("%s: the bake's side, its wall and doorway held by side_one_drawer_smoke" % label)
			continue
		var copy: Array = app.window.shown_copy(id, side)
		var cover: Array[Vector2] = wall_cover(copy[0], copy[1])
		var gap: float = 0.0
		for span: Vector2 in uncovered(cover):
			gap += span.y - span.x
		check(covers(cover, -8.0, -4.0) and covers(cover, 4.0, 8.0) and gap <= 4.5,
			"%s: wall from both corners up to the opening, the opening %.1f wide (built %s)" % [label, gap, cover])
	if map.room_table.has("1697"):
		await show("1697")
	lap("the Grey Havens' library and lighthouse, the doors and named openings")

	var open_sides: Array[String] = []
	var pairs: int = 0
	var unmapped: int = 0
	var seen: Dictionary = {}
	var stated: Array[String] = []
	var stated_elsewhere: Array[String] = []
	var modelled: Array[String] = []
	var by_rule: Dictionary = {}
	var layout: MapLayout = map.layout
	var stated_open_space: StringName = space_holding(layout, STATED_OPEN_ROOM)
	for id: String in map.room_table.ids():
		for side: int in range(4):
			var mine: Dictionary = map.exits_of(id).get(Grid.SIDES[side], {})
			for other: String in layout.beside(id, side):
				var key: String = "%d|%d|%d" % [mini(int(id), int(other)), maxi(int(id), int(other)), side % 2]
				if seen.has(key):
					continue
				seen[key] = true
				var back: int = (side + 2) % 4
				var theirs: Dictionary = map.exits_of(other).get(Grid.SIDES[back], {})
				if (MapPresentation.visible_exit(mine) and other in map.known_outgoing(id, Grid.SIDES[side])) \
						or (MapPresentation.visible_exit(theirs) and id in map.known_outgoing(other, Grid.SIDES[back])):
					continue
				if not (TownEdges.walled(app, id) or TownEdges.walled(app, other)):
					continue
				if (MapPresentation.visible_exit(mine) and map.known_outgoing(id, Grid.SIDES[side]).is_empty()) \
						or (MapPresentation.visible_exit(theirs) and map.known_outgoing(other, Grid.SIDES[back]).is_empty()):
					unmapped += 1
					continue
				pairs += 1
				var copy: Dictionary = side_copy(layout, overlay, id, side, other) if owns(layout, id, other) \
					else side_copy(layout, overlay, other, back, id)
				if str(copy["kind"]) == "none" and not bool(copy["door"]) and not bool(copy.get("sea", false)):
					if TownEdges.hand_model_open(app, id, side) or TownEdges.hand_model_open(app, other, back):
						modelled.append("%s %s %s" % [id, Grid.SIDES[side], other])
						continue
					if stated_open(overlay, id, side) and stated_open(overlay, other, back):
						stated.append("%s %s %s" % [id, Grid.SIDES[side], other])
						if layout.frame_of(id) != stated_open_space or layout.frame_of(other) != stated_open_space:
							stated_elsewhere.append("%s %s %s" % [id, Grid.SIDES[side], other])
						continue
					var why: String = TownEdges.open_by_rule(app, id, side, [other])
					if not why.is_empty():
						by_rule[why] = int(by_rule.get(why, 0)) + 1
						continue
					open_sides.append("%s %s %s" % [id, Grid.SIDES[side], other])
	print("Town sides between rooms with no way into each other: %d, shown open: %d %s; left out for a way nobody mapped: %d"
		% [pairs, open_sides.size(), open_sides.slice(0, 20), unmapped])
	print("Sides a hand stated open from both rooms: %d %s" % [stated.size(), stated])
	print("Sides a hand stated open round a house model it draws the room as: %d %s" % [modelled.size(), modelled])
	print("Sides open by a rule that says why: %s" % by_rule)
	check(open_sides.is_empty(), "No such side is shown open (%d of %d)" % [open_sides.size(), pairs])
	lap("the map-wide sides")
	check(stated_elsewhere.is_empty(), "A hand opened such a side from both rooms only in the chasm of Unqalome (%s): %s" % [stated_open_space, stated_elsewhere])

	var lids: Dictionary = {}
	var tall: Dictionary = {}
	var edges: Dictionary = await TownEdges.count(self, app, measure_lids.bind(lids, tall))
	for line: String in edges["lines"]:
		print(line)
	lap("the towns built")
	check((edges["unsettled"] as Array).is_empty(), "Every town's window was built whole within two minutes (not round %s)" % [edges["unsettled"]])
	var unbuilt: PackedStringArray = []
	for label: String in edges["towns"]:
		if int(edges["towns"][label]["built"]) != int(edges["towns"][label]["rooms"]):
			unbuilt.append("%s: %d of %d" % [label, edges["towns"][label]["built"], edges["towns"][label]["rooms"]])
	check(unbuilt.is_empty(), "Every room of every town was built and read: %s" % [unbuilt])
	lid_checks(lids)
	for id: String in [CHASM_HEAD, CHASM_FOOT]:
		if map.room_table.has(id):
			await show(id)
			await measure_lids({}, tall)
			check(app.window.view_of(id) != null and bool((app.window.view_of(id).side_steps[SOUTH if id == CHASM_HEAD else NORTH] as Dictionary).get("face", false)),
				"%s is built with a face on its side to the other chasm room" % id)
	var stretched: Array = tall.keys()
	stretched.sort()
	print("Walls standing in a face with a piece drawn out past %.1f times its height: %d %s" % [RoomSides.FACE_STRETCH_MOST, stretched.size(), stretched])
	check(stretched.is_empty(), "No wall in a face is stretched past the limit (%d are): %s" % [stretched.size(), stretched.slice(0, 10)])
	var drawn_out: Array = feet.keys()
	drawn_out.sort()
	print("Walls with a piece drawn out past %.1f times its height down to lower ground: %d %s" % [RoomSides.FACE_STRETCH_MOST, drawn_out.size(), drawn_out.slice(0, 20)])
	check(drawn_out.is_empty(), "No wall's foot is stretched past the limit (%d are): %s" % [drawn_out.size(), drawn_out.slice(0, 10)])
	party_walls()
	await town_edge_checks()
	check((edges["towns"] as Dictionary).size() == TownEdges.clusters(map, overlay).size(), "each town cluster has its own report")
	check(TownEdges.corridors_read(), "The side stage's corridors are read, the ways walked through a side (side_ways.json.gz; NEEDS BAKE before FIX.833 d)")
	check(int(edges["total"]) == 0, "No town leaves a side with no way out open (%d)" % int(edges["total"]))
	check((edges["lone"] as Array).is_empty(), "No town room's door is a free door with its side open either side (%s)" % [edges["lone"]])
	end_test(1 if failed else 0)

func measure_lids(into: Dictionary, tall: Dictionary) -> void:
	await await_frames_until(func() -> bool: return app.window.settled(), 30.0)
	for id: String in app.window.views:
		for line: String in WallStretch.tall_sides(app.window.views[id]):
			tall[line] = true
		for line: String in WallStretch.tall_sides(app.window.views[id], false):
			feet[line] = true
	for one: Dictionary in RoofFit.measure(app.window, app.catalogue):
		var key: String = "%s|%s" % [one["space"], one["key"]]
		if not into.has(key):
			into[key] = one

func town_edge_checks() -> void:
	var map: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = map.layout
	var hedged: int = 0
	var walled: Array[String] = []
	for id: String in map.room_table.ids():
		if not map.drawn(id) or map.field(id, "area", "") != "Bree" or map.field(id, "terrain", "") != "CITY" \
				or MapPresentation.is_indoor(map, overlay, id):
			continue
		for side: int in range(4):
			if not MapPresentation.outer_side(map, overlay, id, side, layout):
				continue
			var told: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if bool(told["opening"]):
				continue
			if str(told["kind"]) == "hedge":
				hedged += 1
			else:
				walled.append("%s %s %s" % [id, Grid.SIDES[side], told["kind"]])
	print("Bree's outer street sides with no way out: %d a hedge, %d something else %s" % [hedged, walled.size(), walled])
	if map.room_table.has("117094"):
		check(overlay.town_edge(map, "117094") == "hedge", "The area Bree states its edge a hedge (%s)" % overlay.town_edge(map, "117094"))
	check(walled.is_empty(), "Bree's outer street sides are its hedge (%d, others %s)" % [hedged, walled])
	if map.room_table.has("117094"):
		check(str(MapPresentation.boundary(map, overlay, "117094", WEST)["kind"]) == "fence" and bool(MapPresentation.boundary(map, overlay, "117094", WEST)["door"]),
			"The West Gate's side is the timber wall with its gate")
		check(MaterialRule.wall_look(overlay.resolve(map, "117094").get("materials")) == MaterialRule.TIMBER,
			"The West Gate's wall is of timber, by its reading (%s)" % [overlay.resolve(map, "117094").get("materials")])
	if map.room_table.has("120219"):
		check(str(MapPresentation.boundary(map, overlay, "120219", EAST)["kind"]) == "stone" and bool(MapPresentation.boundary(map, overlay, "120219", EAST)["door"])
			and MaterialRule.wall_look(overlay.resolve(map, "120219").get("materials")).is_empty(), "The East Gate's side is a stone wall with its gate")
	if map.room_table.has("117094") and map.room_table.has("117095"):
		check(MapPresentation.leaf_name(map, overlay, "117094", WEST, MapPresentation.door_entry(map, "117094", WEST)) == "woodengate"
			and MapPresentation.leaf_name(map, overlay, "117095", EAST, MapPresentation.door_entry(map, "117095", EAST)) == "woodengate",
			"The West Gate is hung as a wooden gate, from inside and from outside")
	if map.room_table.has("120214"):
		check(MapPresentation.leaf_name(map, overlay, "120214", WEST, MapPresentation.door_entry(map, "120214", WEST)) == "irongate",
			"The East Gate is hung as an iron gate, read from outside it")
	if map.room_table.has("117094"):
		check(MapPresentation.leaf_name(map, overlay, "117094", NORTH, MapPresentation.door_entry(map, "117094", NORTH))
			== str(MapPresentation.door_entry(map, "117094", NORTH).get("door_name", "")), "A door no hand states keeps the map's name")
		await show("117094")
		var west: MapRoomView = app.window.view_of("117094")
		var wooden: WallKits.Leaf = WallKitRule.look_leaf(MaterialRule.wall_look(overlay.resolve(map, "117094").get("materials")),
			MapPresentation.leaf_name(map, overlay, "117094", WEST, MapPresentation.door_entry(map, "117094", WEST)))
		var hung: Array = west.find_children("DoorLeaf", "MeshInstance3D", true, false) if west != null else []
		check(wooden != null and wooden.pair and wooden.path.ends_with("timber/gate-leaf.glb") and not hung.is_empty(),
			"The West Gate hangs the timber gate's pair (%s)" % (wooden.path if wooden != null else "none"))
		var towers: int = 0
		if west != null:
			for piece: Node in west.find_children("GateTower*", "MeshInstance3D", true, false):
				towers += 1 if (piece as MeshInstance3D).has_meta("opaque_material") else 0
			var eye := Camera3D.new()
			app.add_child(eye)
			eye.global_position = west.global_position + Vector3(-20.0, 6.0, 0.0)
			eye.look_at(west.global_position)
			for step: int in [-1, 1]:
				west.transparent_walls = true
				west.update_wall_visibility(eye, west.global_position + Vector3(step * 3.0, 0.0, 0.0))
			eye.queue_free()
		check(towers == 0 and west != null and west.unrecorded_pieces.is_empty(),
			"The West Gate stands in its ring's own cut with no towers of its own (%d), and every faded piece carries its opaque material (without: %s)" % [towers, west.unrecorded_pieces if west != null else []])
	if map.room_table.has("120219"):
		await show("120219")
		var east: MapRoomView = app.window.view_of("120219")
		var kit: String = east.side_kits[EAST] if east != null and EAST < east.side_kits.size() else ""
		var iron: WallKits.Leaf = WallKits.leaf_of(kit, MapPresentation.leaf_name(map, overlay, "120219", EAST, MapPresentation.door_entry(map, "120219", EAST)))
		check(kit == "bree_stone_blind" and iron != null and iron.pair and iron.path.ends_with("mannish/gate-leaf-iron.glb"),
			"The East Gate's side wears the Bree stone kit and hangs its iron pair (kit '%s', %s)" % [kit, iron.path if iron != null else "none"])
	if map.room_table.has("3896") and map.room_table.has("117084"):
		check(overlay.town_edge(map, "3896").is_empty() and str(MapPresentation.boundary(map, overlay, "117084", WEST)["kind"]) == "stone",
			"Fornost states no edge, and Mill Road's side towards a green of Bree's own stays the town's wall")
	town_fence_checks()
	town_low_wall_checks()

func town_fence_checks() -> void:
	var map: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = map.layout
	var fenced: Dictionary = {}
	var other: Array[String] = []
	for id: String in map.room_table.ids():
		if not map.drawn(id) or map.field(id, "terrain", "") != "CITY" or overlay.town_edge(map, id) != "fence":
			continue
		for side: int in range(4):
			var told: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if not bool(told.get("town_edge", false)):
				continue
			var style: String = str(MapPresentation.side_style(map, overlay, id, side, layout.beside(id, side), str(told["kind"])).get("kind", ""))
			if str(told["kind"]) == "hedge" and style == "fence" and not bool(told["opening"]):
				var area: String = map.field(id, "area", "")
				fenced[area] = int(fenced.get(area, 0)) + 1
			else:
				other.append("%s %s %s/%s" % [id, Grid.SIDES[side], told["kind"], style])
	print("Town fences: %s; other town edge sides of a fenced area: %s" % [fenced, other])
	check(other.is_empty(),
		"The Shire's and the Old East Road's outer street sides are fences (%s, others %s)" % [fenced, other])
	if map.room_table.has("5086"):
		check(str(MapPresentation.boundary(map, overlay, "5086", WEST)["kind"]) == "stone"
			and not bool(MapPresentation.boundary(map, overlay, "5086", WEST).get("town_edge", false)),
			"The Castle Square (5086) keeps its stone wall west (%s)" % MapPresentation.boundary(map, overlay, "5086", WEST))
	for id: String in ["1608", "102568"]:
		if map.room_table.has(id):
			check(overlay.town_edge(map, id).is_empty(), "the walled town of %s states no edge and keeps its stone" % id)

func town_low_wall_checks() -> void:
	var map: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	var layout: MapLayout = map.layout
	var walled: Dictionary = {}
	var other: Array[String] = []
	for id: String in map.room_table.ids():
		if not map.drawn(id) or map.field(id, "terrain", "") != "CITY" or overlay.town_edge(map, id) != "low_wall":
			continue
		for side: int in range(4):
			var told: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if not bool(told.get("town_edge", false)):
				continue
			var style: String = str(MapPresentation.side_style(map, overlay, id, side, layout.beside(id, side), str(told["kind"])).get("kind", ""))
			if str(told["kind"]) == "stone" and style == "low_wall" and not bool(told["opening"]):
				var area: String = map.field(id, "area", "")
				walled[area] = int(walled.get(area, 0)) + 1
			else:
				other.append("%s %s %s/%s" % [id, Grid.SIDES[side], told["kind"], style])
	print("Town low walls: %s; other town edge sides of such an area: %s" % [walled, other])
	check(other.is_empty(),
		"Rivendell's and Valinor's outer street sides are low walls (%s, others %s)" % [walled, other])
	var havens: Dictionary = {}
	for id: String in map.room_table.ids():
		if not map.drawn(id) or map.field(id, "terrain", "") != "CITY" or map.field(id, "area", "") != "the Grey Havens" \
				or MapPresentation.is_indoor(map, overlay, id, layout):
			continue
		for side: int in range(4):
			var told: Dictionary = MapPresentation.boundary(map, overlay, id, side)
			if bool(told["opening"]) or str(told["kind"]) != "stone" or not MapPresentation.outer_side(map, overlay, id, side, layout):
				continue
			var kit: String = str(overlay.resolve(map, id).get("wall_kit", ""))
			havens[kit] = int(havens.get(kit, 0)) + 1
	print("The Grey Havens' outer stone sides by wall kit: %s" % havens)
	check(havens.keys().all(func(kit: String) -> bool: return kit == "elven" or kit == "havens_wall"),
		"The Grey Havens' outer street sides are the elven kit's wall, none the stone of Men: %s" % havens)

func party_walls() -> void:
	var map: MapCatalogue = app.catalogue
	var layout: MapLayout = map.layout
	var sides: int = 0
	var low: Array[String] = []
	var joined: int = 0
	for id: String in map.room_table.ids():
		if not map.drawn(id):
			continue
		var mine: float = layout.scale_of(id)
		for side: int in range(4):
			for other: String in layout.beside(id, side):
				if layout.scale_of(other) <= mine + 0.001 or app.window.buildings.key_of(other).is_empty():
					continue
				sides += 1
				if Grid.SIDES.any(func(way: String) -> bool: return other in map.room_table.leads(id, way) or id in map.room_table.leads(other, way)):
					joined += 1
				elif app.window.shows_over(id, other):
					low.append("%s under %s" % [id, other])
	print("Sides between a room under a lid and a room drawn smaller beside it: %d; the low copy shown under the eaves: %d; left to the smaller room for a way between them: %d"
		% [sides, low.size(), joined])
	check(low.is_empty(), "No roofed room's wall is the low copy of a smaller room beside it (%d are): %s" % [low.size(), low.slice(0, 8)])

func lid_measure_rule() -> void:
	var span := Vector3(1.0 / 3.0, 1.0, 0.5)
	var floors := AABB(Vector3.ZERO, Vector3(16.0, 0.0, 16.0) * span)
	var eave: float = MapRoof.EAVE + 0.06
	var fitting := floors.grow(eave)
	var wide := floors.grow(eave + 2.0)
	var planned: Vector3 = RoofFit.true_scale(span, Vector3.ONE / span, true)
	var stretched: Vector3 = RoofFit.true_scale(span, Vector3.ONE, false)
	check_eq(RoofFit.side_faults(RoofFit.edge_gaps(fitting, floors, planned)).size(), 0, "A planned lid with an eave of its plan fits its room, however narrow")
	check_eq(RoofFit.side_faults(RoofFit.edge_gaps(wide, floors, planned)).size(), 4, "A planned lid two metres too wide is found on every side")
	check_eq(RoofFit.side_faults(RoofFit.edge_gaps(fitting, floors, stretched)).size(), 4, "A lid stretched with its room is measured in its own units")

func lid_flags_rule() -> void:
	var stone := {"part": "ashlar", "layer": "walls", "ground": true}
	check(RoofFit.flags_of(stone) & RoofFit.GROUND_WALL != 0, "A stone crown's ashlar standing on the ground is its wall's foot")
	check(RoofFit.flags_of({"part": "ashlar", "layer": "walls", "ground": false}) & RoofFit.GROUND_WALL == 0, "A wall part not standing on the ground is no wall foot")
	check(RoofFit.flags_of({"part": "lintel_heavy", "layer": "walls", "ground": true}) & RoofFit.GROUND_WALL == 0, "A part that is no wall body is no wall foot")
	check(RoofFit.flags_of({"part": "parapet", "layer": "roof"}) & RoofFit.ROOF_PARAPET != 0, "A stone crown's parapet in the roof layer is its roof's edge")
	check(RoofFit.flags_of({"part": "parapet", "layer": "walls"}) & RoofFit.ROOF_PARAPET == 0, "A parapet in the walls layer is not the roof's edge")
	var cell := AABB(Vector3(0.0, 0.0, -Grid.SIZE), Vector3(Grid.SIZE, 0.0, Grid.SIZE))
	var eave: float = MapRoof.EAVE + 0.06
	var stand := Rect2(0.0, 0.0, 1.0, 1.0)
	check(RoofFit.bare([{"crown": {"placements": []}, "shift": Vector3.ZERO}] as Array[Dictionary]), "A planned lid whose plan draws no roof is bare")
	check(not RoofFit.bare([{"crown": {"placements": [{"part": "roof_plane"}]}, "shift": Vector3.ZERO}] as Array[Dictionary]), "A planned lid with a roof drawn is not bare")
	check_eq(roofless_faults(cell.grow(eave), stand, true).size(), 0, "A room with no roof of its own is excused where the home standing over it has a roof over all its rooms")
	check_eq(roofless_faults(cell.grow(eave), stand, false).size(), 1, "A room with no roof of its own and no home over it has a fault")
	var short := AABB(cell.position, Vector3(Grid.SIZE * 0.5, 0.0, Grid.SIZE)).grow(eave)
	check(roofless_faults(short, stand, true).size() > 0, "A home's roof too short over a room it covers is found")
	check_eq(roofless_faults(cell.grow(eave), Rect2(5.0, 5.0, 1.0, 1.0), true).size(), 1, "A home standing elsewhere is no roof over the room")

func tower_row(part: String, layer: String, low: Vector3, high: Vector3) -> Dictionary:
	var middle: Vector3 = (low + high) * 0.5
	var size: Vector3 = high - low
	return {"part": part, "layer": layer, "origin": [middle.x, middle.y, middle.z], "size": [size.x, size.y, size.z]}

func tower_box(walls_top: float, roof_foot: float, roof_shift: float = 0.0) -> Array:
	return [tower_row("tower_wall", "wall", Vector3(-8.2, -1.5, -8.2), Vector3(8.2, walls_top, -7.3)),
		tower_row("tower_wall", "wall", Vector3(-8.2, -1.5, 7.3), Vector3(8.2, walls_top, 8.2)),
		tower_row("tower_wall", "wall", Vector3(-8.2, -1.5, -7.3), Vector3(-7.3, walls_top, 7.3)),
		tower_row("tower_wall", "wall", Vector3(7.3, -1.5, -7.3), Vector3(8.2, walls_top, 7.3)),
		tower_row("tower_roof", "roof", Vector3(-7.3 + roof_shift, roof_foot, -7.3), Vector3(7.3 + roof_shift, roof_foot + 0.3, 7.3))]

func tower_lid_rule() -> void:
	var parapet := tower_row("tower_parapet", "roof", Vector3(-8.2, 9.2, -8.2), Vector3(8.2, 9.5, -7.3))
	var merlon := tower_row("tower_merlon", "roof", Vector3(-7.0, 9.5, -8.2), Vector3(-5.0, 10.4, -7.3))
	check_eq(RoofFit.standing_faults(tower_box(9.2, 9.15) + [parapet, merlon]).size(), 0, "A tower's roof between its own walls, its parapet and merlons on them, stands")
	check_eq(RoofFit.standing_faults(tower_box(4.15, 4.55) + [parapet]), ["floats 5.05"] as Array[String], "A tower's roof and parapet over the top of its walls float")
	check_eq(RoofFit.standing_faults(tower_box(4.15, 4.55)), ["floats 0.40"] as Array[String], "A tower's roof a little over its walls floats")
	check_eq(RoofFit.standing_faults(tower_box(4.6, 4.25, 40.0)), ["roof over no wall"] as Array[String], "A tower's roof beside its walls is found")
	check_eq(RoofFit.standing_faults(tower_box(4.6, 4.25).slice(0, 4)).size(), 0, "An open tower has no roof to float")
	check_eq(RoofFit.annex_faults(tower_box(4.6, 4.25)).size(), 0, "An annex is measured against its own walls")
	check_eq(RoofFit.annex_faults(tower_box(4.6, 4.25, 4.0)).size(), 2, "An annex whose roof is shifted off its walls is over one side and short on the other")
	var curtain := tower_row("tower_curtain", "wall", Vector3(-24.0, -1.5, -8.2), Vector3(-8.2, 4.6, -7.3))
	check_eq(RoofFit.annex_faults(tower_box(4.6, 4.25) + [curtain]).size(), 0, "A wall running on past an annex is no part it must roof")
	var plan: AABB = RoofFit.box_of(tower_box(4.6, 4.25))
	check_eq(RoofFit.off_plan(plan, plan).size(), 0, "A body drawn as planned is on its plan")
	check_eq(RoofFit.off_plan(AABB(plan.position + Vector3.UP * 2.0, plan.size), plan).size(), 1, "A body drawn two metres too high is off it")

func roofless_faults(lid: AABB, stand: Rect2, with_home: bool) -> Array:
	var bare_cell := AABB(Vector3(0.0, 0.0, -Grid.SIZE), Vector3(Grid.SIZE, 0.0, Grid.SIZE))
	var found: Array[Dictionary] = [{"space": "", "bare": true, "centres": [Vector2(0.5, 0.5)] as Array[Vector2], "floors": bare_cell,
		"faults": [] as Array[String], "sides": [0.0, 0.0, 0.0, 0.0] as Array[float]}]
	if with_home:
		found.append({"space": "space:home", "home": true, "stand": stand, "lid": lid, "span": Vector3.ONE, "faults": [] as Array[String]})
	RoofFit.settle_bare(found)
	return found[0]["faults"]

func lid_checks(lids: Dictionary) -> void:
	lid_measure_rule()
	lid_flags_rule()
	tower_lid_rule()
	var faults: Array[String] = []
	var known: Array[String] = []
	var grounded: int = 0
	var panes: int = 0
	for key: String in lids:
		var one: Dictionary = lids[key]
		if bool(one.get("grounded", false)):
			grounded += 1
		panes += int(one.get("panes", 0))
		if (one["faults"] as Array).is_empty():
			continue
		if LIFTED_BY_OTHERS.has(str(one["anchor"])):
			known.append(RoofFit.line(one))
		else:
			faults.append(RoofFit.line(one))
	print("Town lids measured as built: %d; off their rooms or their walls: %d; known, lifted by what stands beside them: %d"
		% [lids.size(), faults.size(), known.size()])
	for line: String in faults + known:
		print("  ", line)
	print("Town lids measured with grounded house kits: %d, authored panes: %d" % [grounded, panes])
	check(faults.is_empty(), "Every town lid sits on its walls and over its rooms (%d do not): %s" % [faults.size(), faults.slice(0, 8)])
	var layout: MapLayout = app.catalogue.layout
	var smaller: Array[String] = []
	for key: String in lids:
		var anchor: String = str((lids[key] as Dictionary)["anchor"])
		var size: Vector2 = layout.rect_of(anchor).size
		if size.x < 1.0 - MapLayout.RECT_EPSILON or size.y < 1.0 - MapLayout.RECT_EPSILON:
			smaller.append(anchor)
	print("Town lids over a room drawn smaller than its cell: %d %s" % [smaller.size(), smaller.slice(0, 10)])

func owns(_layout: MapLayout, id: String, other: String) -> bool:
	return app.window.shows_over(id, other)

func stated_open(overlay: MapOverlay, id: String, side: int) -> bool:
	return str((overlay.resolve(app.catalogue, id).get("boundaries", {}) as Dictionary).get(Grid.SIDES[side], "")) == "none"

func side_copy(layout: MapLayout, overlay: MapOverlay, id: String, side: int, other: String) -> Dictionary:
	var map: MapCatalogue = app.catalogue
	if MapLayout.unit_room(layout, id) and layout.beside(id, side).size() == 1:
		return MapPresentation.boundary(map, overlay, id, side)
	var entry: Dictionary = map.exits_of(id).get(Grid.SIDES[side], {})
	var leads: bool = MapPresentation.visible_exit(entry) and other in map.known_outgoing(id, Grid.SIDES[side])
	return MapPresentation.boundary(map, overlay, id, side, [other], leads)

func shown_style(id: String, side: int, other: String, back: int) -> String:
	for room: String in [id, other]:
		var view: MapRoomView = app.window.view_of(room)
		if view == null:
			return "(%s not built)" % room
		var at: int = side if room == id else back
		if view.wall_shells[at].visible:
			return view.boundary_styles[at]
	return "(neither copy shown)"

func show(id: String) -> void:
	app.navigator.confirm_room(id, true)
	app.window.reload_visuals(true)
	await settle_window(app.window, app.window.settled)

func wall_cover(view: MapRoomView, side: int) -> Array[Vector2]:
	var spans: Array[Vector2] = []
	var inverse: Transform3D = view.global_transform.affine_inverse()
	var stack: Array[Node] = [view.wall_groups[side], view.wall_shells[side]]
	var seen: Dictionary = {}
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if seen.has(node):
			continue
		seen[node] = true
		stack.append_array(node.get_children())
		var mesh := node as MeshInstance3D
		if mesh == null or mesh.mesh == null:
			continue
		var box: AABB = (inverse * mesh.global_transform) * mesh.get_aabb()
		if box.position.y > 2.0:
			continue
		spans.append(Vector2(box.position.z, box.end.z) if side % 2 == 0 else Vector2(box.position.x, box.end.x))
	spans.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
	var merged: Array[Vector2] = []
	for span: Vector2 in spans:
		if not merged.is_empty() and span.x <= merged[-1].y + 0.05:
			merged[-1] = Vector2(merged[-1].x, maxf(merged[-1].y, span.y))
		else:
			merged.append(span)
	return merged

func covers(cover: Array[Vector2], from: float, to: float) -> bool:
	for span: Vector2 in cover:
		if span.x <= from + 0.05 and span.y >= to - 0.05:
			return true
	return false

func uncovered(cover: Array[Vector2]) -> Array[Vector2]:
	var found: Array[Vector2] = []
	var at: float = -8.0
	for span: Vector2 in cover:
		if span.x > at + 0.05:
			found.append(Vector2(at, minf(span.x, 8.0)))
		at = maxf(at, span.y)
	if at < 7.95:
		found.append(Vector2(at, 8.0))
	return found
