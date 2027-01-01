# tier: fast
extends "res://tests/test_support.gd"


const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")

var failed: bool = false
var map: MapCatalogue = null

func made_up_map() -> MapCatalogue:
	var made := MapCatalogue.new()
	for i: int in range(5):
		var exits: Dictionary = {}
		if i > 0: exits["west"] = str(100 + i - 1)
		if i < 4: exits["east"] = str(100 + i + 1)
		if i == 2: exits["south"] = "110"
		LayoutOrder.add_room(made, str(100 + i), Vector3i(i, 0, 0), "FOREST", exits)
	LayoutOrder.add_room(made, "110", Vector3i(2, -1, 0), "FOREST", {"north": "102", "south": "111", "west": "112", "east": "113"})
	LayoutOrder.add_room(made, "111", Vector3i(2, -2, 0), "FOREST", {"north": "110"})
	LayoutOrder.add_room(made, "112", Vector3i(1, -1, 0), "FOREST", {"east": "110"})
	LayoutOrder.add_room(made, "113", Vector3i(3, -1, 0), "FOREST", {"west": "110"})
	for i: int in range(3):
		var exits: Dictionary = {}
		if i > 0: exits["west"] = str(120 + i - 1)
		if i < 2: exits["east"] = str(120 + i + 1)
		LayoutOrder.add_room(made, str(120 + i), Vector3i(i, 3, 0), "ROAD", exits)
	LayoutOrder.add_room(made, "130", Vector3i(6, 3, 0), "FIELD", {})
	LayoutOrder.add_room(made, "140", Vector3i(9, 9, 0), "INDOORS", {})
	LayoutSpaces.apply_spaces(made.layout, {}, null, {})
	BakedFixture.land(made.layout, func(x: int, y: int) -> float: return 3.0 + 0.2 * x + 0.1 * y)
	return made

