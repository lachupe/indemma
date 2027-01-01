# tier: fast
extends "res://tests/test_support.gd"


const TOLERANCE: float = 0.05
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var row: Dictionary = {"id": "gem.t", "gem": "room_model", "piece": "p", "laid": true, "drawn": true, "centre": [10.25, -3.0], "turn": 90.0,
		"level": 20.0, "base": "sunk", "sink": 1.9, "floor": 2.36, "rooms": {"7": "atop", "5": "atop"}, "floors": {"7": 20.46, "5": 20.46},
		"parts": [{"piece": "q", "at": [3.0, 1.0], "turn": 0, "scale": 0.5}]}
	var failed_row: Dictionary = row.duplicate(true)
	failed_row["id"] = "gem.failed"
	failed_row["drawn"] = false
	failed_row["rooms"] = {"9": "atop"}
	var unlaid: Dictionary = {"id": "gem.unlaid", "laid": false, "drawn": false, "rooms": {"11": "on"}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [row, failed_row, unlaid]})
	check(surface.sockets.size() == 1, "only the drawn row reaches the game (%d)" % surface.sockets.size())
	check(surface.socket_of("9").is_empty() and surface.socket_of("11").is_empty(), "a failed or unlaid gem is not drawn")
	check(is_equal_approx(surface.atop_floor("7"), 20.46), "a room atop the gem stands on its floor: %s" % surface.atop_floor("7"))
	check(is_nan(surface.atop_floor("12")), "any other room has no gem floor")
	check(GemStand.carrier(row) == "5", "the first room on or atop the gem draws it: %s" % GemStand.carrier(row))
	# the room atop: its frame stands at its floor; the model's bottom at the bed less the sink, its floor at the room's 0
	var spot: Transform3D = GemStand.spot(row, Vector3i(10, -3, 0), surface.atop_floor("5"))
	check(absf(spot.origin.y + float(row["floor"])) <= TOLERANCE, "the gem's floor meets the atop room's floor: bottom at %.3f" % spot.origin.y)
	check(absf(spot.origin.y + surface.atop_floor("5") - (float(row["level"]) - float(row["sink"]))) <= 1e-4, "the bottom is the bed less the sink")
	check(Vector2(spot.origin.x, spot.origin.z).is_equal_approx(Vector2(0.25 * Grid.SIZE, 0.0)), "the gem stands at its socket's centre: %s" % spot.origin)
	check(absf(GemStand.floor_over_bottom(row, "5") - float(row["floor"]) * float(row.get("scale", 1.0))) <= TOLERANCE, "floors over the bottom: %.3f" % GemStand.floor_over_bottom(row, "5"))
	# a part on the bed (the model's bottom + its sink), east of the gem's middle at turn 0
	var flat: Dictionary = row.duplicate(true)
	flat["turn"] = 0.0
	var part: Transform3D = GemStand.spot(flat, Vector3i(10, -3, 0), 20.0) * GemLeaves.part_spot(flat["parts"][0], float(flat["sink"]))
	check(absf(part.origin.y) <= 1e-4, "a part stands on the bed: %.3f" % part.origin.y)
	check(part.origin.x > spot.origin.x + 2.9 and part.origin.z < -0.9, "a part stands at its place, east and north of the middle: %s" % part.origin)
	check(absf(part.basis.get_scale().x - 0.5) <= 1e-4, "at its scale")
	# FIX.308: a part with a `rise` stands that much over the bed
	var risen: Dictionary = (flat["parts"][0] as Dictionary).duplicate()
	risen["rise"] = 1.2
	var up: Transform3D = GemLeaves.part_spot(risen, float(flat["sink"]))
	check(absf(up.origin.y - GemLeaves.part_spot(flat["parts"][0], float(flat["sink"])).origin.y - 1.2) <= 1e-4, "a risen part stands its rise higher: %.3f" % up.origin.y)
	for space: String in ["space:old-watchtower", "space:ranger-outpost"]:
		var icon := PortalIcon.new()
		check(HouseKitCrown.build_portal(icon, space), "%s stands as its plan" % space)
		var foot: Vector3 = icon.get_meta(HouseKitCrown.DOOR_FOOT_META)
		check(absf(ModelFooting.bounds(icon).position.y - foot.y) <= TOLERANCE, "the footing sets %s down at its doorstep, not on its foundation: %s" % [space, ModelFooting.bounds(icon)])
		icon.free()
	for file: String in DirAccess.get_files_at("res://data/house_kit/outer"):
		check(HouseKitCrown.OUTER_FILES.has("res://data/house_kit/outer/" + file), "the game reads every file of outside plans: %s" % file)
	_beorn_portals()
	_beorn_granary()
	_plan_foot()
	_front_footing()
	await _gem_warm()
	_floor_model(surface)
	_old_drawing(row)
	_front()
	_front_builds_nothing()
	_ways_into_fronted_space()
	_gate_leaves()
	_leaves_in_their_gates()
	_unfound_gate_is_wall(true, true)
	_unfound_gate_is_wall(false, true)
	_unfound_gate_is_wall(true, false)
	_run_joints()
	_model_floors()
	_run_pieces()
	_hedge_ring()
	_lift()
	end_test(1 if failed else 0)

func _beorn_portals() -> void:
	var map := MapCatalogue.new()
	for id: String in ["9705", "9706", "103153"]:
		map.index_room({"room_id": id, "server_id": id, "name": "Room " + id, "map_position_enu": [0, 0, 0], "fields": {"terrain": ["INDOORS"]}, "exits": {}})
	for way: Array in [["9705", "south", "9706"], ["9706", "north", "9705"], ["9706", "south", "103153"], ["103153", "north", "9706"]]:
		map.room_table.set_exit(str(way[0]), str(way[1]), {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "", "outgoing": [way[2]]})
	var records := WayRecords.new()
	records.side_rows = {
		"court|hall": {"states": ["closed"], "faces": {"a": {"room": "9705", "dir": "south", "exit": true, "secret": true, "covered": true},
			"b": {"room": "9706", "dir": "north", "exit": true, "secret": true, "covered": true}}},
		"hall|porch": {"states": ["closed"], "faces": {"a": {"room": "9706", "dir": "south", "exit": true, "secret": true, "covered": true},
			"b": {"room": "103153", "dir": "north", "exit": true, "secret": true, "covered": true}}},
	}
	map.set_meta(WayRecords.HELD, records)
	var knowledge := DiscoveryPolicy.of(map)
	knowledge.enabled = true
	var front := LocalSpaceRoot.new()
	front.catalogue = map
	front.entry = {"room": "9703", "dir": "south"}
	root.add_child(front)
	var rear := LocalSpaceRoot.new()
	rear.catalogue = map
	rear.entry = {"room": "9709", "dir": "north"}
	root.add_child(rear)
	for covered: bool in [true, false]:
		for row: Dictionary in records.side_rows.values():
			for face: Dictionary in TypedRead.dict(row, "faces").values():
				face["covered"] = covered
		for state: Array in [[false, false], [true, false], [true, true]]:
			knowledge.secrets.clear()
			if state[0]:
				knowledge.secrets["9705"] = {"south": true}
			if state[1]:
				knowledge.secrets["9706"] = {"south": true}
			var icon := PortalIcon.new()
			front.add_child(icon)
			icon.kind = "house"
			check(HouseKitCrown.build_portal(icon, "space:beorns-hall"), "the farm front builds its hall")
			for at: int in 2:
				var bay: String = ["north", "south"][at]
				var z: float = [-2.0, 8.0][at]
				var concealed: bool = covered and not bool(state[at])
				check(WayRecords.side_concealed(map, ["9705", "9706"][at], "south") == concealed, bay + " bay follows discovery")
				check(_bay_filled(icon, 0.0, z), bay + " bay is closed when drawn")
				var leaves: Array[MeshInstance3D] = []
				leaves.assign(icon.pieces.filter(func(piece: MeshInstance3D) -> bool: return str(piece.get_meta(HouseDoor.LEAF, "")).begins_with("doorbay/" + bay)))
				check(leaves.is_empty() == concealed, bay + " bay has logs when covered, a leaf when visible")
				if not leaves.is_empty():
					check(leaves.all(func(leaf: MeshInstance3D) -> bool: return leaf.has_meta(HouseDoor.WAY)), bay + " leaf is bound to its own way")
					if state[at]:
						WayLid.swing_leaves(null, leaves, true, false)
						check(not _bay_filled(icon, 0.0, z), bay + " bay has a usable opening when its own door swings open")
						check(_bay_filled(icon, 0.0, 8.0 if at == 0 else -2.0), "the other bay stays closed")
						WayLid.swing_leaves(null, leaves, false, false)
				check(_bay_filled(icon, 4.0, z), bay + " log wall beside the bay remains drawn")
			var marker := PortalIcon.new()
			rear.add_child(marker)
			marker.kind = PortalIcon.WAYMARK
			check(not HouseKitCrown.build_portal(marker, "space:beorns-hall") and marker.pieces.is_empty(),
				"the rear waymark owns no duplicate hall while the front is drawn")
			marker.free()
			icon.free()
	rear.free()
	front.free()

func _bay_filled(icon: PortalIcon, x: float, z: float) -> bool:
	var from := Vector3(x, 1.54, z - 0.5)
	var to := Vector3(x, 1.54, z + 0.5)
	for piece: MeshInstance3D in icon.pieces:
		var faces := piece.mesh.get_faces()
		for at: int in range(0, faces.size(), 3):
			if Geometry3D.segment_intersects_triangle(from, to, piece.transform * faces[at], piece.transform * faces[at + 1], piece.transform * faces[at + 2]) != null:
				return true
	return false


func _beorn_granary() -> void:
	var map := MapCatalogue.new()
	var records := WayRecords.new()
	var plans := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed(HouseKitCrown.ROOM_CROWNS_PATH)), "crowns")
	var plan := TypedRead.dict(plans, "9704")
	var frames := TypedRead.dict(TypedRead.dict(plan, "frames"), "9704")
	var west := TypedRead.dict(frames, "west")
	var variant := TypedRead.dict_of(TypedRead.arr(plan, HouseWays.DOORS)[0])
	var found := TypedRead.dict(TypedRead.dict(variant, "frames"), "9704")
	var opening := TypedRead.arr(TypedRead.dict(found, "west"), "way")
	var window := {"at": opening.slice(0, 2), "width": opening[2], "height": opening[3]}
	records.side_rows = {"track|granary": {"faces": {"a": {"room": "9703", "dir": "east", "exit": true, "secret": true, "covered": true},
		"b": {"room": "9704", "dir": "west", "exit": true, "secret": true, "covered": true, "window": window}}}}
	map.set_meta(WayRecords.HELD, records)
	var knowledge := DiscoveryPolicy.of(map)
	knowledge.enabled = true
	var finish := TypedRead.dict(plan, "finish").merged({"plan": plan, "offset": [0.0, 0.0], "windows": {}})
	for known: bool in [false, true]:
		if known:
			knowledge.secrets["9703"] = {"east": true}
		var selected := HouseWays.finish_on(map, finish, "9704", Grid.SIDES.find("west"))
		var face := HouseDoor.known_face(map, "9704", "west")
		var frame := HouseKitCrown.ground_frame(selected, "9704", "west", TypedRead.dict(face, "window"))
		check(not frame.is_empty(), "the granary's west frame fits its actual opening or covered side")
		var holder := Node3D.new()
		root.add_child(holder)
		HouseKitCrown.stand_frame(holder, selected, frame, Vector3.ZERO)
		HouseWays.hang_front(holder, selected, "9704", Vector3.ZERO)
		var painted := holder.get_children().any(func(node: Node) -> bool: return str(node.name).begins_with("PaintedDoor"))
		check(painted != known, "the short painted leaf disappears when the actual granary door is found")
		check(is_equal_approx(HouseWays.painted_leaf(plan, "9704", Grid.SIDES.find("west")), 1.1), "the short wall carries the short painted door")
		var centre := TypedRead.num_of(opening[0]) - TypedRead.num(west, "out")
		var from := Vector3(centre - 0.5, 1.3, 0.0)
		var to := Vector3(centre + 0.5, 1.3, 0.0)
		var blocked := false
		for piece: Node in holder.get_children():
			if piece is MeshInstance3D:
				var mesh := piece as MeshInstance3D
				var faces := mesh.mesh.get_faces()
				for at: int in range(0, faces.size(), 3):
					if Geometry3D.segment_intersects_triangle(from, to, mesh.transform * faces[at], mesh.transform * faces[at + 1], mesh.transform * faces[at + 2]) != null:
						blocked = true
		check(blocked != known, "the granary façade is closed with a painted leaf until the covered way is found")
		holder.free()