func build(map: MapCatalogue, overlay: MapOverlay, id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	return view

func run() -> void:
	map = made_up_map()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the forest fixture has edges and ways")
	var views: Dictionary[String, MapRoomView] = {}
	for id: String in map.room_table.ids():
		views[id] = build(map, overlay, id)
	check_shape(views)
	check_road(views)
	check_standing(views)
	check_long_statue()
	check_dressing(views)
	check_forests(views)
	check_growth(views, overlay)
	check_low_on_ways()
	check_swings()
	check_doorstep()
	for view: MapRoomView in views.values():
		view.free()
	print("Active area smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

func swung(leaf: Dictionary, states: Array = ["open", "closed"], leafless: bool = false) -> ActiveArea:
	var area := ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	area.reserve_swing({"states": states, "leaf": leaf, "faces": {"a": {"room": "1", "dir": "north", "leafless": leafless, "window": {"at": [0.0, 8.0], "depth": 1.0}}}},
		"1", Grid.SIDES.find("north"))
	return area

func check_swings() -> void:
	var cut := {"depth": 1.2}
	var tall := {"file": "leaf", "size": [1.5, 3.0, 0.2]}
	var swings: Dictionary[String, float] = {"plank": 1.2 + 0.6, "kit": 2.4 + 0.6, "field_gate": 2.4 * sin(PI * 80.0 / 180.0) + 0.06 - 0.5, "slab": 2.4 - 0.6, "thicket": 1.2}
	for kind: String in swings:
		var leaf := {"kind": kind, "size": [2.4, 3.0], "opening": cut}
		if kind == "kit":
			leaf["model"] = {"file": "leaf", "size": [2.4, 3.0, 0.2]}
		var area := swung(leaf)
		check(area.swings.size() == 1 and is_equal_approx(area.swings[0].size.y, swings[kind]), "a %s keeps its swing of %.2f free (%s)" % [kind, swings[kind], area.swings])
		check(not area.clears_swing(Vector3(0.0, 0.0, -7.5), 0.0) and area.clears_swing(Vector3(0.0, 0.0, -8.0 + swings[kind] + 0.3), 0.2),
			"nothing stands in the swing of a %s, and what stands past it stays" % kind)
		check(swung(leaf, ["open"]).swings.is_empty(), "a %s that never shuts keeps nothing free" % kind)
	var pair := swung({"kind": "kit", "size": [2.4, 3.0], "opening": cut, "per_face": {"a": {"model": tall.merged({"pair": true})}}})
	check(swung({"kind": "timber_gate", "size": [2.4, 3.0], "opening": cut}, ["open", "closed"], true).swings.is_empty(),
			"a face without a leaf of its own keeps nothing free, though the way's other face hangs one")
	check(is_equal_approx(pair.swings[0].size.y, 1.2 + 0.6), "a pair of the wall's own leaves sweeps half the width (%s)" % [pair.swings])
	var narrow := swung({"kind": "kit", "size": [3.6, 3.0], "opening": cut, "model": tall})
	check(is_equal_approx(narrow.swings[0].size.y, 1.8 + 0.6), "a leaf hung twice for its shape sweeps half the width (%s)" % [narrow.swings])
	for kind: String in ["cloth", "none"]:
		check(swung({"kind": kind, "size": [2.4, 3.0], "opening": cut}).swings.is_empty(), "%s sweeps no floor" % kind)
	check(swung({"kind": "portcullis", "size": [2.4, 3.0], "opening": cut, "model": {"lift_frame": "world"}}).swings.is_empty(), "a gate that lifts sweeps no floor")

func check_doorstep() -> void:
	var inn := ActiveArea.outdoor(Vector3.ZERO, [Vector3(-4.0, 0.0, 8.0)])
	var before := Vector3(-5.2, 0.0, 4.5)
	check(inn.keeps_clear(before, 1.2) and inn.on_doorstep(before, 1.2), "a cart beside the slanted way still stands before the doorway")
	check(not PropPlan.clear_lane(inn, before, 1.2, false), "nothing large is placed before a doorway off the middle of its side")
	check(PropPlan.clear_lane(inn, before, 1.2, true), "a hand-placed piece keeps its place")
	check(PropPlan.clear_lane(inn, Vector3(5.5, 0.0, 4.5), 1.2, false), "the rest of that side stays free for use")
	var middle := ActiveArea.outdoor(Vector3.ZERO, ActiveArea.every_side())
	for k: int in range(64):
		var at := Vector3(-7.0 + 14.0 * (k % 8) / 7.0, 0.0, -7.0 + 14.0 * (k / 8) / 7.0)
		check(PropPlan.clear_lane(middle, at, 0.6, false) == middle.keeps_clear(at, 0.6), "doorways in the middle of their sides change nothing at %s" % at)

func check_low_on_ways() -> void:
	var doors: Array[Vector3] = [Vector3(8.0, 0.0, 0.0)]
	var open := ActiveArea.outdoor(Vector3.ZERO, doors)
	var kept: int = 0
	var spots: int = 0
	for k: int in range(200):
		var at := Vector3(ActiveArea.RADIUS + 0.5 + (8.0 - ActiveArea.RADIUS - 0.5) * k / 200.0, 0.0, 0.3)
		check(open.on_way(at) and not open.allows(at, 0.0, ActiveArea.LOW + 0.1), "nothing taller than LOW stands on a way at %s" % at)
		spots += 1
		kept += 1 if open.allows(at, 0.0, ActiveArea.LOW) else 0
	check(kept > 0 and kept < spots, "low grass stands thinned on an open room's way: %d of %d" % [kept, spots])
	check(open.allows(doors[0], 0.0, ActiveArea.LOW) == ActiveArea.low_kept(doors[0]), "an open room's exit is no door: low grass may stand there")
	var walled := ActiveArea.inside(Rect2(-8.0, -8.0, 16.0, 16.0), doors)
	check(walled.at_door(doors[0]) and not walled.allows(doors[0], 0.0, 0.05), "nothing at all stands at a walled room's door")
	for k: int in range(64):
		var at := Vector3(-8.0 + 16.0 * (k % 8) / 7.0, 0.0, -8.0 + 16.0 * (k / 8) / 7.0)
		check(open.grows(at), "the land's grass grows on an open room's area and ways alike at %s" % at)
	check(not walled.grows(doors[0]), "no grass grows at a walled room's door")

func check_shape(views: Dictionary[String, MapRoomView]) -> void:
	for id: String in views:
		var view: MapRoomView = views[id]
		var area: ActiveArea = RoomArea.of(view)
		check(area == RoomArea.of(view), "%s: one area for the room, kept" % id)
		var exits: int = 0
		for direction: String in Grid.SIDES:
			if MapPresentation.visible_exit(map.exits_of(id).get(direction, {})):
				exits += 1
		check(area.ways.size() == exits or area.indoor, "%s: a way to each of its %d exits (%d)" % [id, exits, area.ways.size()])
		if view.terrain == "INDOORS":
			check(area.indoor and area.area_rect.size.is_equal_approx(Vector2.ONE * Grid.SIZE * ActiveArea.INDOOR_SHARE),
				"%s: indoors the area is the floor drawn in to %.1f: %s" % [id, ActiveArea.INDOOR_SHARE, area.area_rect])
			continue
		check(not area.indoor and area.reach == ActiveArea.RADIUS and area.holds(area.stand + Vector3(ActiveArea.RADIUS - 0.01, 0, 0))
			and not area.holds(area.stand + Vector3(ActiveArea.RADIUS + 0.01, 0, 0)), "%s: outdoors the disc of %.1f round the stand point" % [id, ActiveArea.RADIUS])

func check_road(views: Dictionary[String, MapRoomView]) -> void:
	var tried: int = 0
	for id: String in ["120", "121", "122"]:
		var record: Dictionary = views[id].ground_facts.road_lines
		if record.is_empty():
			continue
		tried += 1
		var stand: Vector3 = RoomArea.of(views[id]).stand
		check(not RoadLines.clear_of_roads(record, stand, 0.0), "%s: the stand point lies on the road: %s" % [id, stand])
	check(tried > 0, "a road room to try the stand point on")
	check(RoomArea.of(views["130"]).stand == Vector3.ZERO, "a room without a road stands at its middle")

func check_standing(views: Dictionary[String, MapRoomView]) -> void:
	var view: MapRoomView = views["110"]
	var area: ActiveArea = RoomArea.of(view)
	var fight: Array = [{"name": "an orc", "n": 6, "kind": "orc", "role": "person"}]
	var placed: Array[Dictionary] = RoomMobs.plan(view, fight, FigureFloor.taken(view, view), [])
	check(placed.size() == 6, "six of a fight find a place: %d" % placed.size())
	for spot: Dictionary in placed:
		check(area.holds(spot["position"], float(spot["radius"])), "each of the six stands inside the disc: %s" % spot["position"])
	var crowd: Array = [{"name": "a guard", "n": 40, "kind": "human", "role": "person"}]
	var many: Array[Dictionary] = RoomMobs.plan(view, crowd, FigureFloor.taken(view, view), [])
	var spilled: int = 0
	for spot: Dictionary in many:
		var at: Vector3 = spot["position"]
		if area.on_way_wholly(at, float(spot["radius"])) and not area.holds(at, float(spot["radius"])):
			spilled += 1
	check(many.size() > placed.size() and spilled > 0, "a crowd too big for the disc spills along the ways: %d of %d on them" % [spilled, many.size()])
	for marker: Vector3 in GroundItemsView.marker_places(area.stand, 1.0, area.stand + Vector3(0, 0, 3.0)):
		check(area.holds(marker), "the loot heap and herbs lie on the area: %s" % marker)

func check_long_statue() -> void:
	var holder := Node3D.new()
	for told: Array in [["kind", "statue"], ["footprint", 1.0], ["extent", AABB(Vector3(-0.5, 0.0, -0.8), Vector3(1.0, 2.0, 1.6))]]:
		holder.set_meta(str(told[0]), told[1])
	holder.scale = Vector3.ONE * 2.25
	check(FigureFloor.placed_footprints(holder).size() == 1, "a statue of its kind's own size takes one circle")
	holder.set_meta("exact", true)
	var none: Array[Vector3] = []
	for turn: float in [0.0, PI / 2.0]:
		holder.rotation.y = turn
		var taken: Array[Vector3] = FigureFloor.placed_footprints(holder)
		var along: Vector3 = holder.basis.z.normalized()
		for reach: float in [-2.2, 2.2]:
			check(not FigureFloor.allows(null, along * reach, RoomOccupants.PROP_CLEARANCE, taken, none), "nobody stands in a tall statue's base, turned %.1f" % turn)
		check(FigureFloor.allows(null, along.cross(Vector3.UP) * 1.8, RoomOccupants.PROP_CLEARANCE, taken, none), "beside its narrow side there is room, turned %.1f" % turn)
	holder.free()

func check_dressing(views: Dictionary[String, MapRoomView]) -> void:
	var low_on: int = 0
	var low_beside: int = 0
	for id: String in views:
		var view: MapRoomView = views[id]
		var area: ActiveArea = RoomArea.dressing_of(view)
		for child: Node in view.get_children():
			var batch := child as MultiMeshInstance3D
			if batch == null or not str(batch.name).begins_with("Terrain_") or not batch.has_meta(DialRanks.BASE):
				continue
			var kind: String = str(batch.name).trim_prefix("Terrain_")
			var base: int = int(batch.get_meta(DialRanks.BASE))
			var poses: Array = BatchPoses.of(batch)
			for i: int in range(poses.size()):
				var pose: Transform3D = poses[i]
				var tall: float = NatureKit.height_of(kind) * pose.basis.get_scale().y if NatureKit.has(kind) else INF
				var rank: String = "own" if i < base else "extra"
				check(not area.at_door(pose.origin),
					"%s: a %s %s %.2f tall stands at a door at %s" % [id, rank, kind, tall, pose.origin])
				var on: bool = area.on_area(pose.origin) or area.on_way(pose.origin)
				if tall <= ActiveArea.LOW + 0.001:
					if on: low_on += 1
					else: low_beside += 1
					continue
				check(not on,
					"%s: a %s %s %.2f tall stands on the active area or a way at %s" % [id, rank, kind, tall, pose.origin])
	check(low_on <= low_beside, "low pieces on the area and its ways are thinned: %d there, %d beside" % [low_on, low_beside])

func check_forests(views: Dictionary[String, MapRoomView]) -> void:
	var data: Dictionary = ForestStand.numbers()
	for kind: String in ["light", "ordinary", "deep"]:
		var span: Array = data["kinds"][kind]["trees"]
		check(int(span[0]) > 0 and int(span[1]) >= int(span[0]), "the %s forest asks for a number of trees: %s" % [kind, span])
	check(int(data["kinds"]["light"]["trees"][1]) < int(data["kinds"]["ordinary"]["trees"][0])
		and int(data["kinds"]["ordinary"]["trees"][0]) < int(data["kinds"]["deep"]["trees"][0])
		and int(data["kinds"]["ordinary"]["trees"][1]) <= int(data["kinds"]["deep"]["trees"][1])
		and float(data["kinds"]["deep"]["spacing"]) < float(data["kinds"]["ordinary"]["spacing"]), "a light wood asks fewer than a forest; a deep one at least as many, and stands closer")
	check(ForestStand.kind_of(data, "mirkwood", "Forest", 1.0) == "deep" and ForestStand.kind_of(data, "", "Inside Mirkwood", 1.0) == "deep" and ForestStand.kind_of(data, "bree", "Forest", 1.0) == "ordinary"
		and ForestStand.kind_of(data, "bree", "A Light Wood", 1.0) == "light" and ForestStand.kind_of(data, "bree", "Forest", 0.1) == "light"
		and ForestStand.kind_of(data, "", "Dense Woods", 1.0) == "deep" and ForestStand.kind_of(data, "", "Dense Woods", 0.1) == "light",
		"the kind follows the zone, the name and the wood's edge")
	for id: String in views:
		var view: MapRoomView = views[id]
		if view.terrain != "FOREST":
			continue
		var asked: int = int(view.get_meta(ForestStand.ASKED, -1))
		var stood: int = int(view.get_meta(ForestStand.STOOD, -1))
		print("forest %s: asked %d, stood %d, ways %d" % [id, asked, stood, RoomArea.of(view).ways.size()])
		check(asked > 0 and stood * 5 >= asked * 4, "forest %s carries four fifths of what it asks: %d of %d" % [id, stood, asked])

func tree_count(plan: DressingPlan, light: bool) -> int:
	var total := 0
	for row: DressingRows in plan.rows:
		if NatureKit.is_tree(row.kind, light):
			total += row.size()
	return total

func plants_on_area(plan: DressingPlan, site: DressingSite) -> int:
	var found := 0
	for piece: String in plan.settled:
		if NatureKit.is_plant(piece, site.light):
			for pose: Transform3D in plan.settled[piece]:
				found += 1 if site.area.on_area(pose.origin) else 0
	return found

func check_growth(views: Dictionary[String, MapRoomView], overlay: MapOverlay) -> void:
	var land: GroundLand = map.layout.ground.land
	var original := land.surface
	var surface := preload("res://src/shared/map/world_surface.gd").new()
	var view: MapRoomView = views["102"]
	var site := DressingSite.of(map, overlay, view.id, view.ground_facts, false)
	site.patch = {"canopy": 1.0}
	land.surface = surface
	for kind: String in ["none", "scattered", "deep"]:
		surface.surface_info = {"cover": {"growth": {view.id: {"stand": kind}}}}
		site.set_growth(map)
		var laid := DressingSite.laid_of(map, view.id, site.patch, false)
		check(site.stand == kind and laid.stand == kind and site.deep == laid.deep, "live and cached stands agree for " + kind)
		check(site.deep == (kind == "deep"), "a regional canopy respects " + kind)
		check(site.has_stand() == (kind != "none"), "explicit absence controls a forest stand")
		var trees := tree_count(site.place()["own"], site.light)
		if kind == "none":
			check(trees == 0, "no trees in the entire forest plan when the stand is absent")
		elif kind == "deep":
			check(trees > 0, "a deep forest actually places trees")
		else:
			var span: Array = ForestStand.numbers()["kinds"]["scattered"]["trees"]
			check(site.asked >= int(span[0]) and site.asked <= int(span[1]) and site.stood > 0, "a scattered stand stays sparse")
			check(trees == site.stood and trees == site.counted.size(), "the distance dial cannot multiply scattered trees")
	site.terrain = "MOUNTAINS"
	site.set_growth(map)
	var plan: DressingPlan = site.place()["own"]
	var has_rock: bool = false
	for kind: String in plan.settled:
		if NatureKit.is_rock(kind, site.light) and not (plan.settled[kind] as Array).is_empty():
			has_rock = true
	check(site.deep and site.wood and tree_count(plan, site.light) > 0 and has_rock, "a forested mountain enters deep wood and keeps rocks alongside trees")
	surface.surface_info = {}
	site.set_growth(map)
	check(not site.deep, "a mountain without a deep stand stays out of regional canopy")
	site.terrain = "HILLS"
	site.set_growth(map)
	check(not site.deep, "hills without a deep stand stay out of regional canopy")
	surface.surface_info = {"cover": {"growth": {view.id: {"stand": "deep"}}}}
	site.set_growth(map)
	check(site.deep and tree_count(site.place()["own"], site.light) > 0, "deeply forested hills enter deep wood under a canopy")
	site.terrain = "MOUNTAINS"
	for amount: String in ["whole", "none"]:
		var profile := {"stand": "none", "under": amount, "bare": amount == "none"}
		surface.surface_info = {"cover": {"growth": {view.id: profile}}}
		site.set_growth(map)
		var cached := DressingSite.laid_of(map, view.id, site.patch, false)
		check(site.under == amount and cached.under == amount and site.bare == cached.bare, "live and cached undergrowth agree")
		var ground: DressingPlan = site.place()["own"]
		var plants: int = 0
		for piece: String in ground.settled:
			if NatureKit.is_plant(piece, site.light):
				plants += (ground.settled[piece] as Array).size()
		check((plants > 0) == (amount == "whole"), "standing thicket and bare mountain respect the growth record")
		if amount == "whole":
			check(plants_on_area(ground, site) > 0, "a whole floor of undergrowth grows where the player stands too")
	surface.surface_info = {"cover": {"growth": {view.id: {"stand": "deep"}}}}
	site.set_growth(map)
	check(plants_on_area(site.place()["own"], site) > 0, "a thick closed wood has low growth where the player stands")
	surface.surface_info = {"cover": {"growth": {view.id: {"stand": "deep", "saplings": true}}}}
	site.set_growth(map)
	var settled: Dictionary = (site.place()["own"] as DressingPlan).settled
	var young: Array = []
	for piece: String in NatureKit.trial_swap_pool(NatureKit.trial_looks(), [NatureKit.SAPLING] as Array[String]):
		young.append_array(settled.get(piece, []))
	check(not young.is_empty() and young.all(func(pose: Transform3D) -> bool: return not site.area.on_area(pose.origin)),
		"a room asked for saplings has young trees in its gaps, none where the player stands")
	check(young.all(func(pose: Transform3D) -> bool: return site.counted.any(func(held: Transform3D) -> bool:
			return Vector2(held.origin.x, held.origin.z).is_equal_approx(Vector2(pose.origin.x, pose.origin.z)))),
		"a sapling is a counted piece, so the far trees are drawn from the full ones alone")
	map.layout.frames.frame_of[view.id] = &"space:camp"
	surface.surface_info = {"cover": {"growth": {view.id: {"stand": "scattered"}}}}
	site.set_growth(map)
	check(site.stand == "scattered" and not site.deep, "local outdoor camp keeps its scattered trees")
	map.layout.frames.frame_of.erase(view.id)
	land.surface = original