func _gem_warm() -> void:
	var id: String = "space:the-old-castle-of-the-lone-lands"
	check(HouseKitCrown.gem_ids().has(id), "the gem plans are listed: %s" % [HouseKitCrown.gem_ids()])
	var kept: Dictionary = {}
	var steps: int = 0
	while not HouseKitCrown.warm_gems(kept, HouseKitCrown.gem_ids(), Time.get_ticks_usec() + 1000).is_empty() and steps < 6000:
		steps += 1
		await process_frame
	var draft: HouseDraft = kept.get(id)
	check(draft != null and draft.ready(), "the castle's draft is ready after %d slices" % steps)
	check(draft != null and draft.stock.fetched_on_main == 0, "no part file was fetched on the main thread: %d" % (draft.stock.fetched_on_main if draft != null else -1))
	var fort: Node3D = HouseKitCrown.stand_gem(kept, id)
	check(kept.get(id) == draft, "the stand keeps the draft it was given")
	check(fort != null and fort.get_child_count() > 0, "a ready draft hangs at once: %d nodes" % (fort.get_child_count() if fort != null else -1))
	if fort != null:
		fort.free()
	var early: Dictionary = {}
	var empty: Node3D = HouseKitCrown.stand_gem(early, id)
	check(empty != null and empty.get_child_count() == 0 and early.has(id),
		"an entry before the draft is ready waits for it without blocking: %d nodes" % (empty.get_child_count() if empty != null else -1))
	if empty != null:
		empty.free()
	var held: HouseDraft = early.get(id)
	if held != null and held.task >= 0:
		held.finish_task()


class Entering:
	extends Node3D

	var entry: Dictionary = {"room": "5567", "dir": "east"}
	var catalogue: Variant = null


func _plan_foot() -> void:
	var id: String = "space:the-last-bridge-fortress|5567:east"
	check(HouseKitCrown.portal_ids().has(id), "the list of plans holds the forts: %s" % [HouseKitCrown.portal_ids()])
	var way: Entering = Entering.new()
	var icon := PortalIcon.new()
	way.add_child(icon)
	check(HouseKitCrown.build_portal(icon, "space:the-last-bridge-fortress"), "the fortress stands as its plan")
	var box: AABB = ModelFooting.bounds(icon)
	var air: float = 3.9
	ModelFooting.lay_foot(icon, box, air + ModelFooting.FOOT_SINK, {})
	ModelFooting.lay_foot(icon, box, air + ModelFooting.FOOT_SINK, {})
	var feet: Array[Node] = icon.get_children().filter(func(child: Node) -> bool: return Placement.is_foot(child))
	check(feet.size() == 1, "one foot under the fortress, not a crag on its plinth: %d" % feet.size())
	for foot: Node in feet:
		var node := foot as MeshInstance3D
		var reach: float = (node.transform * node.mesh.get_aabb()).position.y if node != null and node.mesh != null else 0.0
		check(reach <= box.position.y - air - ModelFooting.FOOT_SINK + 0.01, "the foot reaches the lowest land: %.2f, the air under the base %.2f" % [reach, air])
	way.free()


func _front_footing() -> void:
	var level := func(_at: Vector3) -> float: return 0.0
	var falling := func(at: Vector3) -> float: return minf(0.0, at.z * 2.0) - 2.0
	var ruin := PortalIcon.new()
	ruin.kind = "house"
	check(not FrontFooting.wanted(ruin), "a front with no model of its own gets no footing")
	ruin.set_meta(PortalIcon.ENTRANCE_META, "houses_village_timber")
	check(FrontFooting.wanted(ruin), "a house drawn as one whole model gets a footing like a kit house")
	for bare: String in ["houses_large_tent", "houses_treehouse", "houses_hobbit_long_burrow", "mapedit_models_shelter_leaning_logs_woodsman"]:
		ruin.set_meta(PortalIcon.ENTRANCE_META, bare)
		check(not FrontFooting.wanted(ruin), "%s stands on no wall and gets no stone footing" % bare)
	ruin.set_meta(PortalIcon.ENTRANCE_META, "houses_village_timber")
	ruin.earthen = true
	check(not FrontFooting.wanted(ruin), "a house in the earth gets no stone footing")
	ruin.free()
	var level_icon: PortalIcon = _fortress()
	check_eq(FrontFooting.lay(level_icon, level), 0.0, "a house on level land gets no footing")
	var afloat: PortalIcon = _fortress()
	afloat.set_meta(BuildingFront.ON_WATER, true)
	check_eq(FrontFooting.lay(afloat, falling), 0.0, "a house on the water gets no footing")
	var icon: PortalIcon = _fortress()
	var was: float = FrontFooting.box_of(FrontFooting.feet_of(icon)).position.y
	var began: int = Time.get_ticks_usec()
	check(FrontFooting.lay(icon, falling) > 1.0, "a house over falling land gets a footing")
	print("front footing: laid in %.2f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	var box: AABB = FrontFooting.box_of(FrontFooting.feet_of(icon))
	var lowest: float = ModelFooting.sample_site(box, Transform3D.IDENTITY, func(at: Vector2) -> float: return float(falling.call(Vector3(at.x, 0.0, at.y)))).x
	check(box.position.y <= lowest + 0.3, "the footing reaches the lowest land: %.2f, land %.2f, base %.2f" % [box.position.y, lowest, was])
	check_eq(FrontFooting.lay(icon, falling), 0.0, "a second seat lays no second footing")
	var way := Entering.new()
	var inn := PortalIcon.new()
	way.add_child(inn)
	inn.kind = "house"
	if inn.build_entrance("houses_village_timber", {}, 8.0, 7.0, 1):
		began = Time.get_ticks_usec()
		check(FrontFooting.lay(inn, falling) > 1.0, "a whole house model over falling land gets a footing")
		print("front footing: a whole model's laid in %.2f ms" % ((Time.get_ticks_usec() - began) / 1000.0))
	else:
		skip("no whole house model in this install")
	var cabin: PortalIcon = _house("space:house-878")
	var laid: int = cabin.pieces.size()
	check(FrontFooting.lay(cabin, falling) > 1.0, "a cabin whose only stone is its doorstep gets a footing")
	var stone: Array[MeshInstance3D] = []
	stone.assign(cabin.pieces.slice(laid))
	var walls: AABB = FrontFooting.box_of(FrontFooting.body_of(cabin).slice(0, laid))
	var base: AABB = FrontFooting.box_of(stone)
	check(base.size.x * base.size.z >= walls.size.x * walls.size.z * 0.5, "the footing stands under the whole cabin, not under its step: %s, walls %s" % [base, walls])
	var block := BoxMesh.new()
	var apart: Array[MeshInstance3D] = []
	for x: float in [-4.5, 4.5, 0.0]:
		var part := MeshInstance3D.new()
		part.mesh = block
		part.position.x = x
		apart.append(part)
	apart[2].scale = Vector3(10.0, 3.0, 1.0)
	var feet: Array[MeshInstance3D] = [apart[0], apart[1]]
	var wide: Array[MeshInstance3D] = [apart[2]]
	check(not FrontFooting.carries(feet, wide), "two small feet at the ends of a house do not carry it")
	check(FrontFooting.carries(wide, wide), "a stone foot under the whole house carries it")
	for part: MeshInstance3D in apart:
		part.free()
	var walls_foot: float = INF
	for row: Dictionary in HouseKitCrown.portal_plan("space:house-878")["placements"]:
		if str(row["key"]).contains("/skirt/xp/"):
			walls_foot = float(row["origin"][1]) - float(row["size"][1]) * 0.5
	var under_walls: AABB = FrontFooting.box_of(stone.slice(0, 1))
	check(absf(under_walls.end.y - walls_foot) < 0.05, "the stone meets the walls' foot, not the lower board at the door: %.2f, walls %.2f" % [under_walls.end.y, walls_foot])
	var eaved := PackedVector3Array()
	for corner: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(1.0, 1.0), Vector2(-1.0, 1.0)]:
		eaved.append(Vector3(corner.x * 2.0, 0.0, corner.y * 2.0))
		eaved.append(Vector3(corner.x * 4.0, 1.5, corner.y * 4.0))
	check_eq(FrontFooting.foot_level(eaved, AABB(Vector3(-4.0, 0.0, -4.0), Vector3(8.0, 5.0, 8.0))), 0.0, "wide low eaves are not the foot of a house")
	var grained := MeshInstance3D.new()
	grained.material_override = HouseKitCrown.crown_material("home_stone", "")
	check(FrontFooting.stone_of(grained) != grained.material_override, "a finish laid along a part's own grain is not stretched over a footing")
	grained.material_override = HouseKitCrown.crown_material("rubble", "")
	check(FrontFooting.stone_of(grained) == grained.material_override, "a footing under masonry is of the same masonry")
	grained.free()
	for made: PortalIcon in [level_icon, afloat, icon, inn, cabin]:
		made.get_parent().free()


func _fortress() -> PortalIcon:
	return _house("space:the-last-bridge-fortress")


func _house(space: String) -> PortalIcon:
	var way: Entering = Entering.new()
	var icon := PortalIcon.new()
	way.add_child(icon)
	HouseKitCrown.build_portal(icon, space)
	return icon


## FIX.603: run pieces keep their own length (within RUN_STRETCH), cover their span, and stay out of the gates' openings.
func _run_pieces() -> void:
	var own: float = float(LowWallRun.PIECES["palisade"]["length"])
	var posts: Array[float] = [1.0, 4.8, 2.0]
	# spans of a side cut by gates (posts at 1.0, 4.8 and 2.0), long, short, exact, both ends free, between two posts
	for span: Vector2 in [Vector2(-3.0, 1.0), Vector2(4.8, 9.0), Vector2(-3.0, -2.0), Vector2(8.0, 9.0), Vector2(-3.0, 9.0), Vector2(-3.0, 1.6),
			Vector2(1.0, 2.0), Vector2(-3.0, 5.6)]:
		var pieces: Array[Vector2] = PalisadeRing.run_pieces(span, posts, own)
		var length: float = pieces[0].y
		check(absf(length / own - 1.0) <= PalisadeRing.RUN_STRETCH + 1e-4, "a run piece along %s keeps its length: %.2f of %.1f" % [span, length, own])
		var low: float = pieces[0].x - length * 0.5
		var high: float = pieces[-1].x + length * 0.5
		check(low <= span.x + 1e-3 and high >= span.y - 1e-3, "the pieces cover span %s: %.2f..%.2f" % [span, low, high])
		var gated_low: bool = posts.any(func(post: float) -> bool: return absf(span.x - post) < 0.01)
		var gated_high: bool = posts.any(func(post: float) -> bool: return absf(span.y - post) < 0.01)
		if gated_low != gated_high:
			check((not gated_low or low >= span.x - 1e-3) and (not gated_high or high <= span.y + 1e-3), "no piece of %s reaches into a gate's opening: %.2f..%.2f" % [span, low, high])
		for i: int in range(1, pieces.size()):
			check(pieces[i].x - pieces[i - 1].x <= length + 1e-3, "the pieces of %s leave no gap" % span)
	# a small ring: a wing's piece stays inside the side's ends (cut short there, inside the corner piece), still covering the wing
	var small: Array[Vector2] = PalisadeRing.run_pieces(Vector2(-3.2, -1.9), [-1.9] as Array[float], own, Vector2(-5.6, 5.6))
	check(small[0].x - small[0].y * 0.5 >= -5.6 - 1e-3 and small[0].x + small[0].y * 0.5 <= -1.9 + 1e-3, "a wing's piece stays on its side: %s" % small[0])

## A hedge gem's row (Bree): the schema accepts the kind's `open` spans and its ditch, and refuses a bad one. Its ring is the bake's
## (bake/side_pieces/city_ring.py lay_gems(), FIX.773: tests/test_city_ring.py), so the game stands none.
func _hedge_ring() -> void:
	var row: Dictionary = {"size": [15.0, 15.0], "enclosure": {"kind": "hedge", "open": [["north", 1.5, 7.5]]}}
	check(not PalisadeRing.palisaded_row(row) and PalisadeRing.of_row(row) == null, "a hedge row stands no ring in the game")
	check(GemSchema.hedge_open_ok(row["enclosure"]["open"]) and not GemSchema.hedge_open_ok([["up", 0.0, 1.0]]) and not GemSchema.hedge_open_ok([["north", 1.0]]),
		"an open list is [side, from, to]")
	check(GemSchema.ditch_fault({"side": ["west", "south"], "width": 1.2, "depth": 1.4, "gaps": [["west", -3.0, 3.0]]}) == "" and
		GemSchema.ditch_fault({"side": ["west", "up"], "width": 1.2, "depth": 1.4}) != "", "a ditch names one side or several")

## A floor socket's model (`sockets.floor`): read by its room, its bottom on the room's floor, at `at` east and north of the middle.
func _floor_model(surface: WorldSurfaceScript) -> void:
	var row: Dictionary = {"id": "gem.floor", "piece": "p", "laid": true, "drawn": true, "rooms": {"21": "on"}, "at": [3.0, -2.0], "turn": 0.0, "scale": 2.0, "sink": 0.25}
	var refused: Dictionary = {"id": "gem.no", "piece": "p", "laid": false, "drawn": false, "rooms": {"22": "on"}, "at": [0.0, 0.0]}
	surface.read_sockets({"list": [], "floor": [row, refused]})
	check(surface.floor_gems_of("21").size() == 1 and surface.floor_gems_of("22").is_empty(), "only a drawn floor model reaches its room")
	check(surface.socket_of("21").is_empty(), "a floor model is no bed of the land")
	var at: Transform3D = GemLeaves.floor_spot(row)
	check(at.origin.is_equal_approx(Vector3(3.0, -0.5, 2.0)), "a floor model stands at its place, its sunk base under the floor: %s" % at.origin)
	check(absf(at.basis.get_scale().x - 2.0) <= 1e-4, "at its scale")
	surface.read_sockets({"list": []})
	check(surface.floor_gems_of("21").is_empty(), "a new document clears the floor models")

## A gem piece darker than LEAST_BRIGHTNESS is lifted to it; a brighter one, and a near-black (unread) one, are not.
func _lift() -> void:
	var dark := Color(0.196, 0.178, 0.171)
	var gain: float = GemStand.lift_gain(dark)
	var lit: float = (dark.r * 0.2126 + dark.g * 0.7152 + dark.b * 0.0722) * gain
	check(gain > 1.0 and absf(lit - GemStand.LEAST_BRIGHTNESS) <= 1e-3, "a dark piece is lifted to the least brightness: %.3f" % lit)
	check(GemStand.lift_gain(Color(0.6, 0.55, 0.5)) == 1.0, "a brighter piece is not lifted")
	check(GemStand.lift_gain(Color(0.0, 0.0, 0.0)) == 1.0, "a black (unread) mean is left alone")

## A failed gem whose row keeps the old drawing (`fallback` "old", the bake's switch): no drawn gem, no bed floor, its model alone with its
## floor at the atop room's floor (or its sunk base under an ON room's floor); a row with `fallback` "none" keeps nothing.
func _old_drawing(row: Dictionary) -> void:
	var old: Dictionary = row.duplicate(true)
	old["drawn"] = false
	old["fallback"] = "old"
	old["rooms"] = {"21": "atop"}
	var none: Dictionary = old.duplicate(true)
	none["fallback"] = "none"
	none["rooms"] = {"22": "atop"}
	var on: Dictionary = old.duplicate(true)
	on["laid"] = false
	on["rooms"] = {"23": "on"}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [old, none, on]})
	check(surface.sockets.is_empty() and surface.socket_of("21").is_empty(), "a failed gem is not drawn")
	check(is_nan(surface.atop_floor("21")), "a failed gem gives its room no gem floor: the room keeps its own")
	check(str(surface.failed_socket_of("21").get("id", "")) == str(old["id"]), "a failed gem that keeps the old drawing is known by its room")
	check(surface.failed_socket_of("22").is_empty(), "a failed gem with no old drawing draws nothing")
	var at: Transform3D = GemStand.old_spot(old, Vector3i(10, -3, 0), "21")
	check(absf(at.origin.y + float(old["floor"])) <= 1e-4, "the old model's floor meets the atop room's floor: bottom at %.3f" % at.origin.y)
	check(Vector2(at.origin.x, at.origin.z).is_equal_approx(Vector2(0.25 * Grid.SIZE, 0.0)), "at its socket's centre: %s" % at.origin)
	var under: Transform3D = GemStand.old_spot(on, Vector3i(10, -3, 0), "23")
	check(absf(under.origin.y + float(on["sink"])) <= 1e-4, "an ON room's old model stands on its floor, let down by its sink: %.3f" % under.origin.y)

func _ring_installed(culture: String) -> bool:
	var gate: Dictionary = SettleRead.ring_gate_model(culture)
	for path: String in [LowWallRun.PIECES["palisade"]["path"], PalisadeRing.CORNER["path"], gate["path"]]:
		if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
			print("  SKIPPED: ring model missing: " + path)
			return false
	return true

## An instance front AWAY from its room: drawn by that room, the space's outside, its ring from the row with the gate where the bake put it.
func _front() -> void:
	var front: Dictionary = {"id": "gem.f", "gem": "instance_front", "space": "space:t", "laid": true, "drawn": true, "centre": [4.0, 1.0],
		"turn": 0.0, "level": 9.0, "base": "pad", "sink": 0.0, "rooms": {"12": "away"}, "carrier": "12", "size": [14.4, 14.4],
		"enclosure": {"kind": "palisade", "gates": [{"side": "east", "offset": 0.0}]}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [front]})
	check(GemStand.carrier(front) == "12", "an AWAY front is drawn by the room it is entered from: %s" % GemStand.carrier(front))
	var parsed: Dictionary = JSON.parse_string('{"piece": null}')
	check(GemStand.piece_of(parsed) == "" and GemStand.piece_of(front) == "" and GemStand.piece_of(row_of_piece()) == "p",
		"a row with no model (the bake writes piece null) has none, not a model named \"<null>\"")
	check(str(surface.socket_of_space("space:t").get("id", "")) == "gem.f" and surface.socket_of_space("space:other").is_empty(),
		"the drawn front is its space's outside, no other space's")
	var ring: Node3D = PalisadeRing.of_row(front)
	if _ring_installed(""):
		check(ring != null, "installed palisade models build a ring")
	if ring == null:
		return
	# the gem's frame is turned PI past the land's (GemStand.FRONT_YAW): the ring's own frame is the land's again
	var land: Transform3D = Transform3D(Basis(Vector3.UP, GemStand.FRONT_YAW), Vector3.ZERO) * ring.transform
	var gates: Array = ring.get_children().filter(func(n: Node) -> bool: return str(n.name).begins_with("PalisadeGate"))
	check(gates.size() == 1, "one gate, as the row says (%d)" % gates.size())
	if gates.size() == 1:
		var at: Vector3 = land * (gates[0] as Node3D).position
		check(at.x > 6.0 and absf(at.z) < 0.5, "the gate stands on the east side, at its middle: %s" % at)
	check(absf(ring.transform.origin.y) <= 1e-4, "the ring stands on the bed (a pad: no sink)")
	ring.free()

func _gate_leaves() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "40", Vector3i(50, 50, 0))
	LayoutOrder.add_room(map, "31", Vector3i(0, 1, 0), "FIELD", {"south": "40"})
	LayoutOrder.add_room(map, "32", Vector3i(1, 0, 0), "FIELD", {"west": "40"})
	LayoutOrder.add_room(map, "33", Vector3i(-1, 0, 0), "FIELD", {"east": "40"})
	map.room_table.change_exit("31", "south", {"flags": ["EXIT", "DOOR"]})
	map.room_table.change_exit("32", "west", {"flags": ["EXIT", "DOOR"]})
	map.room_table.change_exit("32", "west", {"door_flags": ["HIDDEN"]})
	map.layout.frames.spaces[&"space:g"] = {"members": ["40"]}
	var row: Dictionary = {"id": "gem.g", "gem": "instance_front", "space": "space:g", "laid": true, "drawn": true, "centre": [0.0, 0.0],
		"turn": 0.0, "level": 0.0, "base": "pad", "sink": 0.0, "rooms": {"31": "away", "32": "away", "33": "away"}, "carrier": "31",
		"size": [14.4, 14.4], "enclosure": {"kind": "palisade", "culture": "dunlending", "gates": [{"side": "north", "offset": 0.0, "room": "31"},
		{"side": "east", "offset": 0.0, "room": "32"}, {"side": "west", "offset": 0.0, "room": "33"}]}}
	var door: Array[Dictionary] = PalisadeRing.gate_doors(map, row, "31")
	var hidden: Array[Dictionary] = PalisadeRing.gate_doors(map, row, "32")
	check(door.size() == 1 and str(door[0]["direction"]) == "south" and not bool(door[0]["hidden"]), "a way in through a door hangs a leaf, on its exit: %s" % [door])
	check(hidden.size() == 1 and str(hidden[0]["direction"]) == "west" and bool(hidden[0]["hidden"]), "a hidden door hangs one too (shut until found and opened): %s" % [hidden])
	check(PalisadeRing.gate_doors(map, row, "33").is_empty(), "a way in with no door hangs none: the gate stands open")
	check(PalisadeRing.gate_doors(map, row, "40").is_empty(), "no gate's way comes from a room inside")
	var no_ring: Dictionary = row.duplicate(true)
	no_ring.erase("enclosure")
	check(PalisadeRing.gate_doors(map, no_ring, "31").is_empty(), "a gem with no ring has no gate to hang a leaf in")
	var frame: Transform3D = Transform3D(Basis(Vector3.UP, GemStand.FRONT_YAW), Vector3.ZERO) * (door[0]["frame"] as Transform3D)
	check(frame.origin.z < -6.0 and absf(frame.origin.x) < 0.1, "the north gate stands on the ring's north side: %s" % frame.origin)
	check((frame.basis * Vector3.BACK).dot(Vector3(0, 0, 1)) > 0.99, "its +Z points into the ring: %s" % (frame.basis * Vector3.BACK))
	map.layout.ground = GroundHeight.new()
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "31")
	var hung: int = GemStand.hang_gates(view, map, row)
	check(hung == 1, "the model or procedural fallback hangs one gate leaf")
	if hung != 1:
		view.queue_free()
		return
	var leaves: Array[MeshInstance3D] = WayLid.door_leaves(view, "south").filter(func(leaf: MeshInstance3D) -> bool:
		return str(leaf.get_parent().name) == Door.GEM_GATE + "south")
	check(leaves.size() == 1 and Door.of(leaves[0]).fixed, "the room's door state finds the gate's leaf on its exit south (%d)" % leaves.size())
	if leaves.size() == 1:
		var gem: Transform3D = GemStand.spot(row, Vector3i(0, 1, 0), map.layout.ground.room_floor("31"))
		var shut: Vector3 = gem.affine_inverse() * view.global_transform.affine_inverse() * leaves[0].global_transform * leaves[0].get_aabb().get_center()
		WayLid.set_door_open(view, "south", true, false, true)
		var opened: Vector3 = gem.affine_inverse() * view.global_transform.affine_inverse() * leaves[0].global_transform * leaves[0].get_aabb().get_center()
		check(Vector2(opened.x, opened.z).length() > Vector2(shut.x, shut.z).length() + 0.5,
			"opened as from the room (away), it swings outward, away from the gem: %.2f to %.2f" % [Vector2(shut.x, shut.z).length(), Vector2(opened.x, opened.z).length()])
	view.queue_free()

func _leaves_in_their_gates() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "40", Vector3i(50, 50, 0))
	LayoutOrder.add_room(map, "31", Vector3i(0, 1, 0), "FIELD", {"south": "40"})
	LayoutOrder.add_room(map, "32", Vector3i(1, 0, 0), "FIELD", {"west": "40", "east": "41"})
	LayoutOrder.add_room(map, "34", Vector3i(0, -1, 0), "FIELD", {"north": "40"})
	LayoutOrder.add_room(map, "41", Vector3i(2, 0, 0))
	for each: Array in [["31", "south"], ["32", "west"], ["32", "east"], ["34", "north"]]:
		map.room_table.change_exit(each[0], each[1], {"flags": ["EXIT", "DOOR"]})
	map.layout.frames.spaces[&"space:h"] = {"members": ["40"]}
	map.layout.rects.sizes["32"] = Vector2(1.5, 1.0)
	map.layout.rects.centres["32"] = Vector2(1.3, 0.2)
	map.layout.rects.centres["34"] = Vector2(-0.2, -1.1)
	var row: Dictionary = {"id": "gem.h", "gem": "instance_front", "space": "space:h", "laid": true, "drawn": true, "centre": [0.0, 0.0],
		"turn": 90.0, "scale": 1.4, "level": 0.0, "base": "pad", "sink": 0.0, "rooms": {"31": "away", "32": "away", "34": "away"}, "carrier": "31",
		"size": [11.6, 11.6], "parts": [{"piece": "next_hut_hearth_fire_pit", "at": [0.0, 0.0], "turn": 0}],
		"enclosure": {"kind": "palisade", "culture": "dunlending", "gates": [{"side": "west", "offset": 0.0, "room": "31"},
		{"side": "north", "offset": 0.0, "room": "32"}, {"side": "east", "offset": 0.0, "room": "34"}]}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [row]})
	map.layout.ground = GroundHeight.new()
	map.layout.ground.land.surface = surface
	check(PalisadeRing.holds_door(map, "32", "west") and not PalisadeRing.holds_door(map, "32", "east") and not PalisadeRing.holds_door(map, "41", "west"),
		"the gate holds the door of the way in only: the room's other door and any other room's are their sides'")
	var model_row: Dictionary = row.duplicate(true)
	model_row.erase("enclosure")
	model_row["piece"] = "p"
	var model_surface: WorldSurfaceScript = WorldSurfaceScript.new()
	model_surface.read_sockets({"list": [model_row]})
	map.layout.ground.land.surface = model_surface
	check(PalisadeRing.holds_door(map, "32", "west") and PalisadeRing.holds_door(map, "34", "north") and not PalisadeRing.holds_door(map, "32", "east"),
		"a model gem holds the door of each way into its space, and no other door of its rooms")
	map.layout.ground.land.surface = surface
	var views: Dictionary = {}
	for id: String in ["31", "32", "34"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.transform = RectIndex.room_transform(map.layout, id)
		view.build_map_room(map, overlay, id)
		views[id] = view
	var gem: Node3D = GemStand.stand(views["31"], map)
	for id: String in ["32", "34"]:
		GemStand.hang_gates(views[id], map, row)
	var ring: Node3D = gem.get_node_or_null("PalisadeRing") if gem != null else null
	if _ring_installed("dunlending"):
		check(ring != null, "installed palisade models build a ring")
	if ring == null:
		for view: Node in views.values():
			view.queue_free()
		return
	var width: float = float(SettleRead.ring_gate_model("dunlending")["width"])
	var gates: Array[Vector3] = []
	for node: Node in ring.get_children():
		if str(node.name).begins_with("PalisadeGate"):
			gates.append(ring.global_transform.affine_inverse() * (node as MeshInstance3D).global_transform * (node as MeshInstance3D).get_aabb().get_center())
	check(gates.size() == 3, "three gates (%d)" % gates.size())
	for each: Array in [["31", "south"], ["32", "west"], ["34", "north"]]:
		var leaves: Array[MeshInstance3D] = WayLid.door_leaves(views[each[0]], each[1]).filter(func(leaf: MeshInstance3D) -> bool:
			return str(leaf.get_parent().name) == Door.GEM_GATE + each[1])
		if leaves.size() != 1 or gates.is_empty():
			check(false, "expected a gate and one leaf (%s: %d)" % [each[0], leaves.size()])
			continue
		var at: Vector3 = ring.global_transform.affine_inverse() * leaves[0].global_transform * leaves[0].get_aabb().get_center()
		var near: Vector3 = gates[0]
		for gate: Vector3 in gates:
			if Vector2(gate.x - at.x, gate.z - at.z).length() < Vector2(near.x - at.x, near.z - at.z).length():
				near = gate
		var across: float = absf(near.x - at.x) if absf(near.x) > absf(near.z) else absf(near.z - at.z)
		var along: float = absf(near.z - at.z) if absf(near.x) > absf(near.z) else absf(near.x - at.x)
		check(across <= 0.3 and along <= width * 0.5, "room %s's leaf stands in its gate: %.2f off the side line, %.2f along it (gate %.2f wide)" % [each[0], across, along, width])
	for view: Node in views.values():
		view.queue_free()

func _unfound_gate_is_wall(covered: bool, discovering: bool) -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "40", Vector3i(50, 50, 0))
	LayoutOrder.add_room(map, "31", Vector3i(0, 1, 0), "FIELD", {"south": "40"})
	LayoutOrder.add_room(map, "32", Vector3i(1, 0, 0), "FIELD", {"west": "40"})
	map.room_table.change_exit("31", "south", {"flags": ["EXIT", "DOOR"]})
	map.room_table.change_exit("32", "west", {"flags": ["EXIT", "DOOR"]})
	map.room_table.change_exit("32", "west", {"door_flags": ["HIDDEN"]})
	map.layout.frames.spaces[&"space:u"] = {"members": ["40"]}
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {"32:west|40:east": {"key": "32:west|40:east", "faces": {
		"a": {"room": "32", "far": "40", "dir": "west", "exit": true, "secret": true, "covered": covered},
		"b": {"room": "40", "far": "32", "dir": "east", "exit": true, "secret": true, "covered": covered}}}}
	map.set_meta(&"way_records", file)
	var row: Dictionary = {"id": "gem.u", "gem": "instance_front", "space": "space:u", "laid": true, "drawn": true, "centre": [0.0, 0.0],
		"turn": 0.0, "level": 0.0, "base": "pad", "sink": 0.0, "rooms": {"31": "away", "32": "away"}, "carrier": "31",
		"size": [14.4, 14.4], "enclosure": {"kind": "palisade", "culture": "dunlending", "gates": [{"side": "north", "offset": 0.0, "room": "31"},
		{"side": "east", "offset": 0.0, "room": "32"}]}}
	if not _ring_installed("dunlending"):
		return
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [row]})
	map.layout.ground = GroundHeight.new()
	map.layout.ground.land.surface = surface
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.enabled = discovering
	var views: Dictionary = {}
	for id: String in ["31", "32"]:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		views[id] = view
	var gem: Node3D = GemStand.stand(views["31"], map)
	GemStand.hang_gates(views["32"], map, row)
	var ring: Node3D = gem.get_node_or_null("PalisadeRing") if gem != null else null
	var leaf: Node3D = (views["32"] as Node).get_node_or_null(Door.GEM_GATE + "west")
	check(ring != null and leaf != null, "the ring stands and the hidden way's gate has its leaf")
	if ring != null and leaf != null:
		var spot: Vector3 = ring.transform.affine_inverse() * (PalisadeRing.gate_frames(row)[1]["frame"] as Transform3D).origin
		var shut: Vector2i = _ring_at(ring, spot)
		var hidden: bool = covered and discovering
		check((shut.x == 1 and shut.y > 0 and not leaf.visible) if hidden else (shut.x == 2 and shut.y == 0 and leaf.visible),
			"unfound (covered %s, Discovery %s): %d gate(s), %d wall piece(s) at the gate's place, leaf shown %s" % [covered, discovering, shut.x, shut.y, leaf.visible])
		policy.learn("32", "west")
		var open: Vector2i = _ring_at(ring, spot)
		check(open.x == 2 and open.y == 0 and leaf.visible,
			"found, the ring shows its gate: %d gate(s), %d wall piece(s) at the gate's place, leaf shown %s" % [open.x, open.y, leaf.visible])
	for view: Node in views.values():
		view.queue_free()

func _run_joints() -> void:
	if not _ring_installed("dunlending"):
		return
	var holder := Node3D.new()
	root.add_child(holder)
	check(PalisadeRing.build(holder, 14.4, 14.4, [], "dunlending", "", [0], false), "a closed side of the ring is built")
	var runs: Array[Vector2] = []
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		var box: AABB = piece.transform * piece.get_aabb()
		runs.append(Vector2(box.position.x, box.end.x))
	runs.sort()
	var lap: float = INF
	for i: int in range(1, runs.size()):
		lap = minf(lap, runs[i - 1].y - runs[i].x)
	check(runs.size() > 1 and lap >= 0.07, "neighbouring runs of a side lap over their ragged ends: %d run(s), least lap %.3f m" % [runs.size(), lap])
	holder.queue_free()

func _ring_at(ring: Node3D, spot: Vector3) -> Vector2i:
	var found := Vector2i.ZERO
	for node: Node in ring.find_children("*", "MeshInstance3D", true, false):
		var piece := node as MeshInstance3D
		if not piece.is_visible_in_tree():
			continue
		if str(piece.name).begins_with("PalisadeGate"):
			found.x += 1
			continue
		var box: AABB = ring.global_transform.affine_inverse() * piece.global_transform * piece.get_aabb()
		if box.position.x <= spot.x and box.end.x >= spot.x and box.position.z <= spot.z and box.end.z >= spot.z:
			found.y += 1
	return found

## FEAT.348: a space whose outside is a drawn gem builds no icon model and no footing: GemStand.fronts() is what LocalSpaceRoot asks before it stands a
## model, ground or ring at the space's way in (it returns first), true for a drawn row's space only, never for a failed or other space.
func _front_builds_nothing() -> void:
	var drawn: Dictionary = {"id": "gem.d", "gem": "instance_front", "space": "space:drawn", "laid": true, "drawn": true, "rooms": {"3": "away"}, "carrier": "3"}
	var failed: Dictionary = {"id": "gem.x", "gem": "instance_front", "space": "space:failed", "laid": true, "drawn": false, "rooms": {"4": "away"}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [drawn, failed]})
	var layout: MapLayout = MapLayout.new(MapCatalogue.new())
	layout.ground = GroundHeight.new()
	layout.ground.land.surface = surface
	check(GemStand.fronts(layout, "space:drawn"), "a space with a drawn gem is fronted: LocalSpaceRoot stands no icon model and no footing")
	check(not GemStand.fronts(layout, "space:failed") and not GemStand.fronts(layout, "space:other"), "a failed gem or another space is not fronted")
	check(not GemStand.fronts(null, "space:drawn"), "no layout, no gem")

## MAPEDIT.1089: what stands at a way into a space (GemStand.way_piece(), the one answer configure_portal() builds from): FRONTED, no model,
## for a way the drawn gem of the space is entered by, with or without the bake's mark on the portal; a plain space's way its piece (a hut stays
## a hut); a drawn gem's space entered from a room not of the gem its piece; a failed gem's way its old piece.
func _ways_into_fronted_space() -> void:
	var drawn: Dictionary = {"id": "gem.d", "gem": "instance_front", "space": "space:camp", "laid": true, "drawn": true, "rooms": {"3": "away", "6": "away"}}
	var failed: Dictionary = {"id": "gem.x", "gem": "instance_front", "space": "space:failed", "laid": true, "drawn": false, "rooms": {"4": "away"}}
	var surface: WorldSurfaceScript = WorldSurfaceScript.new()
	surface.read_sockets({"list": [drawn, failed]})
	var layout: MapLayout = MapLayout.new(MapCatalogue.new())
	layout.ground = GroundHeight.new()
	layout.ground.land.surface = surface
	var marked: Dictionary = {"space": "space:camp", "piece": "", "gem": "gem.d", "gem_old_piece": "waymark"}
	var unmarked: Dictionary = {"space": "space:camp", "piece": ""}
	check(GemStand.way_piece(layout, marked, "space:camp", "3") == GemStand.FRONTED, "a marked way into the drawn gem's space stands nothing")
	check(GemStand.way_piece(layout, unmarked, "space:camp", "6") == GemStand.FRONTED,
		"a way into the drawn gem's space from its room stands nothing though its record lost the mark (no hut): %s" % GemStand.way_piece(layout, unmarked, "space:camp", "6"))
	check(GemStand.way_piece(layout, {"space": "space:camp", "piece": "hut"}, "space:camp", "9") == "hut", "a way into it from a room not of the gem keeps its piece")
	check(GemStand.way_piece(layout, {"space": "space:plain", "piece": "hut"}, "space:plain", "3") == "hut", "a plain space's way keeps its hut")
	check(GemStand.way_piece(layout, {"space": "space:failed", "piece": "", "gem": "gem.x", "gem_old_piece": "town"}, "space:failed", "4") == "town",
		"a failed gem's way keeps its old piece")

## Every installed gem piece's `floor` against its model: the area of upward faces by height, between 25% and 70% of its half size from
## its middle (past the cairn or tower in the middle, short of the ring), the height that holds most of it.
func _model_floors() -> void:
	var seen: int = 0
	for piece: String in ImportedPieces.rows():
		var gem: Variant = (ImportedPieces.rows()[piece] as Dictionary).get("gem")
		if not gem is Dictionary or float((gem as Dictionary).get("floor", 0.0)) <= 0.0:
			continue
		var path: String = NatureMeshes.model_path(piece)
		if path.is_empty() or not (ResourceLoader.exists(path) or FileAccess.file_exists(path)):
			continue
		var mesh: Mesh = NatureMeshes.mesh(piece)
		check(mesh != null, "installed gem model loads: " + piece)
		if mesh == null:
			continue
		seen += 1
		var found: float = flagstones(mesh)
		print("gem piece %s: marked floor %.3f, the model's %.3f" % [piece, float(gem["floor"]), found])
		check(absf(found - float(gem["floor"])) <= TOLERANCE, "%s: its marked floor %.3f is its model's %.3f" % [piece, float(gem["floor"]), found])
	if seen == 0:
		print("  SKIPPED: no gem model available for floor checks")

## The height of most upward faces' area in the ring between 25% and 70% of the model's half size (its bottom at 0: NatureKit centres it).
static func flagstones(mesh: Mesh) -> float:
	var box: AABB = mesh.get_aabb()
	var half: float = minf(box.size.x, box.size.z) * 0.5
	var middle: Vector2 = Vector2(box.get_center().x, box.get_center().z)
	var bins: Dictionary[int, float] = {}
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = mesh.surface_get_arrays(surface)
		var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
		var index: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		var count: int = index.size() if not index.is_empty() else v.size()
		for t: int in range(0, count - 2, 3):
			var ia: int = index[t] if not index.is_empty() else t
			var ib: int = index[t + 1] if not index.is_empty() else t + 1
			var ic: int = index[t + 2] if not index.is_empty() else t + 2
			var a: Vector3 = v[ia]
			var b: Vector3 = v[ib]
			var c: Vector3 = v[ic]
			var n: Vector3 = (b - a).cross(c - a)
			var area: float = n.length() * 0.5
			# facing up (the vertices' own normals: a face's winding says nothing here), never the drum's underside
			var up: float = (normals[ia] + normals[ib] + normals[ic]).normalized().y if not normals.is_empty() else absf(n.normalized().y)
			if area <= 0.0 or up < 0.95:
				continue
			var centre: Vector3 = (a + b + c) / 3.0
			var r: float = Vector2(centre.x, centre.z).distance_to(middle)
			if r < 0.25 * half or r > 0.7 * half:
				continue
			var key: int = roundi((centre.y - box.position.y) / 0.02)
			bins[key] = bins.get(key, 0.0) + area
	var best: int = 0
	for key: int in bins:
		if not bins.has(best) or bins[key] > bins[best]:
			best = key
	return best * 0.02

static func row_of_piece() -> Dictionary:
	return {"piece": "p"}

var failed: bool = false
