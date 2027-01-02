# tier: fast
extends "res://tests/test_support.gd"

# The distance dial's STRUCTURE class (FEAT.297: DistanceDial.structure_at(), BuildingFront.dial_class(), sized(), structure_t(),
# hold_structures()), synthetic, no map: the rules, for any numbers in data/render/distance_dial.json.
#   - Which models are on it: a house, a hut, a chapel and a house model on its pad are; a tower, a dark tower, a gate, a town, a door
#     in rock are not (they keep their size), nor anything cut into the land or standing in a miniature's room.
#   - Near is the bake's size: at t = 0 the factor is 1; it never rises with t, is never over 1 (never taller than near) and never
#     under the class's size_far; with the dial off it is 1.
#   - One dial (ADR 0215, the user: "They need to scale down about as the forests do"): a building's size_far is the trees', and at
#     every t it is drawn at the factor a tree is; moving the trees' number moves both.
#   - The door stays put: a building sized at any factor keeps its door's foot where it stood, so the land laid to the door's
#     floor meets it at every t, and its top never rises over its near top.
#   - t is measured to the nearest point of the near box: a figure within the dial's near reach of the box (in any room touching
#     the plot) sees it near in the play view, and zoomed out it shrinks as the trees do (no hold); a building far off is drawn at
#     the far size; a model off the dial (a tower) never changes; the near transform is taken again when something stands it anew.
#
#   ./run.sh --headless --script tests/structure_dial_smoke.gd

var failed: bool = false

class NorthInTwoParts extends SidePieces:
	const WAY: String = "home:north|lane:south"
	const PAST: String = "rest:north/home#0"

	func _init() -> void:
		loaded = true
		edges = [WAY, PAST]
		edge_index = {WAY: 0, PAST: 1}
		closed = PackedByteArray([1, 1])
		rests = {PAST: [1.5, 2.5]}
		_walls = PackedInt32Array([-1, -1])

	func key_of(_ways: BakedEdges, id: String, side: int) -> String:
		return WAY if id == "home" and side == 1 else ""

class SplitSide extends SidePieces:
	var side: int
	var keys: PackedStringArray

	func _init(of_side: int, split: float) -> void:
		side = of_side
		keys = ["hall:%s|near:%s" % [Grid.SIDES[side], Grid.SIDES[(side + 2) % 4]], "rest:%s/hall#0" % Grid.SIDES[side]]
		loaded = true
		edges = keys
		edge_index = {keys[0]: 0, keys[1]: 1}
		closed = PackedByteArray([1, 1])
		rests = {keys[0]: [4.0, split], keys[1]: [split, 6.0]}
		_walls = PackedInt32Array([-1, -1])

	func key_of(_ways: BakedEdges, id: String, of_side: int) -> String:
		return keys[0] if id == "hall" and of_side == side else ""

class PostedSides extends RoomBuild:
	const RUN: Array = [{"kind": "wall", "from": -8.0, "to": 8.0}]

	func _init() -> void:
		var map := MapCatalogue.new()
		map.layout = MapLayout.new(map)
		super(map, null)

	func bake_sides(_id: String) -> Array[Dictionary]:
		return [{"walled": true, "stretches": RUN, "top": 4.4}, {"walled": true, "stretches": RUN, "top": 4.4, "storey_top": 4.4},
			{"walled": true, "stretches": RUN, "top": 4.15}, {"walled": false, "stretches": [], "top": 4.4}]

	func own_top_by_bake(_id: String, _side: int) -> float:
		return 4.15

class BalconySides extends PostedSides:
	func bake_sides(id: String) -> Array[Dictionary]:
		var sides := super(id)
		sides[2] = {"walled": true, "stretches": RUN, "top": 1.1, "railing": true}
		return sides

class HouseRow extends SidePieces:
	const FRONT: String = "home:south|lane:north"
	const BACK: String = "home:north|yard:south"
	const LENT_SIDE: String = "home:west|"
	const PARTY: String = "home:east|inn:west"
	const INN_FRONT: String = "inn:south|road:north"
	const INN_EAST: String = "inn:east|croft:west"
	const INN_BACK: String = "inn:north|garth:south"
	const STREET: String = "alley:east|"

	func _init() -> void:
		loaded = true
		edges = [FRONT, BACK, LENT_SIDE, PARTY, INN_FRONT, INN_EAST, INN_BACK, STREET]
		for key: String in edges:
			edge_index[key] = edge_index.size()
			room_a.append(rooms_of(key)[0])
			room_b.append(rooms_of(key)[1])
			_lit.append(0)
			closed.append(1)
			_walls.append(-1)
		closed[edge_index[LENT_SIDE]] = 0
		held = {LENT_SIDE: LENT}
		roles = [POST]
		_layouts = [[0, []]]
		_walls[edge_index[STREET]] = 0
		lay_street([{"kind": "wall", "from": -8.0, "to": 8.0}])

	func lay_street(spans: Array) -> void:
		_shapes = [spans]

	func stand_post(key: String, tile_key: Vector2i, spot: Vector2, top: float, foot := 0.0, wide := 1.3) -> void:
		data.resize(RECORD)
		data.fill(0)
		data.encode_u16(2, roundi(spot.x / TILE * 65535.0))
		data.encode_u16(4, roundi(spot.y / TILE * 65535.0))
		data.encode_s16(6, roundi(foot * 100.0))
		data.encode_u16(10, roundi(wide * 100.0))
		data.encode_u16(12, roundi((top - foot) * 100.0))
		data.encode_u32(17, edge_index[key])
		tiles = {tile_key: Vector2i(0, 1)}

	func key_of(_ways: BakedEdges, id: String, side: int) -> String:
		for key: String in edges:
			if "%s:%s" % [id, Grid.SIDES[side]] in key.split("|"):
				return key
		return ""

func piece_rule() -> void:
	for file: String in SideKitDraw.INNER_FACE:
		var made := HouseScans.piece_material(CaveKit.loaded(file, "res://assets/%s.glb" % file))
		check(made != null and made.shader == Palette.HOUSE_WALL, "A part in the houses' scans is drawn with their wall shader: %s" % file)
		check(made != null and made.get_shader_parameter("blocks") is Vector2, "The finish says its block size: %s" % file)

func run() -> void:
	class_rule()
	size_rule(DistanceDial.numbers())
	size_rule(DistanceDial.with("classes", {"tree": {"size_far": 0.3}, "structure": {"follows": "tree"}}))
	follows_rule(DistanceDial.numbers())
	follows_rule(DistanceDial.with("classes", {"tree": {"size_far": 0.5}, "structure": {"follows": "tree"}}))
	door_rule()
	piece_rule()
	await follow_rule()
	await khuzur_portal_rule()
	house_wall_rule()
	wall_tile_rule()
	foundation_rule()
	ground_frame_rule()
	ring_side_one_inner_face()
	paving_under_stone_only()
	house_row_rule()
	lent_corner_rule()
	known_corner_rule()
	every_corner_rule()
	corner_tile_rule()
	border_corner_rule()
	planned_face_rule()
	glazed_bays()
	window_over_split_side()
	sentry_box()
	house_skirt_rule()
	causeway_rule()
	front_walks()
	settlement_rule()
	roof_ownership_rule()
	gable_foot_rule()
	gable_foot_oblong()
	joined_rooms_fit()
	print("Structure dial smoke: %d checks" % checks_run)
	end_test(1 if failed else 0)

func foundation_rule() -> void:
	var floor_y := 2.3
	var top := SideKitDraw.foundation_top(floor_y)
	var frame_land := floor_y + SurfaceRank.offset(SurfaceRank.Layer.FRAME_LAND)
	check(top < floor_y, "The foundation lies under the floor")
	check(top <= frame_land - SurfaceRank.STEP + 0.0001, "The foundation lies a step under the frame's land")
	check(is_equal_approx(top, floor_y + SurfaceRank.offset(SurfaceRank.Layer.FOUNDATION)), "The foundation stands on its own layer")

func class_rule() -> void:
	for piece: String in ["house", "hut", "chapel"]:
		check_eq(BuildingFront.dial_class(piece, false, false, false), DistanceDial.STRUCTURE, "a %s's front is a structure" % piece)
		check_eq(BuildingFront.dial_class(piece, false, true, false), DistanceDial.OFF, "a %s cut into the land keeps its size" % piece)
		check_eq(BuildingFront.dial_class(piece, false, false, true), DistanceDial.OFF, "a %s in a miniature's room keeps its frame's scale" % piece)
	for piece: String in ["tower", "dark_tower", "gate", "town", "rockdoor", ""]:
		check_eq(BuildingFront.dial_class(piece, false, false, false), DistanceDial.OFF, "a front of piece '%s' keeps its size" % piece)
	check_eq(BuildingFront.dial_class("", true, false, false), DistanceDial.STRUCTURE, "a house model on its pad is a structure")
	check_eq(DistanceDial.NAMES.get(DistanceDial.STRUCTURE, ""), "structure", "the class has its name in the data file")

func size_rule(dial: Dictionary) -> void:
	var far: float = DistanceDial.size_far(dial, DistanceDial.STRUCTURE)
	check(far > 0.0 and far < 1.0, "the numbers shrink a building far off: size_far %.2f" % far)
	check_eq(DistanceDial.structure_at(dial, 0.0), 1.0, "near is the bake's size")
	var last: float = INF
	var fine: bool = true
	for step: int in range(0, 41):
		var t: float = step / 40.0
		var factor: float = DistanceDial.structure_at(dial, t)
		fine = fine and factor <= 1.0 and factor >= far - 0.0001 and factor <= last + 0.0001
		last = factor
	check(fine, "the factor never rises with t, never over 1 nor under size_far %.2f" % far)
	check(is_equal_approx(DistanceDial.structure_at(dial, 1.0), far), "at t = 1 a building is at size_far")
	var off: Dictionary = dial.duplicate(true)
	off["on"] = false
	check_eq(DistanceDial.structure_at(off, 1.0), 1.0, "the dial off leaves a building at its size")

func follows_rule(dial: Dictionary) -> void:
	var tree: float = DistanceDial.size_far(dial, DistanceDial.TREE)
	check(is_equal_approx(DistanceDial.size_far(dial, DistanceDial.STRUCTURE), tree), "a building's far size is the trees' %.2f" % tree)
	var same: bool = true
	for t: float in [0.0, 0.25, 0.5, 1.0]:
		same = same and is_equal_approx(DistanceDial.structure_at(dial, t), lerpf(1.0, tree, t))
	check(same, "at every t a building is drawn at a tree's factor")

func door_rule() -> void:
	var portal := {"kind":"portal", "drawer":WayObject.DRAWER, "key":"3373:north|3855:south", "states":["closed","open"],
			"faces":{"a":{"frame":"world"}, "b":{"frame":"space:fornost-erain"}}, "leaf":{"kind":"none"}, "opening":{"width":1.1}}
	var inner := WayObject.portal_gate(portal, "b")
	check(WayObject.hangs_leaf(inner, "b") and not WayObject.hangs_leaf(WayObject.portal_gate(portal, "a"), "a"), "Only the playable side receives a portcullis")
	var holder := Node3D.new()
	check(WayLooks.hang_model(null, inner["leaf"]["model"], holder, Transform3D.IDENTITY, true, Vector2(1.1, 2.6), "portcullis", "iron", 1.1), "Portcullis hung")
	var grille := holder.get_child(0) as MeshInstance3D
	var lift := Door.of(grille)
	var shut := lift.transform_at(0.0) * grille.get_aabb()
	var raised := lift.transform_at(lift.open_angle) * grille.get_aabb()
	var plane := Vector3.BACK * TypedRead.num(TypedRead.dict(inner["leaf"], "model"), "at")
	check(plane.z > 0.0 and shut.has_point(Vector3.UP + plane) and raised.position.y > 2.6 and is_equal_approx(raised.get_center().x, shut.get_center().x), "Gate rises clear of the sill without swinging")
	holder.free()
	var box := AABB(Vector3(-3.0, 0.0, -2.0), Vector3(6.0, 5.0, 4.0))
	var door := Vector3(box.get_center().x, box.position.y, box.position.z)
	var stood := Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 0.8), Vector3(12.0, 3.0, -5.0))
	var mark: Array = [stood, door, 1.0]
	var fine: bool = true
	var low: bool = true
	var near_top: float = (stood * Vector3(0.0, box.end.y, 0.0)).y
	for factor: float in [1.0, 0.9, 0.7, 0.56, 0.3]:
		var at: Transform3D = BuildingFront.sized(mark, factor)
		fine = fine and (at * door).is_equal_approx(stood * door)
		low = low and (at * Vector3(0.0, box.end.y, 0.0)).y <= near_top + 0.0001
	check(fine, "the door's foot stays where it stood at every size")
	check(low, "a building's top never rises over its near top")
	check(BuildingFront.sized(mark, 1.0).is_equal_approx(stood), "at 1 the building stands as stood")

func follow_rule() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var house := made_root("100", Vector3(200.0, 0.0, 0.0))
	var tower := made_root("101", Vector3(-200.0, 0.0, 0.0))
	var stood: Transform3D = house.icon.transform
	# a box 10 wide and deep about the icon's own origin, its door's foot at that origin
	var box := AABB(Vector3(-5.0, 0.0, -5.0), Vector3(10.0, 6.0, 10.0))
	house.icon.set_meta(BuildingFront.STRUCTURE_META, [stood, Vector3.ZERO, 1.0, box])
	var tower_stood: Transform3D = tower.icon.transform
	await process_frame
	var roots: Array = [house, tower]
	BuildingFront.hold_structures(roots, dial, Vector3.ZERO, 0.0)
	var far: float = DistanceDial.size_far(dial, DistanceDial.STRUCTURE)
	check(is_equal_approx(house.icon.transform.basis.get_scale().x, stood.basis.get_scale().x * far), "a building far off is at the far size")
	check(house.icon.transform.origin.is_equal_approx(stood.origin), "it is sized about its door")
	check(tower.icon.transform.is_equal_approx(tower_stood), "a model off the dial (a tower) never changes")
	# the figure 4 units past the box's wall (the wall at x 195.5 at near scale 0.9), its door 200 units off
	var beside := Vector3(191.5, 0.0, 0.0)
	BuildingFront.hold_structures(roots, dial, beside, 0.0)
	check(house.icon.transform.is_equal_approx(stood), "the building beside the figure is near in the play view")
	var near: AABB = BuildingFront.near_box(house.icon.get_meta(BuildingFront.STRUCTURE_META), Transform3D.IDENTITY)
	check_eq(BuildingFront.structure_t(dial, near, beside, 0.0), 0.0, "t to the box's nearest point is 0 beside it")
	check_eq(BuildingFront.structure_t(dial, near, beside, 0.6), 0.6, "zoomed out the building beside the figure has t_zoom (no hold)")
	check_eq(BuildingFront.structure_t(dial, near, Vector3.ZERO, 0.0), 1.0, "far off by distance alone t is 1")
	BuildingFront.hold_structures(roots, dial, beside, 1.0)
	check(is_equal_approx(house.icon.transform.basis.get_scale().x, stood.basis.get_scale().x * far), "zoomed right out it shrinks with the trees")
	var moved := Transform3D(Basis.IDENTITY, Vector3(210.0, 1.0, 4.0))
	house.icon.transform = moved
	BuildingFront.hold_structures(roots, dial, Vector3(204.0, 0.0, 0.0), 0.0)
	check(house.icon.transform.is_equal_approx(moved), "a model stood anew is its new near transform")
	house.queue_free()
	tower.queue_free()

func khuzur_portal_rule() -> void:
	var dial: Dictionary = DistanceDial.numbers()
	var khuzur := made_root("15104", Vector3(40.0, 2.0, -30.0))
	khuzur.space = &"space:house-15120"
	var built: bool = HouseKitCrown.build_portal(khuzur.icon, "space:house-15120")
	check(built, "HouseKitCrown.build_portal builds space:house-15120")
	check(khuzur.icon.pieces.size() >= 3, "Khuzur portal has batched wall/timber/roof pieces")
	var panes := khuzur.icon.get_node_or_null("HouseKitWindowPanes") as MeshInstance3D
	check(panes != null and panes in khuzur.icon.pieces, "Khuzur portal's window glass stands among its pieces")
	var plinth := khuzur.icon.get_node_or_null(Placement.FOOT) as MeshInstance3D
	check(plinth != null and Placement.is_foot(plinth), "Khuzur portal has a deep plinth labelled Foot")
	var box: AABB = ModelFooting.bounds(khuzur.icon)
	check(box.position.y >= -0.05 and box.size.x > 10.0 and box.size.y > 6.0, "Khuzur bounds exclude deep plinth and start at floor y=0")
	check(khuzur.icon.has_meta(HouseKitCrown.DOOR_FOOT_META), "Khuzur portal carries DOOR_FOOT_META")
	var door_local: Vector3 = khuzur.icon.get_meta(HouseKitCrown.DOOR_FOOT_META)
	var boards: Array[MeshInstance3D] = []
	var hinges: Dictionary[Vector3, bool] = {}
	var closed := AABB()
	for leaf: MeshInstance3D in khuzur.icon.pieces:
		if not leaf.has_meta(HouseDoor.LEAF):
			continue
		hinges[leaf.transform.origin] = true
		HouseDoor.hang(leaf)
		var bounds := leaf.transform * leaf.get_aabb()
		closed = bounds if boards.is_empty() else closed.merge(bounds)
		boards.append(leaf)
	check(not boards.is_empty() and hinges.size() == DoorwayOpenings.leaves("plank", closed.size.x), "The kit hangs the same number of leaves as the room opening")
	check(is_equal_approx(closed.position.y, door_local.y) and is_equal_approx(closed.get_center().x, door_local.x), "The closed door meets its threshold")
	WayLid.swing_leaves(null, boards, true, false)
	for leaf: MeshInstance3D in boards:
		var open_box := leaf.transform * leaf.get_aabb()
		check(open_box.end.x < door_local.x or open_box.position.x > door_local.x, "The swung leaf clears the threshold centre")
	WayLid.swing_leaves(null, boards, false, false)
	for leaf: MeshInstance3D in boards:
		check(leaf.transform.is_equal_approx(Door.of(leaf).shut_transform()), "The closing leaf returns to its jamb")
	for direction: String in Grid.SIDES:
		var outside := Transform3D(Basis.from_scale(Vector3(0.75, 1, 0.5)), Vector3(15, 2, 33))
		var face := {"dir": direction, "window": {"at": [2.25, -5.0]}}
		var placed := HouseDoor.on_threshold(outside, face, door_local, "north")
		check((placed * door_local).is_equal_approx(outside * Vector3(2.25, 0, 5)), direction + " entrance follows recorded offset and floor")
		check(placed.basis.z.is_equal_approx(RectIndex.side_normal(Grid.SIDES.find(direction))), direction + " entrance faces the way")
	var front: Dictionary = {"width": 10.39, "depth": 8.69}
	var stood: Transform3D = BuildingFront.placed_of(box, Vector3(40.0, 2.0, -30.0), Vector3.BACK, front)
	khuzur.icon.transform = stood
	khuzur.icon.set_meta(BuildingFront.STRUCTURE_META, [stood, door_local, 1.0, box])
	await process_frame
	var door_world_near: Vector3 = khuzur.icon.global_transform * door_local
	var base_scale: float = stood.basis.get_scale().x
	var roots: Array = [khuzur]
	var focus: Vector3 = door_world_near + Vector3(0.0, 0.0, -2.0)
	for zoom: float in [0.0, 0.5, 1.0, 0.0]:
		BuildingFront.hold_structures(roots, dial, focus, zoom)
		var expected_factor: float = DistanceDial.structure_at(dial, zoom)
		var expected_scale: float = base_scale * expected_factor
		var cur_scale: float = khuzur.icon.transform.basis.get_scale().x
		check(is_equal_approx(cur_scale, expected_scale), "Khuzur scales to %.3f at zoom %.1f" % [expected_factor, zoom])
		var door_world: Vector3 = khuzur.icon.global_transform * door_local
		check(door_world.is_equal_approx(door_world_near), "Khuzur door foot stays pinned at zoom %.1f" % zoom)
		check(panes.global_transform.is_equal_approx(khuzur.icon.global_transform), "HouseKitWindowPanes stays locked to Khuzur transform at zoom %.1f" % zoom)
		check(plinth.global_transform.is_equal_approx(khuzur.icon.global_transform), "Khuzur plinth stays locked to Khuzur transform at zoom %.1f" % zoom)
	check(khuzur.icon.transform.is_equal_approx(stood), "Khuzur restores to exact 1.0 near transform")
	khuzur.queue_free()

func made_root(outside: String, at: Vector3) -> LocalSpaceRoot:
	var made := LocalSpaceRoot.new()
	made.entry = {"room": outside, "dir": "north"}
	made.space = StringName("space-" + outside)
	root.add_child(made)
	made.icon = PortalIcon.new()
	made.add_child(made.icon)
	made.icon.transform = Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.9), at)
	return made

func glazed_bays() -> void:
	var item := {"part":"blind_glass", "origin":[-16.0,2.1,8.13], "yaw":0.0, "size":[1.56,1.86,0.1]}
	var plan := {"miniature_ground":[item, item.merged({"part":"window_pane"}, true)]}
	var side := Grid.SIDES.find("south")
	var windows := TypedRead.arr(BuildingIndex.ground_windows(plan, [-1,0]), side)
	check_eq(windows.size(), 1, "The design gives one window even when a pane overlays the glass")
	check(BuildingIndex.ground_windows(plan, [0,0]).is_empty(), "A neighbouring room cannot acquire this window")
	var wide := {"size":[1.5,1.25], "miniature_ground":[item.merged({"origin":[-10.0,2.1,10.13]}, true)]}
	check_eq(TypedRead.arr(BuildingIndex.ground_windows(wide, [0,0]), side).size(), 1, "A larger plan keeps the window on its own wall")
	check(BuildingIndex.ground_windows(wide.merged({"size":[1,1]}, true), [0,0]).is_empty(), "The plan's size says where its walls stand")
	rooms_of_two_sizes(item)
	window_over_two_edges()
	var spans := [{"kind":"wall","from":-8.0,"to":8.0}]
	var gate := [{"kind":"wall","from":-8.0,"to":-0.8}, {"kind":"gate","from":-0.8,"to":8.0}]
	var floor_y := 2.3
	var seats: Array[Vector3] = [Vector3(floor_y,4.6,side)]
	var bases: Array[AABB] = []
	var draw := SideKitDraw.new()
	var wall := {"width":4.0, "height":4.0, "depth":1.0, "piece":"wall_detail"}
	var panes := {}
	var count := 0
	var first_window: Rect2 = windows[0]
	var design_bottom := floor_y + first_window.position.y
	var foot := SideKitDraw.foundation_top(floor_y)
	for pose: Transform3D in SideKitDraw.panel_runs(spans, seats, Vector3.ZERO, floor_y, bases, false):
		var glass := SideKitDraw.bay_glass(pose, Vector3.ZERO, windows, spans)
		if not glass.has_area():
			continue
		count += 1
		var bottom := foot + glass.position.y * pose.basis.y.length() / 4.0
		check(is_equal_approx(bottom, design_bottom), "The glass bottom stays at the design's bottom")
		check(not SideKitDraw.bay_glass(pose, Vector3.ZERO, windows, gate).has_area(), "The whole frame must clear a gate")
		var panel := draw.wall_panel(wall.merged({"glass":glass}))
		check(panel.get_aabb().is_equal_approx(draw.wall_panel(wall).get_aabb()), "The window retains the wall envelope")
		var channels: PackedVector2Array = GpuReadback.arrays(panel, 0)[Mesh.ARRAY_TEX_UV2]
		var glazed := false
		for channel: Vector2 in channels:
			if channel.x < -1.5:
				glazed = true
				panes[channel.x] = true
		check(glazed and channels.has(Vector2(-1,0)) and channels.has(Vector2.ZERO), "Glass, timber and lining share one mesh")
	check_eq(panes.size(), 6, "All six panes survive across a panel joint")
	check_eq(count, 2, "Both halves of a window straddling a panel joint are drawn")

func window_over_two_edges() -> void:
	var near := [{"kind":"wall","from":-8.0,"to":8.0}]
	var far := [{"kind":"wall","from":-2.0,"to":2.0}]
	var reach := near + SideKitDraw.shifted_spans(far, 10.0)
	var windows := [Rect2(7.2, 1.17, 1.56, 1.86)]
	var seats: Array[Vector3] = [Vector3(2.3, 4.6, Grid.SIDES.find("south"))]
	var bases: Array[AABB] = []
	var halves := 0
	for spans: Array in [near, SideKitDraw.shifted_spans(far, 10.0)]:
		for pose: Transform3D in SideKitDraw.panel_runs(spans, seats, Vector3.ZERO, 2.3, bases, false):
			check(not SideKitDraw.bay_glass(pose, Vector3.ZERO, windows, spans).has_area(), "One edge alone does not carry a window across the join")
			if SideKitDraw.bay_glass(pose, Vector3.ZERO, windows, reach).has_area():
				halves += 1
	check_eq(halves, 2, "Two joined edges carry the window between them, each its own part")
	var apart := near + SideKitDraw.shifted_spans(far, 10.5)
	for pose: Transform3D in SideKitDraw.panel_runs(near, seats, Vector3.ZERO, 2.3, bases, false):
		check(not SideKitDraw.bay_glass(pose, Vector3.ZERO, windows, apart).has_area(), "A gap between two edges carries no window")

func window_over_split_side() -> void:
	var split := 4.75
	for side: int in Grid.SIDES.size():
		var pieces := SplitSide.new(side, split)
		var town := MapCatalogue.new()
		for id: String in ["hall", "near"]:
			town.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [5 if id == "hall" else 0, 5, 0],
				"fields": {"terrain": ["INDOORS" if id == "hall" else "CITY"]}, "exits": {}})
		BakedFixture.room_rows(town, {"hall": {"sky": BakedRooms.ROOFED}, "near": {"sky": BakedRooms.OPEN}})
		town.layout.take_grounds({"hall": {"f": 0.0}, "near": {"f": 0.0}})
		town.layout.rects.sizes["hall"] = Vector2(2.0, 2.0)
		town.layout.rects.centres["hall"] = Vector2(5.0, 5.0)
		var ways := BakedEdges.new()
		ways.bake_pieces = pieces
		town.set_meta(BakedEdges.HELD, ways)
		town.set_meta(&"way_records", WayRecords.new())
		var rect := town.layout.rect_of("hall")
		var span := RectIndex.side_span(rect, side)
		var join := RectIndex.stretch_middle(rect, side, Vector2(split, split))
		var offset := (join - RectIndex.stretch_middle(rect, side, span)).dot(Vector3.UP.cross(RectIndex.side_normal(side)))
		var windows := {side: [Rect2(offset - 0.78, 1.17, 1.56, 1.86)]}
		var courses := {}
		var groups := {}
		for key: String in pieces.keys:
			var stretch := pieces.stretch_of(town.layout, key, "hall")
			var half := (stretch.y - stretch.x) * Grid.SIZE * 0.5
			courses[key] = {"spans": [{"kind": "wall", "from": -half, "to": half}], "way": {}}
			groups[key] = {}
		town.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"hall": "hall"}, "sockets": {"hall": Vector2(0.0, 4.15)},
			"finishes": {"hall": {"material": "plaster", "lining": "plaster", "colour": "4e8a4e", "offset": [0.0, 0.0], "windows": windows}}, "courses": courses})
		var tile := Node3D.new()
		SideKitDraw.new().build(pieces, tile, {"groups": groups, "lines": {}, "locals": {}, "tile": Vector4i(0, 0, 1, 1)}, town)
		check_eq(tile.get_child_count(), 2, "Both parts of the %s side have their wall" % Grid.SIDES[side])
		for holder: Node in tile.get_children():
			check_eq(glazed_panels(holder), 1, "The %s side's window across the join is drawn on %s" % [Grid.SIDES[side], holder.name])
		tile.free()

func glazed_panels(holder: Node) -> int:
	var glazed := 0
	for layer: Node in holder.get_children():
		if not layer is MultiMeshInstance3D or not layer.has_meta("house_panels"):
			continue
		var multi := (layer as MultiMeshInstance3D).multimesh
		var channels: PackedVector2Array = GpuReadback.arrays(multi.mesh, 0)[Mesh.ARRAY_TEX_UV2]
		if Array(channels).any(func(channel: Vector2) -> bool: return channel.x < -1.5):
			glazed += multi.instance_count
	return glazed

func rooms_of_two_sizes(glass: Dictionary) -> void:
	var plan := {"rooms": ["nook", "den", "hall"], "size": [0.5, 0.5], "offsets": [[0, 0], [0, -1], [1, -0.5]], "spans": [[1, 1], [1, 1], [1, 2]],
		"miniature_ground": [glass.merged({"origin": [8.0, 2.1, 12.46]}, true)]}
	check_eq(BuildingIndex.room_rect(plan, "nook"), Rect2(-0.25, -0.25, 0.5, 0.5), "The first room lies round its own middle")
	check_eq(BuildingIndex.room_rect(plan, "hall"), Rect2(0.25, -0.75, 0.5, 1.0), "A room of two tiles has their rectangle")
	var side := Grid.SIDES.find("south")
	check_eq(TypedRead.arr(BuildingIndex.ground_windows(plan, [1, -0.5], Vector2(1, 2)), side).size(), 1, "The large room has the window of its wall")
	check(BuildingIndex.ground_windows(plan, [0, -1]).is_empty(), "The small room beside it has not")
	var inner := {"nook": ["east", "south"], "den": ["north", "east"], "hall": ["west"]}
	for room: String in inner:
		var met := Grid.SIDES.filter(func(dir: String) -> bool: return BuildingIndex.room_beyond(plan, room, Grid.SIDES.find(dir)))
		var wanted: Array = inner[room]
		met.sort()
		wanted.sort()
		check_eq(met, wanted, "%s meets the rooms of its own house" % room)

func joined_rooms_fit() -> void:
	var town := hillside_town()
	town.layout.take_grounds({"home": {"f": 0.0}, "hall": {"f": 0.0}, "shed": {"f": 0.0}})
	var places := {"home": Rect2(0.0, -0.5, 0.5, 1.0), "hall": Rect2(-0.5, 0.0, 0.5, 0.5), "shed": Rect2(-0.5, -0.5, 0.5, 0.5)}
	for room: String in places:
		var place: Rect2 = places[room]
		town.layout.rects.sizes[room] = place.size
		town.layout.rects.centres[room] = place.get_center()
		town.layout.rects.scales[room] = 1.0
	var index := BuildingIndex.new()
	index.catalogue = town
	var rooms := ["home", "hall", "shed"]
	var offsets := [[0, 0], [-1, 0.5], [-1, -0.5]]
	var spans := [[1, 2], [1, 1], [1, 1]]
	var tile := Vector2(0.5, 0.5)
	check(index.fits("home", rooms, offsets, tile, spans), "Rooms of a half and two quarter cells take their common house")
	check(not index.fits("home", rooms, offsets, tile), "A design of equal rooms does not fit them")
	check(not index.fits("home", rooms, [[0, 0], [-1, 0.5], [-1, 0.5]], tile, spans), "Nor one whose room lies elsewhere")
	var policy := DiscoveryPolicy.of(town)
	policy.configure(town, {}, true)
	policy.visit("home")
	policy.visit("hall")
	check(index.fits("home", rooms, offsets, tile, spans), "With one of its rooms unknown the common house takes its plan")
	policy.visit("shed")
	check(index.fits("home", rooms, offsets, tile, spans), "With all of them known it does too")

func wall_tile_rule() -> void:
	var floor_y := 2.25
	var foundation_y := floor_y + SurfaceRank.offset(SurfaceRank.Layer.FOUNDATION)
	var level := -1
	var socket := Vector2(floor_y + level * Grid.LEVEL_HEIGHT, 4.15)
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var slide := Vector3.UP.cross(normal).abs() * Vector3(1, 0, -1) * SidePieces.TILE
		var edge := "a:%s|b:%s" % [Grid.SIDES[side], Grid.SIDES[(side + 2) % 4]]
		var window := {"at":[normal.x * Grid.SIZE * 0.5, -normal.z * Grid.SIZE * 0.5],"width":2.5,"height":3.4}
		var way := {"drawer":WayObject.DRAWER, "faces":{"a":{"room":"a","window":window}}}
		var spans := SideKitDraw.course_spans(way, "a")
		var reference: Array[Transform3D] = []
		var frame: Array[AABB] = []
		for sockets: Dictionary in [{"a":socket}, {"a":socket,"b":socket}]:
			var seats := SideKitDraw.wall_seats(edge, sockets, level)
			for bed: float in [floor_y - 8.0, floor_y - 0.25]:
				var actual: Array[Transform3D] = []
				var bases: Array[AABB] = []
				var headers: Array[AABB] = []
				var wall_foot := NAN
				for line: Vector3 in [Vector3.ZERO, slide]:
					for pose: Transform3D in SideKitDraw.panel_runs(spans, seats, line, bed, bases):
						wall_foot = pose.origin.y
						actual.append(pose.translated(-line))
					SideKitDraw.doorway(spans, seats[0], line, window, bed, bases, headers)
				check_eq(actual.size(), 4, edge + " four bays across two tiles")
				check_eq(headers.size(), 3, edge + " one door frame across two tiles")
				check_eq(bases.size(), 5, edge + " one footing for each bay and the threshold")
				check(is_equal_approx(wall_foot, foundation_y), edge + " the wall foot stands on the foundation layer under the floor")
				for base: AABB in bases:
					check(is_equal_approx(base.position.y, bed) and is_equal_approx(base.end.y, foundation_y), edge + " the foundation fills the gap to ground and stops on its layer under the floor")
				if reference.is_empty():
					reference = actual
					frame = headers
				check(actual == reference and headers == frame, edge + " grade and adjacent room type cannot move either face or its doorway")

func ground_frame_rule() -> void:
	var town := hillside_town()
	town.layout.take_grounds({"home": {"f": 0.0}, "lane": {"f": 0.0}})
	town.layout.rects.sizes["home"] = Vector2(2.0, 1.0)
	town.layout.rects.centres["home"] = Vector2(1.5, 0.0)
	town.layout.rects.centres["lane"] = Vector2(1.0, 1.0)
	town.set_meta(BakedEdges.HELD, BakedEdges.new())
	town.set_meta(&"way_records", WayRecords.new())
	var wall := {"spans": [{"kind": "wall", "from": -8.0, "to": 8.0}], "way": {}}
	var beam := {"key": "north/rail", "part": "sill_beam", "shape": "box", "role": "exterior", "origin": [0.0, 1.0, 0.0], "size": [30.0, 0.3, 0.3], "material": "timber"}
	var plan := {"family": "timber_house", "miniature_ground": [beam], "frames": {"home": {"north": {"way": [], "out": 0.0, "rows": [0]}}}}
	town.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"home": "home"}, "sockets": {"home": Vector2(0.0, 4.6)},
		"finishes": {"home": {"material": "plank", "lining": "plaster", "colour": "4e8a4e", "offset": [0.0, 0.0], "plan": plan}},
		"courses": {NorthInTwoParts.WAY: wall, NorthInTwoParts.PAST: wall}})
	var tile := Node3D.new()
	SideKitDraw.new().build(NorthInTwoParts.new(), tile, {"groups": {NorthInTwoParts.WAY: {}, NorthInTwoParts.PAST: {}}, "lines": {}, "locals": {}}, town)
	check_eq(tile.get_child_count(), 2, "Both parts of the side have their wall")
	var framed: Array[Node] = tile.get_children().filter(func(holder: Node) -> bool: return holder.has_node("GroundFrame"))
	check_eq(framed.size(), 1, "A side in two parts has one ground frame")
	if not framed.is_empty():
		var frame := framed[0].get_node("GroundFrame") as MeshInstance3D
		check(absf(frame.get_aabb().get_center().x - 1.5 * Grid.SIZE) < 0.01, "The ground frame stands on the middle of the house, not of the part that holds it")
	tile.free()

class RingSide extends SidePieces:
	const EDGE: String = "lane:north|"

	func _init() -> void:
		loaded = true
		edges = [EDGE]
		edge_index = {EDGE: 0}
		closed = PackedByteArray([1])
		_walls = PackedInt32Array([-1])

func wall_rows(poses: Array[Transform3D]) -> PackedFloat32Array:
	var rows := PackedFloat32Array()
	for pose: Transform3D in poses:
		rows.append_array(PackedFloat32Array([pose.basis.x.x, pose.basis.y.x, pose.basis.z.x, pose.origin.x,
			pose.basis.x.y, pose.basis.y.y, pose.basis.z.y, pose.origin.y, pose.basis.x.z, pose.basis.y.z, pose.basis.z.z, pose.origin.z]))
	return rows

func ring_side_one_inner_face() -> void:
	var town := hillside_town()
	town.set_meta(BakedEdges.HELD, BakedEdges.new())
	town.set_meta(&"way_records", WayRecords.new())
	town.derived_set(BuildingIndex.PLANS, &"current", {"owners": {}, "sockets": {}, "finishes": {}, "courses": {}})
	var pieces := RingSide.new()
	var frame := town.layout.frame_of("lane")
	pieces.ring_faces = {RingSide.EDGE: [RingSide.EDGE, false, str(frame)]}
	var normal := RectIndex.side_normal(1)
	var along := Vector3.UP.cross(normal)
	var centre := RectIndex.room_transform(town.layout, "lane", frame).origin
	var seat := centre + normal * (Grid.SIZE * 0.5 + 1.0) - Vector3.UP * 1.0
	var kit := SideKitDraw.new()
	var groups: Dictionary = {}
	for which: int in 2:
		var file := "house_parts/tharbad/city-wall-%s" % ["a", "b"][which]
		var facts := {"path": "res://assets/%s.glb" % file, "own": [1.0, 1.0, 1.0]}
		var poses: Array[Transform3D] = []
		for module: int in range(which, 4, 2):
			poses.append(Transform3D(Basis.IDENTITY, seat + along * (-6.0 + 4.0 * module)))
		var rows := wall_rows(poses)
		groups["kit:" + file] = ["kit:" + file, [], 0, poses.size(), rows, 0.0, Rect2(), true, facts]
	var tile := Node3D.new()
	SideKitDraw.new().build(pieces, tile, {"groups": {RingSide.EDGE: groups}, "lines": {}, "locals": {}, "tile": Vector4i(1, 0, 0, 0)}, town)
	var faces: Array[MultiMeshInstance3D] = []
	for holder: Node in tile.get_children():
		for layer: Node in holder.get_children():
			if str(layer.name).begins_with("InnerFace") and layer is MultiMeshInstance3D:
				faces.append(layer as MultiMeshInstance3D)
	var laid: int = 0
	for layer: MultiMeshInstance3D in faces:
		laid += layer.multimesh.instance_count
	check_eq(faces.size(), 2, "A ring side of city-wall-a and city-wall-b has its inner face in one set of two layers, not one set for each wall")
	check_eq(laid, roundi(Grid.SIZE / SideKitDraw.FACE_LONG), "Its inner face is laid once along the room, %d stones" % roundi(Grid.SIZE / SideKitDraw.FACE_LONG))
	tile.free()

func paving_under_stone_only() -> void:
	var town := hillside_town()
	var pieces := RingSide.new()
	var normal := RectIndex.side_normal(1)
	var centre := RectIndex.room_transform(town.layout, "lane", town.layout.frame_of("lane")).origin
	var size := normal.abs() * 0.8 + Vector3.UP.cross(normal).abs() * 16.0 + Vector3.UP * 5.0
	var run := AABB(centre + normal * (Grid.SIZE * 0.5 + 2.2) + Vector3.UP * 1.5 - size * 0.5, size)
	var holder := Node3D.new()
	for kind: String in ["", "stone", "palisade", "fence", "low_wall"]:
		pieces.set(&"ring_rows", {} if kind.is_empty() else {RingSide.EDGE: [kind, "", false, true, "", ""]})
		var apron := SideKitDraw.new().pave_wall(town, RingSide.EDGE, Vector4i(1, 0, 0, 0), run, holder, [], pieces)
		check_eq(apron.has_volume(), kind in ["", "stone"], "Only masonry standing out of a room is paved up to, not a ring side of kind '%s'" % kind)
	holder.free()

func board_rule() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	preload("res://src/runtime/rooms/room_ceiling.gd").build_timber(tool, {"kind": "timber", "edge": 4.15, "hole": Rect2(), "variant": 1})
	var data := GpuReadback.arrays(GpuReadback.made(tool), 0)
	var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
	var grain: PackedVector2Array = data[Mesh.ARRAY_TEX_UV]
	var boards := 0
	var supported := true
	for i: int in points.size():
		if grain[i].x < 0.5:
			continue
		boards += 1
		var x := absf(points[i].x)
		if minf(absf(x - 2.0), minf(absf(x - 6.0), absf(x - 8.0))) > 0.01:
			supported = false
	check(boards > 0 and supported, "Ceiling board ends rest on beams or walls")

func house_row_town(pieces: HouseRow) -> MapCatalogue:
	var town := MapCatalogue.new()
	var plots := {"home": [1, 1], "inn": [2, 1], "lane": [1, 0], "road": [2, 0], "yard": [1, 2], "garth": [2, 2], "alley": [0, 1], "croft": [3, 1]}
	var skies := {}
	var floors := {}
	for id: String in plots:
		var house := id in ["home", "inn"]
		var plot: Array = plots[id]
		town.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [plot[0], plot[1], 0],
			"fields": {"terrain": ["INDOORS" if house else "CITY"]}, "exits": {}})
		skies[id] = {"sky": BakedRooms.ROOFED if house else BakedRooms.OPEN}
		floors[id] = {"f": 0.0}
	BakedFixture.room_rows(town, skies)
	town.layout.take_grounds(floors)
	var ways := BakedEdges.new()
	ways.bake_pieces = pieces
	town.set_meta(BakedEdges.HELD, ways)
	town.set_meta(&"way_records", WayRecords.new())
	var rows := [{"key": "south/sill", "part": "sill_beam", "shape": "box", "role": "plain", "origin": [0.0, 0.15, 8.31], "size": [15.0, 0.3, 0.3], "material": "timber"},
		{"key": "south/rail", "part": "top_rail", "shape": "box", "role": "plain", "origin": [0.0, 4.04, 8.48], "size": [15.0, 0.22, 0.04], "material": "timber"}]
	var plan := {"family": "timber_house", "miniature_ground": rows, "frames": {"home": {"south": {"way": [], "out": HouseKitCrown.PROUD, "rows": [0, 1]}}}}
	var finishes := {"home": {"material": "plaster", "lining": "plaster", "colour": "4e8a4e", "offset": [0.0, 0.0], "plan": plan},
		"inn": {"material": "plaster", "lining": "plaster", "colour": "8a4e4e", "offset": [0.0, 0.0]}}
	var courses := {}
	for key: String in house_walls(pieces):
		courses[key] = {"spans": [{"kind": "wall", "from": -8.0, "to": 8.0}], "way": {}}
	town.derived_set(BuildingIndex.PLANS, &"current", {"owners": {"home": "home", "inn": "inn"},
		"sockets": {"home": Vector2(0.0, 4.15), "inn": Vector2(0.0, 4.15)}, "finishes": finishes, "courses": courses})
	return town

func house_walls(pieces: HouseRow) -> Array[String]:
	var walls: Array[String] = []
	for key: String in pieces.edges:
		if pieces.draws(key) and key != HouseRow.STREET:
			walls.append(key)
	return walls

func house_row(pieces: HouseRow, town: MapCatalogue, draw: SideKitDraw, at := Vector4i.ZERO) -> Node3D:
	var groups := {}
	for key: String in house_walls(pieces):
		groups[key] = {}
	var tile := Node3D.new()
	draw.build(pieces, tile, {"groups": groups, "lines": {}, "locals": {}, "tile": at}, town)
	return tile

func house_row_rule() -> void:
	var pieces := HouseRow.new()
	var town := house_row_town(pieces)
	var finishes := BuildingIndex.resolved(town, "finishes")
	var draw := SideKitDraw.new()
	var tile := house_row(pieces, town, draw)
	var walls: Dictionary[String, Node3D] = {}
	for key: String in house_walls(pieces):
		walls[key] = tile.get_child(walls.size()) as Node3D
	corners_closed_once(tile, walls)
	timbers_stand_proud(walls[HouseRow.FRONT])
	var fronts: Array[ShaderMaterial] = []
	for key: String in [HouseRow.FRONT, HouseRow.INN_FRONT]:
		var room := key.get_slice(":", 0)
		var own := draw.wall_finish(key, {room: TypedRead.dict(finishes, room)})
		var drawn := (walls[key].get_node("HousePanels") as MultiMeshInstance3D).material_override as ShaderMaterial
		check(drawn.get_shader_parameter("exterior") == true and drawn.get_shader_parameter("outer_tint") == own.get_shader_parameter("outer_tint")
			and drawn.get_shader_parameter("outer_paint") == own.get_shader_parameter("outer_paint"), room + " shows its own finish to the street")
		fronts.append(drawn)
	check(fronts[0] != fronts[1], "Two houses of different finish do not share one front")
	tile.free()

func corners_closed_once(tile: Node3D, walls: Dictionary[String, Node3D]) -> void:
	var whole := whole_post()
	var corners := {"the house beside the borrowed side, at the front": [Vector2(8, -8), 1], "the same house at the back": [Vector2(8, -24), 1],
		"its neighbour's free end, at the front": [Vector2(40, -8), 1], "and at the back": [Vector2(40, -24), 1],
		"the shared front": [Vector2(24, -8), 0], "the shared back": [Vector2(24, -24), 0]}
	for said: String in corners:
		var corner: Vector2 = corners[said][0]
		check_eq(post_at(tile, corner).size(), whole * int(corners[said][1]), "Posts of a corner, " + said)
	check(walls[HouseRow.FRONT].has_node("CornerPost") and walls[HouseRow.BACK].has_node("CornerPost"), "The walls that stand close the corners of the side another edge lays")
	var ends: Array[float] = []
	for key: String in [HouseRow.FRONT, HouseRow.INN_FRONT]:
		var layer := walls[key].get_node("HousePanels") as MultiMeshInstance3D
		var box := AABB()
		for pose: Transform3D in BatchPoses.of(layer):
			var panel := pose * layer.multimesh.mesh.get_aabb()
			box = panel if not box.has_volume() else box.merge(panel)
		ends.append(box.end.x if key == HouseRow.FRONT else box.position.x)
	check(ends[0] >= ends[1] - 0.001, "Two fronts in one line meet without a gap")

func whole_post() -> int:
	var one: Array[AABB] = []
	var bases: Array[AABB] = []
	SideKitDraw.corner_blocks(Vector3.ZERO, Vector3.ZERO, 4.15, 0.0, true, bases, one)
	var post := Node3D.new()
	HouseKitCrown.add_course(post, "CornerPost", one, HouseScans.material_for("timber"))
	var whole := points_of(post.get_child(0) as MeshInstance3D).size()
	post.free()
	return whole

func post_at(tile: Node3D, corner: Vector2) -> PackedVector3Array:
	var near := PackedVector3Array()
	for node: Node in tile.find_children("CornerPost*", "MeshInstance3D", true, false):
		for point: Vector3 in points_of(node as MeshInstance3D):
			if Vector2(point.x, point.z).distance_to(corner) < 2.0:
				near.append(point)
	return near

func lent_corner_rule() -> void:
	var front := Vector2(8, -8)
	var back := Vector2(8, -24)
	var whole := whole_post()
	var pivot := Vector2(8.5, 7.5)
	var spans := {
		"a street wall open at the front": [[{"kind": "gate", "from": -8.0, "to": -7.5}, {"kind": "wall", "from": -7.5, "to": 8.0}], 0, 1],
		"a street wall open at the back": [[{"kind": "wall", "from": -8.0, "to": 7.5}, {"kind": "gate", "from": 7.5, "to": 8.0}], 1, 0],
		"a street wall with its gate in the middle": [[{"kind": "wall", "from": -8.0, "to": -2.0}, {"kind": "gate", "from": -2.0, "to": 2.0}, {"kind": "wall", "from": 2.0, "to": 8.0}], 1, 1]}
	for said: String in spans:
		var row := TypedRead.arr(spans, said)
		var pieces := HouseRow.new()
		pieces.lay_street(TypedRead.arr_of(row[0]))
		var tile := house_row(pieces, house_row_town(pieces), SideKitDraw.new())
		check_eq(post_at(tile, front).size(), whole * TypedRead.int_val(row[1]), "Posts at the front corner beside " + said)
		check_eq(post_at(tile, back).size(), whole * TypedRead.int_val(row[2]), "Posts at the back corner beside " + said)
		tile.free()
	var stood := {"the street's own": [HouseRow.STREET, 0], "one of the front the house's panels replace": [HouseRow.FRONT, 1]}
	for said: String in stood:
		var row := TypedRead.arr(stood, said)
		var pieces := HouseRow.new()
		pieces.stand_post(str(row[0]), Vector2i.ZERO, pivot, 4.4)
		var tile := house_row(pieces, house_row_town(pieces), SideKitDraw.new())
		check_eq(post_at(tile, front).size(), whole * TypedRead.int_val(row[1]), "House posts where the bake has a post, " + said)
		check_eq(post_at(tile, back).size(), whole, "The corner without a baked post keeps the house's, " + said)
		tile.free()
	var low := HouseRow.new()
	low.stand_post(HouseRow.STREET, Vector2i.ZERO, pivot, 3.8)
	var capped := house_row(low, house_row_town(low), SideKitDraw.new())
	var reach := reach_of(post_at(capped, front))
	check(absf(reach.x - 3.8) < 0.1 and absf(reach.y - 4.15) < 0.001, "Over a street post lower than the wall the house's post begins where that one ends")
	capped.free()

func reach_of(points: PackedVector3Array) -> Vector2:
	var reach := Vector2(INF, -INF)
	for point: Vector3 in points:
		reach = Vector2(minf(reach.x, point.y), maxf(reach.y, point.y))
	return reach

func known_corner_rule() -> void:
	var front := Vector2(8, -8)
	var whole := whole_post()
	var open_front := [{"kind": "gate", "from": -8.0, "to": -7.5}, {"kind": "wall", "from": -7.5, "to": 8.0}]
	var closed_front := [{"kind": "wall", "from": -8.0, "to": 8.0}]
	for row: Array in [["as high as the wall", closed_front, 4.4, 0], ["lower than the wall", closed_front, 3.8, 1], ["beside a gate at the corner", open_front, 4.4, 0]]:
		var said := str(row[0])
		var pieces := HouseRow.new()
		pieces.lay_street(TypedRead.arr_of(row[1]))
		pieces.stand_post(HouseRow.STREET, Vector2i.ZERO, Vector2(8.5, 7.5), TypedRead.num_of(row[2]))
		var town := house_row_town(pieces)
		var policy := DiscoveryPolicy.of(town)
		policy.configure(town, {}, true)
		policy.visit("home")
		pieces.forget_lit()
		var before := house_row(pieces, town, SideKitDraw.new())
		var unknown := post_at(before, front)
		check_eq(unknown.size(), whole, "The street unknown, the house closes its corner itself, a street post " + said)
		check(absf(reach_of(unknown).x) < 0.1 and absf(reach_of(unknown).y - 4.15) < 0.001, "From its floor to the top of its wall, a street post " + said)
		policy.visit("lane")
		pieces.forget_lit()
		check(not SideKitDraw.outdated(before, town), "A visit elsewhere builds nothing again, a street post " + said)
		policy.visit("alley")
		pieces.forget_lit()
		check(SideKitDraw.outdated(before, town), "The street known, the house's tile is built again, a street post " + said)
		before.free()
		var after := house_row(pieces, town, SideKitDraw.new())
		var known := post_at(after, front)
		check_eq(known.size(), whole * TypedRead.int_val(row[3]), "The street known, its own post closes the corner as far as it reaches, " + said)
		check(known.is_empty() or absf(reach_of(known).x - TypedRead.num_of(row[2])) < 0.1, "And the house's post begins where it ends, " + said)
		check(not SideKitDraw.outdated(after, town), "And nothing is built twice, a street post " + said)
		after.free()

func every_corner_rule() -> void:
	var whole := whole_post()
	var front := Vector2(40, -8)
	var back := Vector2(40, -24)
	var spot := Vector2(40.5, 7.5)
	for row: Array in [["as high as the wall", 4.4, 0.0, 1.3, 0], ["from below the floor", 4.4, -0.5, 1.3, 0], ["lower than the wall", 3.8, 0.0, 1.3, 1],
			["that begins above the floor", 6.8, 0.46, 1.3, 1], ["thinner than the wall", 4.4, 0.0, 0.65, 1]]:
		var said := str(row[0])
		var pieces := HouseRow.new()
		pieces.stand_post(HouseRow.STREET, Vector2i.ZERO, spot, TypedRead.num_of(row[1]), TypedRead.num_of(row[2]), TypedRead.num_of(row[3]))
		var tile := house_row(pieces, house_row_town(pieces), SideKitDraw.new())
		var post := post_at(tile, front)
		check_eq(post.size(), whole * TypedRead.int_val(row[4]), "House posts at a corner of its own walls beside a baked post " + said)
		check_eq(post_at(tile, back).size(), whole, "The other corner keeps the house's, beside a baked post " + said)
		if not post.is_empty():
			var foot := TypedRead.num_of(row[1]) if said == "lower than the wall" else 0.0
			check(absf(reach_of(post).x - foot) < 0.1 and absf(reach_of(post).y - 4.15) < 0.001, "The house's post closes what is left open by a baked post " + said)
		tile.free()
	var upstairs := HouseRow.new()
	var town := house_row_town(upstairs)
	check(SideKitDraw.lays_baked(upstairs, town, HouseRow.STREET), "A street's post counts")
	town.layout.lifted.subs["alley"] = 1
	check(not SideKitDraw.lays_baked(upstairs, town, HouseRow.STREET), "A post of a storey shown only to who stands in it does not")

func corner_tile_rule() -> void:
	for side: int in Grid.SIDES.size():
		for next: int in [(side + 1) % 4, (side + 3) % 4]:
			var held := 0
			for x: int in range(-1, 3):
				for y: int in range(-1, 3):
					if SideKitDraw.tile_holds(Vector3(1 - x, 0, y - 1) * SidePieces.TILE, next):
						held += 1
			check_eq(held, 1, "A corner on the border of four tiles belongs to one, %s to %s" % [Grid.SIDES[side], Grid.SIDES[next]])
	var pieces := HouseRow.new()
	pieces.stand_post(HouseRow.STREET, Vector2i(1, 0), Vector2(0.5, 31.5), 4.4)
	check_eq(pieces.posts_near(Vector4i.ZERO, Vector3(SidePieces.TILE, 0, -32), JoinedWalls.PIER_REACH).size(), 1, "A baked post past the tile's border is seen from this side")
	check_eq(pieces.posts_near(Vector4i(0, 0, 1, 0), Vector3(0, 0, -32), JoinedWalls.PIER_REACH).size(), 1, "And from its own")

func border_corner_rule() -> void:
	var whole := whole_post()
	var alley_post := Vector2(0.5, SidePieces.TILE - 0.5)
	for baked: bool in [false, true]:
		var pieces := HouseRow.new()
		if baked:
			pieces.stand_post(HouseRow.STREET, Vector2i(1, 0), alley_post, 4.4)
		var town := house_row_town(pieces)
		var ids: Array = town.room_table.ids()
		for id: String in ids:
			town.layout.rects.centres[id] = town.layout.centre_of(id) + Vector2(3.5, 3.5)
			RectIndex.enter(town.layout.index_of(MapLayout.WORLD), id, town.layout.cells_under(id))
		var found := 0
		for x: int in 2:
			for y: int in 2:
				var tile := house_row(pieces, town, SideKitDraw.new(), Vector4i(0, 0, x, y))
				found += post_at(tile, Vector2(1 - x, y - 1) * SidePieces.TILE).size()
				tile.free()
		check_eq(found, 0 if baked else whole, "A corner where four tiles meet has one post over all of them, a baked one there: %s" % baked)
		check_eq(pieces.tiles_of_room("alley").has(Vector4i(0, 0, 1, 1)), baked, "The tile that holds the corner follows the room whose post stands past its border")

func planned_face_rule() -> void:
	var draw := SideKitDraw.new()
	var wall := {"width": 4.0, "height": 4.0, "depth": 1.0, "piece": "wall_detail"}
	var field := SideKitDraw.FIELD * 0.5 - HouseKitCrown.LAP_STEP
	for framing: Array in [["planned"], ["battens", "planned"], ["stud", "mid_rail", "brace", "planned"]]:
		for glass: Rect2 in [Rect2(), Rect2(-0.5, 1.4, 1.0, 1.2)]:
			var faces := outward_faces(GpuReadback.arrays(draw.wall_panel(wall.merged({"framing": framing, "glass": glass})), 0), Transform3D.IDENTITY)
			for face: float in faces:
				for timber: float in [HouseKitCrown.PROUD, 0.5]:
					check(absf(face - timber) > HouseKitCrown.LAP_STEP * 0.5, "A wall behind planned timbers has no face in their plane at %.2f" % timber)
			check(faces.keys().any(func(face: float) -> bool: return absf(face - field) < 0.002), "The plaster stands one lap behind the timbers")
	var spans := [{"kind": "wall", "from": -8.0, "to": -2.0}, {"kind": "gate", "from": -2.0, "to": 2.0}, {"kind": "wall", "from": 2.0, "to": 8.0}]
	for side: int in Grid.SIDES.size():
		var normal := RectIndex.side_normal(side)
		var bases: Array[AABB] = []
		var headers: Array[AABB] = []
		SideKitDraw.doorway(spans, Vector3(0.0, 4.15, side), Vector3.ZERO, {"width": 2.5, "height": 3.4}, 0.0, bases, headers)
		check_eq(headers.size(), 3, "A doorway has two jambs and a lintel")
		for header: AABB in headers:
			var slim := SideKitDraw.slimmed(header, normal)
			var middle := slim.get_center().dot(normal)
			var half := slim.size.dot(normal.abs()) * 0.5
			check(absf(middle + half - field) < 0.0001 and absf(middle - half + SideKitDraw.FIELD * 0.5) < 0.0001, "The doorway's fill lies in the plaster's planes, " + Grid.SIDES[side])
			var held := SideKitDraw.behind_frame(header, Vector3.ZERO, normal)
			var along := Vector3.UP.cross(normal).abs()
			var from := held.position.dot(along)
			var to := held.end.dot(along)
			var lap := HouseKitCrown.LAP_STEP
			if absf(from + to) < 0.001:
				check(absf(held.position.y - (3.4 + lap)) < 0.0001, "The fill over a planned door stands one lap over the lintel's underside, " + Grid.SIDES[side])
			else:
				check(absf(minf(absf(from), absf(to)) - (1.25 + lap)) < 0.0001, "The fill beside a planned door stands one lap behind the jamb's cheek, " + Grid.SIDES[side])
				check(absf(maxf(absf(from), absf(to)) - 2.0) < 0.0001, "The fill still meets the wall beside it, " + Grid.SIDES[side])
				check(absf(held.end.y - (3.4 + lap)) < 0.0001, "The fill beside a planned door still meets the fill over it, " + Grid.SIDES[side])

func timbers_stand_proud(wall: Node3D) -> void:
	var frame := wall.get_node("GroundFrame") as MeshInstance3D
	var layer := wall.get_node("HousePanels") as MultiMeshInstance3D
	var timbers := outward_faces(frame.mesh.surface_get_arrays(0), Transform3D.IDENTITY)
	var panels := {}
	for pose: Transform3D in BatchPoses.of(layer):
		panels.merge(outward_faces(GpuReadback.arrays(layer.multimesh.mesh, 0), pose))
	for depth: float in [8.46, 8.50]:
		check(timbers.keys().any(func(timber: float) -> bool: return absf(timber - depth + Grid.SIZE) < 0.002), "A planned timber stands at its plan's depth %.2f, as its sign does" % depth)
	check(timbers.size() >= 2 and panels.size() >= 2, "Both the planned timbers and the wall have faces to the street")
	for timber: float in timbers:
		for panel: float in panels:
			check(absf(timber - panel) > HouseKitCrown.LAP_STEP * 0.5, "A planned timber at %.3f does not lie in the wall's face at %.3f" % [timber, panel])

func outward_faces(arrays: Array, pose: Transform3D) -> Dictionary:
	var planes := {}
	var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	for i: int in vertices.size():
		if (pose.basis * normals[i]).normalized().z > 0.99:
			planes[snappedf((pose * vertices[i]).z, 0.001)] = true
	return planes

func points_of(piece: MeshInstance3D) -> PackedVector3Array:
	return GpuReadback.arrays(piece.mesh, 0)[Mesh.ARRAY_VERTEX]

func house_wall_rule() -> void:
	board_rule()
	var shape := [{"kind":"wall", "from":-8, "to":-2}, {"kind":"gate", "from":-2, "to":2}, {"kind":"wall", "from":2, "to":8}]
	var corner_foot := SurfaceRank.offset(SurfaceRank.Layer.FOUNDATION)
	for sign_x: int in [-1, 1]:
		var moved := RoomBuild.located_spans(shape, {"dir":"east", "window":{"at":[8, 4 * sign_x]}})
		check(moved[1]["from"] == -2 - sign_x * 4 and moved[2]["from"] == 2 - sign_x * 4 and shape[1]["from"] == -2, "An offset arch leaves the shared centred shape intact")
		for sign_z: int in [-1, 1]:
			var outward := Vector3(sign_x, 0, sign_z)
			for timber: bool in [true, false]:
				var blocks: Array[AABB] = []
				var posts: Array[AABB] = []
				SideKitDraw.corner_blocks(Vector3.ZERO, outward, 3.0, 1.4, timber, blocks, posts)
				check(is_equal_approx(blocks[0].end.y, corner_foot), "The corner foundation stops on its layer under the floor")
				var solids := blocks + posts
				for y: float in [-1.39, corner_foot + 0.005, 0.1, 1.5, 2.98]:
					var point := outward * 0.49 + Vector3.UP * y
					check(solids.any(func(box: AABB) -> bool: return box.has_point(point)), "Corner closes the outer quarter down to grade")
				var foot_point := outward * 0.49 + Vector3.UP * (corner_foot + 0.005)
				check(solids.any(func(box: AABB) -> bool: return box.has_point(foot_point)), "The corner's foot meets its foundation with no gap")
				check(posts.is_empty() != timber and not solids.any(func(box: AABB) -> bool: return box.has_point(-outward * 0.5 + Vector3.UP)), "Corner keeps the inside lining clear")
	var fence := Node3D.new()
	SideKitDraw.yard_fence(fence, Vector3.ZERO, Vector3.RIGHT, 3.65, 1.0)
	var limits := MapProps.extent_of(fence)
	check(limits.position.y < -1.0 and limits.end.y > 3.6 and is_equal_approx(limits.size.z, Grid.SIZE), "The boundary spans both street grades")
	check(fence.has_node("FenceBoards"), "a closed yard keeps its boards")
	fence.free()
	var market_fence := Node3D.new()
	SideKitDraw.yard_fence(market_fence, Vector3.ZERO, Vector3.RIGHT, 1.75, 0.0, 8.0, Callable(), true)
	check(market_fence.has_node("FencePosts") and market_fence.has_node("FenceRails"),
		"Mill Road has a post and rail fence")
	for course: MeshInstance3D in market_fence.get_children():
		var surface := GpuReadback.triangles(course.mesh)
		var eye := Vector3(0, 1.4, 0)
		check(surface.intersect_segment(eye + Vector3.LEFT, eye + Vector3.RIGHT).is_empty(),
			"the market remains visible through the posts")
	market_fence.free()
	var short := Node3D.new()
	SideKitDraw.yard_fence(short, Vector3.ZERO, Vector3.RIGHT, 3.65, 1.0, 5.0)
	check(is_equal_approx(MapProps.extent_of(short).size.z, 10.0), "A fence ends with the stretch it stands on")
	short.free()
	house_brow()
	for left: bool in [true, false]:
		var oak := MeshInstance3D.new()
		WayLooks.plank_detail(oak, 1.25, 2.4, left)
		for piece: String in ["Planks", "Straps", "Rivets"]:
			check(oak.has_node(piece), piece + " moves with the leaf")
		var fittings := MapProps.extent_of(oak)
		check(fittings.size.x <= 1.251 and fittings.size.z <= 0.121 and fittings.size.y <= 2.401, "Planks and ironwork keep the leaf envelope")
		oak.free()
	var gate_model := HouseKitCrown.gate_model("3373:north|3855:south")
	var bars := int(gate_model.get("bars", 0))
	check(bars >= 2 and HouseKitCrown.gate_model("120214:west|120219:east").is_empty(), "Only the planned city gate gets reinforced bars")
	if bars >= 2:
		var iron := WallKits.iron_gate_leaf()
		var grille := HouseKitCrown.ironwork(iron.size, bars)
		check(grille.get_aabb().size.is_equal_approx(iron.size), "The ironwork retains the paired leaf size and pivot reach")
	var draw := SideKitDraw.new()
	var pose := PackedFloat32Array([1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0.5, 0])
	var wall := {"width":4.0, "height":4.15, "depth":0.5, "piece":"wall"}
	var meshes := {"outer":wall, "gate":{"piece":"gate"}}
	var groups := {"a":["outer", [], 0, 1, pose], "b":["inner:lining", [], 0, 1, pose], "c":["gate", [], 0, 1, pose]}
	check(SideKitDraw.paired_panels(groups, meshes), "Two finishes at one support share a panel")
	check(not SideKitDraw.panel_facts(meshes["gate"]), "A doorway must retain its opening")
	var panel := draw.wall_panel(wall)
	var braced := draw.wall_panel(wall.merged({"piece":"wall_detail"}, true))
	check(braced != panel and braced.get_aabb().is_equal_approx(panel.get_aabb()), "A braced bay uses the same measured wall envelope")
	var brace_points: PackedVector3Array = GpuReadback.arrays(braced, 0)[Mesh.ARRAY_VERTEX]
	for hand: float in [-1.0, 1.0]:
		var bearing := PackedFloat32Array()
		var shoulder := PackedFloat32Array()
		for point: Vector3 in brace_points:
			if not is_equal_approx(point.z, 0.99) or point.x * hand < 0:
				continue
			if is_equal_approx(point.y, 4.15 - 0.16):
				bearing.append(point.x)
			if is_equal_approx(absf(point.x), 0.08):
				shoulder.append(point.y)
		bearing.sort()
		shoulder.sort()
		check(bearing.size() >= 2 and bearing[-1] - bearing[0] > 0.2, "Brace bears flat against the underside of the rail")
		check(shoulder.size() >= 2 and shoulder[-1] - shoulder[0] > 0.2, "Brace seats against the full post shoulder")
	var box_pose := BatchPoses.from_rows(pose, 0)
	for style: Array in [[], ["battens"], ["stud"], ["stud","mid_rail"], ["stud","mid_rail","brace"]]:
		var variant_panel := draw.wall_panel(wall.merged({"framing":style}, true))
		check(variant_panel.get_aabb().is_equal_approx(panel.get_aabb()), "The plan can change its timber without moving the wall")
	var panel_box := box_pose * panel.get_aabb()
	check(panel_box.position.is_equal_approx(Vector3(-2, 0, -0.5)) and panel_box.end.is_equal_approx(Vector3(2, 4.15, 0.5)), "One panel spans both half walls at their original bearing")
	var sockets := {"a":Vector2(2.3, 4.6), "b":Vector2(2.3, 4.6)}
	var seats := SideKitDraw.wall_seats("a:north|b:south", sockets, 0)
	check_eq(seats.size(), 1, "A partition on one floor has one support")
	var bases: Array[AABB] = []
	var panel_spans := [{"from":-8.0, "to":-2.0, "kind":"wall"}, {"from":-2.0, "to":2.0, "kind":"gate"}, {"from":2.0, "to":8.0, "kind":"wall"}]
	var storey_foot := 2.3 + SurfaceRank.offset(SurfaceRank.Layer.FOUNDATION)
	var unit := AABB(Vector3(-0.5, 0, -0.5), Vector3.ONE)
	for ground: float in [-1.0, 2.3, 7.65]:
		var panels := SideKitDraw.panel_runs(panel_spans, seats, Vector3.ZERO, ground, bases, false)
		check_eq(panels.size(), 4, "One run either side of the opening")
		for placed: Transform3D in panels:
			var box := placed * unit
			check(is_zero_approx(box.get_center().z), "A raised terrain tier cannot push the wall outside the plot")
			check(box.end.x <= -2.0 or box.position.x >= 2.0, "The wall leaves the passage free")
			check(is_equal_approx(box.position.y, storey_foot) and is_equal_approx(box.end.y, 6.9), "The uphill wall and downhill wall have one foot and ceiling")
	check_eq(bases.size(), 4, "Only exposed foundations get masonry")
	check(is_equal_approx(bases[0].position.y, -1.0) and is_equal_approx(bases[0].end.y, storey_foot), "The foundation fills the gap to the downhill ground and stops on its layer under the floor")
	var doorway := {"room":"a","window":{"at":[0,-8],"width":2.75,"height":3.4}}
	var side_record := {"drawer":"way_object","faces":{"a":doorway}}
	var course := SideKitDraw.course_spans(side_record, "a")
	check_eq(course.size(), 3, "A low outdoor course at a planned entrance needs both walls and the opening")
	check_eq(str(course[1]["kind"]), "gate", "The way owns the centre")
	doorway["secret"] = true
	check(SideKitDraw.course_spans(side_record, "a").is_empty(), "A secret way keeps its discovery cover")
	doorway["secret"] = false
	side_record["drawer"] = "model:space:other"
	check(SideKitDraw.course_spans(side_record, "a").is_empty(), "Keep a model-owned opening intact")
	var frame_boxes: Array[AABB] = []
	SideKitDraw.doorway(panel_spans, seats[0], Vector3.ZERO, {"width":2.75, "height":3.4}, 1.0, bases, frame_boxes)
	check_eq(frame_boxes.size(), 3, "The way makes two jambs and one lintel")
	check(is_equal_approx(frame_boxes[0].position.x, 1.375) and is_equal_approx(frame_boxes[1].end.x, -1.375), "The recorded passage is clear")
	check(is_equal_approx(frame_boxes[2].position.y, 5.7) and is_equal_approx(frame_boxes[2].end.y, 6.9), "The lintel spans from the clear height to the planned ceiling")
	check(is_equal_approx(bases.back().position.y, 1.0) and is_equal_approx(bases.back().end.y, storey_foot), "The door stands on its storey foundation on its layer under the floor")
	check(is_equal_approx(frame_boxes[0].position.y, storey_foot) and is_equal_approx(frame_boxes[1].position.y, storey_foot), "The door jambs meet the sill with no gap")
	sockets["b"] = Vector2(4.0, 4.6)
	var split := SideKitDraw.panel_runs(panel_spans, SideKitDraw.wall_seats("a:north|b:south", sockets, 0), Vector3.ZERO, 0.0, bases, false)
	check_eq(split.size(), 8, "Adjoining houses at different levels retain their own inside faces")
	var near := split[0] * unit
	var far := split[7] * unit
	check(is_equal_approx(near.position.z, far.end.z) and near.position.y < far.position.y, "The two skins meet at the party wall centre")
	var other_pose := pose.duplicate()
	other_pose[3] = 4.0
	groups["b"][4] = other_pose
	check(not SideKitDraw.paired_panels(groups, meshes), "Separate spans keep their original linings")
	var finishes := {"house": {"material": "plank", "lining": "plaster", "colour": "4e8a4e"}}
	var street := draw.wall_finish("street:north|house:south", finishes)
	check(street != null, "A house finish applies to the actual edge even when the street owns it")
	if street != null:
		var plaster := HouseScans.material_for("plaster") as ShaderMaterial
		var frame := draw.piece_finish(street, "kit:wallkits/timber/gate")
		check(frame != null and frame != street and Palette.cuts(frame) and Palette.fades(frame), "Timber frames follow the wall cut and fade")
		check_eq(Palette.faded(street).get_shader_parameter("frame_layer"), frame.get_shader_parameter("layer"), "The timber survives wall fading")
		check_eq(draw.piece_finish(street, "kit:look/earth/gate:m"), frame, "Mirrored gate keeps the same reveal")
		check_eq(draw.piece_finish(street, "kit:look/earth/wall"), street, "Gate material leaves the actual lining intact")
		check(draw.piece_finish(null, "kit:wallkits/timber/gate") == null, "Unplanned gates keep their own materials")
		var plank := HouseScans.material_for("plank") as ShaderMaterial
		check_eq(street.get_shader_parameter("layer"), plaster.get_shader_parameter("layer"), "The room keeps its planned plaster")
		check_eq(street.get_shader_parameter("outer_layer"), plank.get_shader_parameter("layer"), "Exterior boards stay outside")
		check_eq(street.get_shader_parameter("outer_metres"), plank.get_shader_parameter("metres"), "Outside board scale follows the outer material")
		check_eq(Palette.cut(street, 1.5).get_shader_parameter("layer"), plaster.get_shader_parameter("layer"), "Cutaway retains plaster")
		check(Palette.cuts(street) and Palette.fades(street), "House walls support storey cuts and obstruction fading")
		var faded := Palette.faded(street)
		check_eq(faded.get_shader_parameter("plank_siding"), true, "Faded siding keeps its weathering")
		check_eq(faded.shader, Palette.HOUSE_WALL_FADE, "Fading keeps the house material")
		check_eq(faded.get_shader_parameter("albedo_height"), street.get_shader_parameter("albedo_height"), "Faded timber keeps its texture array")
		check_eq(Palette.cut(street, 1.5).get_shader_parameter("cut_y"), 1.5, "The cut height applies to the house finish")
		check_eq(street.get_shader_parameter("outer_normal"), Vector3.BACK, "The paint faces south toward the street")
		check(draw.wall_finish("house:south|street:north", finishes) == street, "Edge order does not change the finish")
	var white := finishes.duplicate(true)
	white["house"]["frame_colour"] = "e8e4da"
	var beams := draw.wall_finish("street:north|house:south", white)
	check(beams != street and beams.get_shader_parameter("frame_tint") == Color("e8e4da"), "Painted frames have a separate cached finish")
	var beam_paint := float(beams.get_shader_parameter("frame_paint"))
	check(beam_paint > 0.0, "Whitewashed beams are painted")
	check_eq(Palette.faded(beams).get_shader_parameter("frame_paint"), beam_paint, "Whitewashed beams survive fading")
	white["neighbour"] = {"lining": "plaster"}
	var common := draw.wall_finish("house:south|neighbour:north", white)
	check_eq(common.get_shader_parameter("plank_siding"), false, "Interior partitions stay dry")
	check_eq(common.get_shader_parameter("frame_paint"), 0.0, "A shared partition does not inherit whitewashed exterior beams")
	check(draw.wall_finish("field:east|street:west", finishes) == null, "A street edge keeps its own material")
	finishes["neighbour"] = {"material": "plank", "lining": "stone", "colour": "d0a840"}
	var shared := draw.wall_finish("house:south|neighbour:north", finishes)
	check(shared != null and shared != street, "A shared partition does not inherit the street paint")
	if shared != null:
		check(shared.get_shader_parameter("outer_layer") != shared.get_shader_parameter("layer"), "Each neighbouring room sees its own material")
		check_eq(Palette.faded(shared).get_shader_parameter("outer_layer"), shared.get_shader_parameter("outer_layer"), "Faded partitions preserve both materials")
		var other := draw.wall_finish("neighbour:north|house:south", finishes)
		check_eq(other.get_shader_parameter("layer"), shared.get_shader_parameter("outer_layer"), "Reversing a partition preserves the opposite lining")
		check_eq(other.get_shader_parameter("outer_layer"), shared.get_shader_parameter("layer"), "The near lining follows the room")
	var spans := [{"kind":"wall", "from":-8.0, "to":0.0}, {"kind":"wall", "from":0.0, "to":8.0}]
	var painted := {"a":{"material":"plank", "lining":"boards", "inside_colour":"aecbd5", "faces":{"north":{"lining":"stone"}}},
			"b":{"material":"plank", "lining":"boards"}}
	var pair := draw.wall_finish("a:east|b:west", painted)
	var reverse_pair := draw.wall_finish("b:west|a:east", painted)
	check_eq(pair.get_shader_parameter("outer_paint"), 0.0, "Same boards can remain unpainted on the far face")
	check_eq(pair.get_shader_parameter("tint"), reverse_pair.get_shader_parameter("outer_tint"), "Paint stays with its room")
	check_eq(pair.get_shader_parameter("exterior"), false, "Interior partitions stay dry")
	painted["a"]["wainscot"] = 1.2
	var panelled := draw.wall_finish("a:east|b:west", painted)
	var reversed := draw.wall_finish("b:west|a:east", painted)
	check(panelled != pair, "Low lining changes the wall finish even when both walls use boards")
	check_eq(panelled.get_shader_parameter("wainscot"), Vector2(1.2, 0.0), "Panelling stays in the room that owns it")
	check_eq(Palette.faded(reversed).get_shader_parameter("wainscot"), Vector2(0.0, 1.2), "Panelling stays on the far face during a fade")
	check_eq(draw.wall_finish("a:east", painted).get_shader_parameter("wainscot"), Vector2(1.2, 0.0), "Siding stays unpanelled")
	var north := draw.wall_finish("a:north", painted)
	check_eq(north.get_shader_parameter("wainscot"), Vector2.ZERO, "Stone replaces the complete lining")
	check_eq(north.get_shader_parameter("painted_coat"), 0.0, "Bare north stone replaces the room's painted boards")
	check_eq(north.get_shader_parameter("exterior"), true, "Only a street face receives rain")
	check_eq(north.get_shader_parameter("outer_paint"), 0.0, "Inside paint never colours the siding")
	var baked := {"walled":true, "stretches":spans}
	var finish: Dictionary = finishes["house"]
	check_eq(RoomFaces.retaining_lining(baked, finish), "plaster", "An enclosed uphill side continues the room finish")
	check_eq(RoomFaces.retaining_lining(baked, {}), "", "A bare hillside keeps its terrain")
	check_eq(RoomFaces.retaining_finish(baked, finishes, "street", "house"), "stone", "Street sees the exposed foundation")
	check_eq(RoomFaces.retaining_finish(baked, finishes, "house", "neighbour"), "plaster", "Downhill room keeps its inside finish")
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(1, 3.4, -7.91), Vector3(3, -0.25, -8.13)])
	arrays[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP])
	var flat := RoomFaces.wall_face(arrays, Vector3.FORWARD, 3.4, 7.5)
	check_eq(flat[Mesh.ARRAY_VERTEX], PackedVector3Array([Vector3(1, 3.4, -7.5), Vector3(3, -0.25, -7.5)]), "Keep ground and crest heights at the measured inside face")
	check_eq(flat[Mesh.ARRAY_NORMAL][0], Vector3.BACK, "The retaining face looks downhill")
	check(arrays[Mesh.ARRAY_NORMAL][0] == Vector3.UP, "Cached terrain stays unchanged")
	check_eq(RoomFaces.retaining_line({"stretches":[{"face":7.5}]}, true), Grid.SIZE * 0.5, "The bank under a fence stands on the fence's line")
	check_eq(RoomFaces.retaining_line({"stretches":[{"face":7.5}]}, false), 7.5, "A walled bank stands at its wall's face")
	spans[1]["from"] = 1.0
	check_eq(RoomFaces.retaining_lining(baked, finish), "", "A partial wall cannot paint the whole bank")
	check(not RoomFaces.full_wall(baked, true), "A beam cannot cross an unplanned opening")
	spans[1]["from"] = 0.0
	spans[1]["kind"] = "door"
	check_eq(RoomFaces.retaining_lining(baked, finish), "", "An opening is not a continuous retaining wall")
	spans[1]["kind"] = "gate"
	check(RoomFaces.full_wall(baked, true) and not RoomFaces.full_wall(baked, false), "A framed gate carries a beam without closing its opening")
	arrays[Mesh.ARRAY_INDEX] = PackedInt32Array()
	var uphill := RoomFaces.wall_face(arrays, Vector3.FORWARD, -3.4, 7.5)
	check_eq(uphill[Mesh.ARRAY_VERTEX][0].z, -8.5, "Opposite ownership still puts the face downhill")
	check_eq(uphill[Mesh.ARRAY_INDEX].size(), 6, "The upper return joins the foundation to the slope")
	var roof := MapRoof.new()
	roof.fits_wall_top = true
	var beam := MeshInstance3D.new()
	beam.mesh = BoxMesh.new()
	roof.add_child(beam)
	roof.pieces.append(beam)
	roof.window_panes = MultiMeshInstance3D.new()
	roof.add_child(roof.window_panes)
	var start: float = roof.base
	roof.seat_on(start + 0.5, start)
	roof.seat_on(start + 0.5, start)
	check_eq(beam.position.y, 0.5, "Reseating a crown uses the measured wall top once")
	check_eq(roof.window_panes.position.y, beam.position.y, "Glazing moves with the upper wall")
	roof.anchor_id = "a"
	roof.rooms.assign(["a", "b"])
	roof.cells.assign([Vector3i.ZERO, Vector3i.RIGHT])
	roof.labels.append("beam")
	roof.bearings["a"] = PackedFloat32Array([0.0, 5.65, 1.0, 4.0])
	roof.seat_on(5.65, 4.0)
	var box := roof.bearing.mesh.get_aabb()
	check(is_equal_approx(box.position.y, 4.0), "Only the exterior wall carries a beam above its opening")
	check(is_equal_approx(box.end.y, roof.base), "The short edge meets the common roof")
	check(box.position.z > 7.5, "Open sides and internal partitions stay clear")
	roof.seat_on(6.0, 4.0)
	check_eq(roof.bearing.position.y, 0.0, "The beam foot stays on the wall as new rooms arrive")
	check_eq(roof.pieces.size(), 2, "One mesh for the entire stepped perimeter")
	roof.free()
	var pale := MapRoof.new()
	pale.anchor_id = "a"
	pale.rooms.assign(["a"])
	pale.cells.assign([Vector3i.ZERO])
	var plan := {"wall_top": 4.0, "wall_head": {"material": "white_plaster", "colour": "f0ede6"}, "placements": []}
	HouseKitCrown.draw_plans(pale, "a", [{"crown": plan, "shift": Vector3.ZERO}])
	pale.bearings["a"] = PackedFloat32Array([0.0, 5.0, 3.0, 5.0])
	pale.seat_on(5.0, 3.0)
	var gable := HouseScans.material_for("white_plaster", "f0ede6") as ShaderMaterial
	var head := pale.bearing.material_override as ShaderMaterial
	for field: String in ["layer", "tint"]:
		check_eq(head.get_shader_parameter(field), gable.get_shader_parameter(field), "A lower wall is closed in the wall its plan names")
	check(is_equal_approx(pale.bearing.mesh.get_aabb().end.x, Grid.SIZE * 0.5 - 0.02), "A head with no depth of its own stands behind the wall's face")
	pale.wall_head["deep"] = 0.5
	pale.fit_bearings()
	check(is_equal_approx(pale.bearing.mesh.get_aabb().end.x, Grid.SIZE * 0.5 + 0.25), "A gable's foot reaches down in the gable's own plane")
	pale.free()
	check_eq(gable.get_shader_parameter("even"), 0.0, "The rough plaster of other peoples keeps its blotches")
	var looks := TypedRead.dict(TypedRead.dict_of(JsonFile.fixed("res://data/house_kit/elven_looks.json")), "looks")
	for look: String in ["", "white_tile", "weathered_shingle"]:
		var plastered := TypedRead.dict(TypedRead.dict(looks, look), "gable")
		var plaster := HouseScans.material_for(TypedRead.text(plastered, "material"), TypedRead.text(plastered, "colour")) as ShaderMaterial
		check(TypedRead.num_of(plaster.get_shader_parameter("even")) > 0.5, "An elven gable is as even as the wall under it: %s" % look)

func gable_foot_rule() -> void:
	var roof := MapRoof.new()
	roof.anchor_id = "a"
	roof.rooms.assign(["a"])
	roof.cells.assign([Vector3i.ZERO])
	var plan := {"wall_top": 4.15, "wall_head": {"material": "white_plaster", "colour": "f0ede6", "deep": 0.5}, "size": [0.5, 1.0], "placements": []}
	var targets: Array[Dictionary] = [{"crown": plan, "shift": Vector3.ZERO}]
	HouseKitCrown.draw_plans(roof, "a", targets)
	HouseKitRoofs.keep_true(roof, targets)
	roof.seat_on_plan(BalconySides.new())
	check(is_zero_approx(roof.bearings["a"][2]) and is_equal_approx(roof.base, 4.4), "A rail leaves the gable open below the supporting posts")
	roof.seat_on_plan(PostedSides.new())
	check(is_equal_approx(roof.base, 4.4), "The roof rests on the corner post")
	var wanted: Array[float] = [4.15, 4.4, 4.15, 0.0]
	for side: int in wanted.size():
		check(is_equal_approx(roof.bearings["a"][side], wanted[side]), "Side %d is closed from %.2f, the wall under its post: %s" % [side, wanted[side], roof.bearings["a"]])
	for side: int in 4:
		roof.bearings["a"] = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		roof.bearings["a"][side] = 4.15
		roof.fit_bearings()
		var out := MapRoof.offset(Grid.OFFSETS[side]).normalized()
		var axis := out.abs().max_axis_index()
		var box := AABB(roof.bearing.mesh.get_aabb().position * roof.bearing.scale, roof.bearing.mesh.get_aabb().size * roof.bearing.scale)
		var room := Vector3(0.5, 1.0, 1.0)
		check(is_equal_approx(box.size[axis] * room[axis], 0.5) and is_equal_approx(absf(box.get_center()[axis]), Grid.SIZE * 0.5),
			"In a room half as wide the head stays as deep as the gable, on the wall's line: side %d, %s" % [side, box])
	roof.free()

func gable_foot_oblong() -> void:
	var roof := MapRoof.new()
	roof.anchor_id = "a"
	roof.rooms.assign(["a"])
	roof.cells.assign([Vector3i.ZERO])
	var plan := {"wall_top": 4.15, "wall_head": {"material": "white_plaster", "colour": "f0ede6", "deep": 0.5}, "size": [1.0, 0.5], "placements": []}
	var targets: Array[Dictionary] = [{"crown": plan, "shift": Vector3.ZERO}]
	HouseKitCrown.draw_plans(roof, "a", targets)
	HouseKitRoofs.keep_true(roof, targets)
	roof.seat_on_plan(PostedSides.new())
	check(roof.own_measure.is_equal_approx(Vector3(1.0, 1.0, 2.0)), "A roof of half the room's depth is kept true by twice: %s" % roof.own_measure)
	var stretch := Vector3.ONE / roof.own_measure
	for side: int in 4:
		roof.bearings["a"] = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
		roof.bearings["a"][side] = 4.15
		roof.fit_bearings()
		var out := MapRoof.offset(Grid.OFFSETS[side]).normalized()
		var axis := out.abs().max_axis_index()
		var along := 2 if axis == 0 else 0
		var seen: AABB = roof.bearing.mesh.get_aabb()
		var laid := AABB(seen.position * roof.bearing.scale * stretch, seen.size * roof.bearing.scale * stretch)
		check(is_equal_approx(laid.size[axis], 0.5), "On a squashed roof the head is as deep as the gable on both axes: side %d, %s" % [side, laid])
		check(is_equal_approx(laid.size[along], Grid.SIZE * stretch[along]), "The head runs the room's own length: side %d, %s" % [side, laid])
		check(is_equal_approx(absf(laid.get_center()[axis]), Grid.SIZE * stretch[axis] * 0.5) and is_zero_approx(laid.get_center()[along]),
			"The head stands on the room's wall line, in the middle of it: side %d, %s" % [side, laid])
	roof.free()

func roof_ownership_rule() -> void:
	var cells: Array[Vector3i] = [Vector3i.ZERO, Vector3i.RIGHT, Vector3i(2, 0, 0)]
	var cluster := {"anchor": "1", "rooms": ["1", "2", "3"], "cells": cells,
		"roof": {"ways": [[cells[0], 3, "street", false, "1"], [cells[2], 3, "street", false, "3"]]}}
	var owners := {"1": "1", "2": "1", "3": "3"}
	var parts := BuildingIndex.planned_parts(cluster, owners)
	check_eq(parts.size(), 2, "Two authored houses touching on a slope have independent roofs")
	if parts.size() == 2:
		check_eq(parts[0]["rooms"], ["1", "2"], "The rooms of one house stay together")
		check_eq(parts[1]["anchor"], "3", "The next house uses its own floor")
		check_eq(TypedRead.arr(TypedRead.dict(parts[1], "roof"), "ways").size(), 1, "The next house keeps only its own entrance")
	var street: Array[String] = ["3"]
	var only_house := BuildingIndex.planned_parts(cluster, {"1":"1", "2":"1"}, street)
	check_eq(only_house.size(), 1, "An open yard does not receive its own roof")
	if only_house.size() == 1:
		check_eq(only_house[0]["rooms"], ["1", "2"], "The yard stays out of the adjacent building")
		check_eq(TypedRead.arr(TypedRead.dict(only_house[0], "roof"), "ways").size(), 1, "Yard exits do not become house entrances")
	cluster["capped"] = [true, false, false]
	check(BuildingIndex.planned_parts(cluster, owners).is_empty(), "A stacked building keeps its storeys together")

	var keys := {"a": "x", "b": "y"}
	var single := {
		"x": {"rooms": ["a"], "cells": [cells[0]], "roof": {"ways": [[cells[0], 2, "b", true, "a"]]}},
		"y": {"rooms": ["b"], "cells": [cells[1]], "roof": {"ways": [[cells[1], 0, "a", true, "b"], [cells[1], 3, "lane", true, "b"]]}}}
	var shared := BuildingIndex.join_planned_rooms(["a", "b"], keys, single)
	check_eq(shared["rooms"], ["a", "b"], "A verified footprint can span independent roof records")
	check_eq(shared["roof"]["ways"], [[cells[1], 3, "lane", true, "b"]], "Only a street door becomes the front")
	check_eq(single["y"]["roof"]["ways"].size(), 2, "Joining leaves the original roof records untouched")
	single["y"]["rooms"] = ["b", "b"]
	single["y"]["cells"] = [cells[1], cells[2]]
	check_eq(BuildingIndex.on_level(BuildingIndex.join_planned_rooms(["a", "b"], keys, single), 0)["rooms"], ["a", "b", "b"], "A planned room that reaches over two cells stands under the same roof")
	single["y"]["rooms"] = ["b"]
	single["y"]["cells"] = [cells[1]]
	single["y"]["capped"] = [true]
	check_eq(BuildingIndex.join_planned_rooms(["a", "b"], keys, single)["capped"], [false, true], "A room of another building over a joined house covers it as before")
	single["y"]["rooms"] = ["b", "loft"]
	single["y"]["cells"] = [cells[1], cells[1] + Vector3i(0, 0, 1)]
	single["y"]["capped"] = [true, false]
	var lofty := BuildingIndex.join_planned_rooms(["a", "b"], keys, single)
	check_eq(lofty["rooms"], ["a", "b", "loft"], "Upper floors go with their building")
	check_eq(BuildingIndex.on_level(lofty, 0)["rooms"], ["a", "b"], "The house stands on its ground rooms")
	single["y"]["cells"] = [cells[1], cells[2]]
	check(BuildingIndex.join_planned_rooms(["a", "b"], keys, single).is_empty(), "A ground room the plan does not name keeps its building whole")
	single["y"]["rooms"] = ["b"]
	single["y"]["cells"] = [cells[1]]
	single["y"]["capped"] = [false]
	single["y"]["roof"]["model_over"] = true
	check(BuildingIndex.join_planned_rooms(["a", "b"], keys, single).is_empty(), "Existing models keep their own roofs")

	var town := hillside_town()
	for front: int in range(4):
		var hill := hillside_home(town, front)
		hillside_plot(hill, front)
		hill.free()
	var grown := hillside_home(hillside_town("street"), 0)
	var reach := MapProps.extent_of(grown).end.z - Grid.SIZE * 0.5
	check(reach > Smial.WALL_OUT and reach < Smial.WALL_OUT + 1.0, "A town garden no way runs through takes the bank, close to the wall")
	grown.free()
	var turf := hillside_home(town, 0)
	check_eq(turf.turf_open.size(), 1, "The real gate stays open under the bank")
	check(turf.turf_front.is_empty(), "A gate in the existing wall needs no second front")
	check(turf.labels.has("Eaves") and turf.labels.has("Turf"), "Earth and stone cover the wall above the entrance")
	check(not turf.labels.has("Door") and not turf.has_meta("turf_model"), "The roof brings no extra door")
	turf.take_off(true)
	check(not turf.visible, "Entering a hillside home leaves only the structural walls and door")
	turf.free()
	for side: int in range(4):
		hillside_join(side)

func house_brow() -> void:
	var town := hillside_town()
	var edge := "home:west|lane:east"
	var sockets := {"home": Vector2(0.0, 4.6)}
	check_eq(SideKitDraw.brow_room(town, edge, sockets), "", "A street level with the house has no brow")
	town.layout.take_grounds({"home": {"f": 0.0}, "lane": {"f": 9.2}, "hall": {"f": 9.2}})
	check_eq(SideKitDraw.brow_room(town, edge, sockets), "lane", "Open ground a storey over the house ends at a brow")
	check_eq(SideKitDraw.brow_room(town, "hall:south|home:north", sockets), "", "A roofed neighbour uphill has walls of its own")
	check_eq(SideKitDraw.brow_room(town, edge, {}), "", "Without a house on the low side the baked wall stands")
	var holder := Node3D.new()
	var tile := Vector4i(0, 0, -1, 0)
	SideKitDraw.rail_brow(holder, town, edge, sockets, Vector3(0.0, 4.6, 0.0), SideKitDraw.wall_line(SidePieces.new(), edge, sockets, town.layout, tile), tile)
	var rail := MapProps.extent_of(holder)
	check(rail.position.y > 8.9 and rail.end.y < 10.6, "The rail stands on the high ground")
	check(rail.position.x > 55.5 and rail.end.x < 56.0, "It keeps to the wall's own depth on that side and leaves the walk clear")
	holder.free()
	brow_slope(town, edge, sockets)
	town.room_table.set_exit("lane", "east", {"flags": ["EXIT"], "outgoing": ["home"], "door_name": "", "door_flags": [], "fields": {}})
	check_eq(SideKitDraw.brow_room(town, edge, sockets), "", "A way through stays open")

func brow_slope(town: MapCatalogue, edge: String, sockets: Dictionary) -> void:
	var slope := PackedFloat32Array()
	slope.resize(ReliefMaths.GRID_SIZE)
	for row: int in ReliefMaths.GRID_COUNT:
		for column: int in ReliefMaths.GRID_COUNT:
			slope[ReliefMaths.GRID_AT + row * ReliefMaths.GRID_COUNT + column] = -0.25 * maxf(0.0, row - ReliefMaths.GRID_REACH)
	town.layout.take_grounds({"home": {"f": 0.0}, "lane": {"f": 9.2, "rl": [0.0], "ed": slope}, "hall": {"f": 9.2}})
	var holder := Node3D.new()
	var tile := Vector4i(0, 0, -1, 0)
	SideKitDraw.rail_brow(holder, town, edge, sockets, Vector3(0.0, 4.6, 0.0), SideKitDraw.wall_line(SidePieces.new(), edge, sockets, town.layout, tile), tile)
	var feet: Dictionary[int, Vector2] = {}
	for course: Node in holder.get_children():
		if course.name == "FenceRails":
			continue
		for point: Vector3 in GpuReadback.arrays((course as MeshInstance3D).mesh, 0)[Mesh.ARRAY_VERTEX]:
			var bay := floori(point.z * 4.0)
			var span: Vector2 = feet.get(bay, Vector2(INF, -INF))
			feet[bay] = Vector2(minf(span.x, point.y), maxf(span.y, point.y))
	for bay: int in feet:
		var ground := 9.2 + town.layout.ground.drawn_floor("lane", Vector3(7.8, 0.0, (bay + 0.5) * 0.25))
		check(feet[bay].x < ground and feet[bay].y > ground + 0.9, "The rail follows falling ground at %d" % bay)
	holder.free()

func hillside_town(garden := "") -> MapCatalogue:
	var town := MapCatalogue.new()
	var plots := {"home": [0, 0, "INDOORS", BakedRooms.ROOFED, 0.0], "lane": [-1, 0, "CITY", BakedRooms.OPEN, -0.3],
		"hall": [0, 1, "INDOORS", BakedRooms.ROOFED, -2.3], "field": [1, 0, "FIELD", BakedRooms.OPEN, -2.0],
		"street": [0, -1, "CITY", BakedRooms.OPEN, -1.0], "shed": [1, -1, "INDOORS", BakedRooms.ROOFED, -2.0]}
	var skies := {}
	var floors := {}
	for id: String in plots:
		var plot: Array = plots[id]
		town.index_room({"room_id": id, "server_id": "", "name": id, "attributes": {}, "map_position_enu": [plot[0], plot[1], 0],
			"fields": {"terrain": [plot[2]]}, "exits": {}})
		skies[id] = {"sky": plot[3], "roads": {"north": {"style": "paved", "width": 3.8}} if plot[2] == "CITY" and id != garden else {}}
		floors[id] = {"f": plot[4]}
	BakedFixture.room_rows(town, skies)
	town.layout.take_grounds(floors)
	return town

func hillside_home(town: MapCatalogue, front: int) -> MapRoof:
	var home := MapRoof.new()
	var cell := Vector3i.ZERO
	home.anchor_id = "home"
	home.roof_facts = {"wall_entrances": true, "ways": [[cell, front, "", true, "home"]]}
	var covered: Array[Vector3i] = [cell]
	var present: Dictionary[Vector3i, bool] = {cell: true}
	var eaves: Dictionary[Vector3i, Array] = {}
	home.build_turf(covered, present, eaves, cell, {}, town)
	return home

func hillside_plot(home: MapRoof, front: int) -> void:
	var half := Grid.SIZE * 0.5
	var out := [0.0, 0.0, 0.0, 0.0]
	var in_shed := false
	var layer := home.get_node_or_null("Turf") as MeshInstance3D
	check(layer != null, "A home fronting side %d has its turf" % front)
	if layer == null:
		return
	for point: Vector3 in GpuReadback.arrays(layer.mesh, 0)[Mesh.ARRAY_VERTEX]:
		for side: int in range(4):
			out[side] = maxf(out[side], point.dot(RectIndex.side_normal(side)) - half)
		in_shed = in_shed or minf(point.x, point.z) > half + 0.001
	check(out[1] < 0.001, "Turf stops at the wall of a roofed neighbour, front %d" % front)
	check(not in_shed, "Turf stays out of a roofed room at its corner, front %d" % front)
	check(maxf(out[0], out[3]) < 0.6, "The walk and its posts stay clear, front %d" % front)
	check(out[2] > Smial.WALL_OUT + (0.0 if front == 2 else MapRoof.BANK_TIGHT), "Turf falls slowly over open ground, front %d" % front)
	var skin := layer.material_override as ShaderMaterial
	check(skin != null and (MaterialLibrary.texture_layers(LandTable.GROUND_MAPS["gs_albedo_map"]) == null
		or skin.get_shader_parameter("albedo_height") != null), "Turf wears the ground's own picture, front %d" % front)

func hillside_join(side: int) -> void:
	var out := RectIndex.side_normal(side)
	var across := Vector3.UP.cross(out)
	var free := Vector3.ONE * Smial.EAVES_OUT
	var reach := {"front": free, "back": Vector3.ONE * 1.7, "ends": [1.7, 1.7]}
	var west_beds := {"front": Vector3(-0.3, -0.3, -0.7), "back": Vector3(0.0, 0.0, -2.0), "ends": [-4.2, -0.4]}
	var east_beds := {"front": Vector3(-0.3, -0.3, -0.3), "back": Vector3(-1.6, -1.6, -1.6), "ends": [0.0, -1.0]}
	var west := Smial.ridge(side, [INF, -0.4], west_beds, reach, 0.0, "upper")
	var east := Smial.ridge(side, [0.4, INF], east_beds, reach, 0.0, "lower")
	for hill: Array in [[west, -1.0, -4.2], [east, 1.0, -1.0]]:
		var toe := INF
		for point: Vector3 in GpuReadback.arrays(hill[0][0], 0)[Mesh.ARRAY_VERTEX]:
			if point.dot(across) * float(hill[1]) > Grid.SIZE * 0.5 + 1.5:
				toe = minf(toe, absf(point.y - float(hill[2]) + Smial.HEM_SUNK))
		check(toe < 0.001, "A free side of the hill runs down to the floor beside it")
	var seam := {}
	for i: int in range(2):
		var turf: Mesh = west[0] if i == 0 else east[0]
		var offset := (across * Grid.SIZE - Vector3.UP * 0.4) * i
		var meeting := {}
		var clear := true
		var ridge_top := -INF
		for point: Vector3 in GpuReadback.arrays(turf, 0)[Mesh.ARRAY_VERTEX]:
			var at := point + offset
			if is_equal_approx(at.dot(across), Grid.SIZE * 0.5):
				meeting[at.snapped(Vector3.ONE * 0.001)] = true
				ridge_top = maxf(ridge_top, at.y)
			if point.dot(out) > Grid.SIZE * 0.5 + Smial.WALL_FACE + 0.001 and point.y < Smial.EAVES_LOW - 0.001:
				clear = false
		check(clear, "No turf hangs before the front wall, from corner to corner")
		check(ridge_top > Smial.TOP_HEIGHT, "Shared ridge continues over the partition")
		var top := turf.get_aabb().end.y
		check(top < MapRoof.BASE + MapRoof.RISE, "A hobbit hill stands no higher than a pitched roof: %.2f" % top)
		if i == 0:
			seam = meeting
		else:
			check(meeting == seam and meeting.size() > 2, "Homes on different floors share the entire hill section")

func check_plates() -> void:
	var lane := Vector4(3.5, 5.5, 0.0, 1.0)
	var bare := {"axis": "ew", "centre": 5.5}
	var north := signf(RectIndex.side_normal(Grid.SIDES.find("north")).z)
	var north_side := Grid.SIDES.find("north")
	var straight := Vector2.ZERO
	var south := signf(RectIndex.side_normal(Grid.SIDES.find("south")).z)
	var ordinary := StreetDressing.ordinary_edge(1.0)
	check(StreetDressing.is_plated(lane, 1.0), "A road of 5.5 m in a 16 m room leaves a plate between its kerb and the wall")
	check(not StreetDressing.is_plated(Vector4(0.0, 12.0, 0.0, 1.0), 1.0), "A road that fills its room leaves none")
	check(not StreetDressing.is_plated(Vector4(0.0, 4.11, 0.0, 1.0), 0.5), "A room trimmed to its lane leaves none")
	check(StreetDressing.keeps_width(bare, lane, 2, north, 1.0) and StreetDressing.keeps_width(bare, lane, 2, south, 1.0), "Both flanks without a house keep the ordinary strip")
	var shoulders := Vector4(0.0, 1.0, 0.0, 1.0)
	var surface: Dictionary[String, Variant] = {}
	RoomAttach.street_surface(surface, bare, lane, straight, shoulders)
	check(not surface.has("street_widths"), "Two kept strips leave an ordinary paved road untouched")
	var worn := bare.merged({"worn_lane": true})
	RoomAttach.street_surface(surface, worn, lane, straight, shoulders)
	var widths: Vector4 = surface["street_widths"]
	var strips: Vector4 = surface["kept_sides"]
	check(widths == lane and strips == shoulders and TypedRead.flag(surface, "worn_lane"), "A worn road keeps its profile between two ordinary strips")
	check(is_equal_approx(StreetDressing.flank_edge(worn, lane, straight, north_side, 0.0, Vector2.ONE), ordinary), "The narrow track leaves its kerb in place")
	var housed := {"axis": "ew", "centre": 5.5, "fronts": {"north": "house"}}
	check(not StreetDressing.keeps_width(housed, lane, 2, north, 1.0) and StreetDressing.keeps_width(housed, lane, 2, south, 1.0), "A flank with a house at the lane follows the lane, the other keeps the strip")
	check(is_equal_approx(StreetDressing.flank_edge(bare, lane, straight, north_side, 0.0, Vector2.ONE), ordinary), "The kept kerb stands where the ordinary one does, mid room")
	check(is_equal_approx(StreetDressing.flank_edge(bare, lane, straight, north_side, -8.0, Vector2.ONE), ordinary) and is_equal_approx(StreetDressing.flank_edge(bare, lane, straight, north_side, 8.0, Vector2.ONE), ordinary), "and at both ends")
	check(is_equal_approx(StreetDressing.flank_edge(housed, lane, straight, north_side, 0.0, Vector2.ONE), 2.75), "A housed flank keeps the lane's own edge")
	var bent := Vector2(3.0, -3.0)
	for along: float in [-8.0, -4.0, 0.0, 4.0, 8.0]:
		var bend_edge := StreetDressing.bent_edge(lane, bent, north_side, along, Vector2.ONE)
		check(is_equal_approx(StreetDressing.flank_edge(bare, lane, bent, north_side, along, Vector2.ONE), maxf(bend_edge, ordinary)), "A kept strip is the larger of the bent lane's kerb and the ordinary one at %.0f" % along)
		check(is_equal_approx(StreetDressing.flank_edge(housed, lane, bent, north_side, along, Vector2.ONE), bend_edge), "A housed flank follows the bent lane at %.0f" % along)
	var flat := func(_point: Vector3) -> float: return 0.0
	var at := Vector3(-3.0, 0.0, 8.0 * north)
	var inward := Vector3(0.0, 0.0, -north)
	var kept := StreetDressing.shape(Vector2.ONE, lane, straight, bare, false, at, inward, true, flat)
	var followed := StreetDressing.shape(Vector2.ONE, lane, straight, housed, false, at, inward, true, flat)
	check(is_equal_approx(absf(kept[5].z), ordinary) and is_equal_approx(absf(kept[2].z), ordinary + StreetDressing.CURB_WIDTH), "A kept strip is the ordinary 1.65 m wide and 0.14 m kerb deep")
	check(absf(followed[5].z) < 4.0, "A strip beside a housed lane runs to the lane's kerb")
	var mitred := StreetDressing.shape(Vector2.ONE, lane, straight, housed, false, at, inward + Vector3.RIGHT, true, flat)
	check(is_equal_approx(absf(mitred[5].z), StreetDressing.flank_edge(housed, lane, straight, north_side, mitred[5].x, Vector2.ONE)), "A mitred kerb stands on the lane's edge where it lies")
	check(kept[0].y == 0.0 and is_equal_approx(kept[1].y, StreetDressing.SIDEWALK_HEIGHT) and is_equal_approx(kept[2].y, StreetDressing.SIDEWALK_HEIGHT), "A kept strip lies flat on level ground")
	var lamp := StreetDressing.lamp_edge(bare, lane, straight, north_side, 0.0, 0.3 / 16.0, Vector2.ONE)
	check(is_equal_approx(lamp, ordinary), "A lamp beside a kept strip stands by the ordinary kerb")
	check(is_equal_approx(StreetDressing.lamp_edge(bare, Vector4.ZERO, straight, north_side, 0.0, 0.0, Vector2.ONE), ordinary), "A room with no lane has the ordinary kerb for a lamp")

func front_walks() -> void:
	for room: String in ["117620", "117629", "117666", "3918", "3921", "11552"]:
		var lane := HouseKitCrown.street_widths(room)
		check(lane.y >= 1.5 and lane.y <= 3.2, "A narrow lane in " + room)
		check(is_equal_approx(2 * StreetDressing.lane_edge(lane, 0), lane.y), "The two raised curbs fit " + room)
	check(HouseKitCrown.street_widths("117621").z == HouseKitCrown.street_widths("117620").x, "Brick alley narrows east")
	var designs: Dictionary = JsonFile.fixed(HouseKitCrown.RING_PATH)
	for id: String in ["3918", "3921", "11499", "11524"]:
		var profile := HouseKitCrown.street_profile(id)
		var fronts := TypedRead.dict(profile, "fronts")
		var lane := HouseKitCrown.street_widths(id)
		check(fronts.size() == (1 if id in ["3921", "11524"] else 2), "Surveyed house sides in " + id)
		for direction: String in fronts:
			var side := Grid.SIDES.find(direction)
			var plot := RoomTown.alley_plot(lane, side)
			var normal := RectIndex.side_normal(side)
			var along := Vector2(normal.x, normal.z).orthogonal()
			var inward := -Vector2(normal.x, normal.z)
			var centre := plot.get_center()
			var front_edge := centre + inward * plot.size.dot(inward.abs()) * 0.5
			check(plot.has_area() and front_edge.dot(-inward) < 3.0, "House reaches the alley in " + id)
			for t: float in [-1.0, 0.0, 1.0]:
				var at := t * plot.size.dot(along.abs()) * 0.5
				check(front_edge.dot(-inward) > StreetDressing.lane_edge(lane, at) + StreetDressing.CURB_WIDTH, "Curb stays clear in " + id)
			var design := TypedRead.dict(designs, TypedRead.text(fronts, direction))
			check(not design.is_empty() and TypedRead.arr(design, "rooms").is_empty(), "No extra playable room in " + id)
			check(not RoomTown.alley_plot(lane, (side + 1) % 4).has_area(), "Through route stays open in " + id)
	var alley := Vector4(2.5, 1.85, 2.5, 0.0)
	for bend: Vector2 in [Vector2(4.0, -4.0), Vector2(-4.0, 4.0), Vector2(4.0, 0.0), Vector2(0.0, -4.0)]:
		for side: int in [0, 2]:
			var plot := RoomTown.alley_plot(alley, side, bend)
			check(plot.size.y == RoomTown.alley_plot(alley, side).size.y and absf(plot.get_center().y) + plot.size.y * 0.5 <= StreetDressing.HALF + 0.001, "A bent lane keeps its houses: %s" % plot)
			var front := -plot.end.x if side == 0 else plot.position.x
			for step: int in range(33):
				var at := plot.position.y + plot.size.y * step / 32.0
				check(front > StreetDressing.bent_edge(alley, bend, side, at) + StreetDressing.CURB_WIDTH, "No house stands in the bend of a lane: %s at %.2f" % [bend, at])
	for side: int in [0, 2]:
		for along: float in [-8.0, -3.0, 0.0, 5.0, 8.0]:
			check_eq(StreetDressing.bent_edge(alley, Vector2.ZERO, side, along), StreetDressing.lane_edge(alley, along), "A lane whose ways stand in its middle runs straight")
	check(TypedRead.dict(HouseKitCrown.street_profile("117621"), "fronts").is_empty(), "Keep the broad approach open")
	check_plates()
	var north := HouseKitCrown.street_widths("117077")
	var centre_widths := HouseKitCrown.street_widths("117076")
	var south := HouseKitCrown.street_widths("117075")
	check(north.z == centre_widths.x and centre_widths.z == south.x, "The narrow street joins both neighbours without a width step")
	check(is_equal_approx(north.y, 2.74) and is_equal_approx(south.y, 5.49), "Old East Road widens from three yards to six")
	check(north.x == 0.0 and south.z == 0.0 and HouseKitCrown.street_widths("117074") == Vector4.ZERO,
		"The square and wagon bend are clear")
	for normal: Vector3 in [Vector3.FORWARD, Vector3.BACK, Vector3.LEFT, Vector3.RIGHT]:
		var edge := normal * 8.0
		var size := normal.abs() * 1.4 + Vector3.UP.cross(normal).abs() * 18.0 + Vector3.UP * 6
		var wall := AABB(edge + normal * 2.2 + Vector3.UP * 2.75 - size * 0.5, size)
		var slab := SideKitDraw.wall_apron(wall, edge, normal)
		check(slab.has_volume() and slab.intersects(wall) and slab.end.y < 0.0, "Street paving reaches into the wall base")
		check(slab.grow(0.02).has_point(edge), "The pavement meets the street edge")
		check(not SideKitDraw.wall_apron(wall, edge, -normal).has_volume(), "The other side stays clear")
		var deep := wall.expand(Vector3(wall.position.x, -1.2, wall.position.z))
		var foot := SideKitDraw.ring_foot(slab, false, deep)
		check(foot.intersects(wall) and foot.position.y < -1.19 and foot.end.y > 0.4, "City wall footing closes the drop")
		check(foot.has_point(edge + normal * 0.1) and not foot.has_point(edge - normal * 0.1), "Foot stays outside the room")
		check(foot.has_point(edge + normal * 0.1 + Vector3.UP * 3.9), "The inner wall meets the room at every height below the walk")
		check(foot.end.y < wall.end.y - 1.0, "The walk leaves the parapet exposed")
		var poses := SideKitDraw.face_poses(foot, normal, slab.end.y)
		var body := AABB(Vector3(-SideKitDraw.FACE_LONG * 0.5, 0.0, -1.6), Vector3(SideKitDraw.FACE_LONG, SideKitDraw.FACE_TOP, 1.6))
		var laid := poses[0] * body
		for pose: Transform3D in poses:
			check(pose.basis.determinant() > 0.0, "The inner face is not mirrored")
			laid = laid.merge(pose * body)
		var core := SideKitDraw.behind_face(foot, normal)
		check(is_equal_approx(laid.size.dot(Vector3.UP.cross(normal).abs()), foot.size.dot(Vector3.UP.cross(normal).abs())), "The inner face runs from end to end")
		check(foot.grow(0.02).encloses(laid) and is_equal_approx(laid.end.y, foot.end.y), "The inner face fills the footing up to the walk")
		check(laid.grow(0.01).has_point(edge) and foot.grow(0.01).encloses(core) and not core.has_point(edge + normal * 0.05), "The core stays behind the stones")
		var low := AABB(wall.position, wall.size - Vector3.UP * 3.0)
		check(SideKitDraw.ring_foot(slab, false, low).end.y < low.end.y, "Low walls keep their own skyline")
		var threshold := SideKitDraw.ring_foot(slab, true, deep)
		check(threshold.end.y <= 0.0 and threshold.grow(0.02).has_point(edge), "A gate has a flush threshold")
		var tangent := Vector3.UP.cross(normal).abs()
		for dims: Vector2 in [Vector2(0.5, 1.5), Vector2(1.5, 0.5)]:
			var half := Vector3(dims.x, 0, dims.y) * 8.0
			var centre := Vector3(12, 1.5, -4)
			var plot_edge := centre + normal * half
			var shifted := AABB(wall.position + plot_edge - edge - tangent * 7.0, wall.size + tangent * 14.0)
			var fitted := SideKitDraw.room_apron(shifted, centre, normal, dims)
			check(fitted.intersects(shifted) and fitted.grow(0.02).has_point(plot_edge), "Scaled defensive wall meets the real plot")
			check(is_equal_approx(fitted.size.dot(tangent), half.dot(tangent) * 2.0), "No paving under adjacent plots")
			check(not fitted.has_point(plot_edge - normal * 0.1 - Vector3.UP * 0.1), "Backing stays outside fractional rooms")
	var south_tile := AABB(Vector3(-10.2, -0.32, 1.48), Vector3(2.2, 0.31, 6.52))
	var north_tile := AABB(Vector3(-10.2, -0.32, -8.0), Vector3(2.2, 0.31, 6.52))
	var passage := Vector2(0, 2.75)
	var south_sill := SideKitDraw.gate_threshold(south_tile, Vector3.ZERO, Vector3.LEFT, passage)
	var north_sill := SideKitDraw.gate_threshold(north_tile, Vector3.ZERO, Vector3.LEFT, passage)
	check(is_zero_approx(south_sill.position.z) and is_zero_approx(north_sill.end.z), "Fornost west thresholds meet across the tile boundary")
	check(south_sill.end.y < 0 and north_sill.end.y < 0 and not south_sill.intersects(north_sill), "No slab overlap or raised gate sill")
	for absent: Vector2 in [Vector2(NAN, NAN), Vector2(0, 0.4), Vector2(4, 2.75)]:
		check(SideKitDraw.gate_threshold(south_tile, Vector3.ZERO, Vector3.LEFT, absent) == south_tile, "Do not extend unrelated flanks")
	var flanks := SidePieces.ring_boundaries({
		"5:south|": ["stone", "", 1, 1, "space:town", "ring:town/4#5.0"],
		"6:east|": ["stone", "", 0, 1, "space:town", ""],
		"7:west|": ["stone", "shore", 0, 0, "space:town", ""],
		"8:north|": ["hedge", "", 0, 1, "space:town", ""]})
	check(flanks.size() == 2 and flanks.has("6:east|"), "Only built stone runs take a wall foot")
	check(flanks.get("ring:town/4#5.0") == ["5:south|", true, "space:town"], "Gate uses its original room despite a separate drawing key")
	var face := {"dir": "west", "window": {"at": [-8, 2], "width": 2.0}}
	var runs := StreetDressing.front_runs(face, Vector3.BACK)
	check(runs.size() == 2 and runs[0].y < -3 and runs[1].x > -1, "The pavement leaves a clear path at an off-centre door")
	check(StreetDressing.lamp_sites(Vector2(1.0, 2.0), 0.3).is_empty(), "No post on a dropped curb")
	for run: Vector2 in runs:
		var sites := StreetDressing.lamp_sites(run, 0.3)
		check(not sites.is_empty(), "Lamp sites remain beside a doorway")
		for along: float in sites:
			check(along - 0.3 >= run.x + 0.84 and along + 0.3 <= run.y - 0.84, "Lamp feet clear both approach ramps")
	check(runs[0].x == -8 and runs[1].y == 8, "Each pavement meets the neighbouring frontage")
	face["window"] = {"at": [-8, 6], "width": 2.0}
	check(StreetDressing.front_runs(face, Vector3.BACK).size() == 1, "No detached sliver between corner and jamb")
	var mouth := StreetDressing.open_edge(Vector4.ZERO, 0)
	face["window"] = {"at": [-8, 0], "width": mouth * 2.0}
	check(StreetDressing.front_runs(face, Vector3.BACK).is_empty(), "No kerb crosses the mouth of a street that goes on")
	for metres: float in [4.0, 8.0, 16.0]:
		var opened := StreetDressing.open_edge(Vector4.ZERO, 0, metres / Grid.SIZE)
		check(opened > 0.0 and is_equal_approx(metres * 0.5 - opened, 8.0 - mouth), "A lane of %d m opens the kerb between its own two walks" % metres)
	var narrow := Vector4(2.4, 4.0, 3.4, 1)
	check(is_equal_approx(StreetDressing.open_edge(narrow, 0), 1.2) and is_equal_approx(StreetDressing.open_edge(narrow, 2), 1.7),
		"A lane that joins from the side keeps its own width at that end")
	check(StreetDressing.reaches(runs, 1) and StreetDressing.reaches(runs, 3), "The two approach walks span both corners")
	var street := MapRoomView.new()
	for side: int in range(4):
		var n := FaceInput.NORMALS[side]
		var other := FaceInput.NORMALS[(side + 1) % 4]
		var corner := (n + other) * Grid.SIZE * 0.5
		var first := StreetDressing.section(street, corner, -n, true)
		var second := StreetDressing.section(street, corner, -other, true)
		var walk := SurfaceTool.new()
		var curb := SurfaceTool.new()
		walk.begin(Mesh.PRIMITIVE_TRIANGLES)
		curb.begin(Mesh.PRIMITIVE_TRIANGLES)
		StreetDressing.strip(walk, curb, first, second)
		var surface := GpuReadback.triangles(GpuReadback.made(walk))
		var lip := GpuReadback.triangles(GpuReadback.made(curb))
		var middle := corner - (n + other) * StreetDressing.SIDEWALK_WIDTH * 0.25
		var rim := corner - (n + other) * StreetDressing.SIDEWALK_WIDTH * 0.5
		check(not surface.intersect_segment(middle + Vector3.UP, middle).is_empty(), "A solid walking surface joins the two streets")
		check(not lip.intersect_segment(rim + Vector3.UP, rim).is_empty(), "The curb follows the turn")
		check(surface.intersect_segment(rim + Vector3.UP, rim).is_empty(), "The curb has no second slab beneath it")
		var lowered := StreetDressing.section(street, corner, -n, false)
		check(lowered[0] == lowered[1] and lowered[4] == lowered[5], "Both surfaces meet the street at a door")
	street.shell_facts = RoomWalls.new()
	street.shell_facts.floor = {"floor": "", "street": "earth"}
	var dirt := StreetDressing.section(street, Vector3.ZERO, Vector3.RIGHT, true)
	check(dirt[3].y < dirt[1].y and dirt[4] == dirt[5], "Packed earth tapers to the road without a stone curb")
	street.shell_facts.floor["floor"] = "gravel"
	check(StreetDressing.paving_of(street) == "gravel", "Hill Road's gravel takes precedence over town-wide earth")
	var gravel := StreetDressing.section(street, Vector3.ZERO, Vector3.RIGHT, true)
	check(gravel[3].y > gravel[1].y and gravel[4].y > gravel[5].y, "Stone edge blocks stand above the gravel")
	check(is_equal_approx(StreetDressing.swell(0.0, PackedFloat32Array([0.2, 0.3, 0.1]), 0.4), 0.1) \
		and StreetDressing.swell(0.0, PackedFloat32Array([0.0, 0.1]), 0.6) == 0.0, "A pavement is lifted over the land that swells between its edges, never let down")
	check(StreetDressing.village_lane("hobbit", "gravel") and not StreetDressing.village_lane("hobbit", "cobbles") \
		and not StreetDressing.village_lane("mannish", "gravel"), "A Shire lane of gravel has flowers at its edge and no raised pavement; a town's street keeps its own")
	var stone := StreetDressing.edge_material("gravel", true) as ShaderMaterial
	var paving := StreetDressing.edge_material("cobbles", true) as ShaderMaterial
	check(stone != null and paving != null and stone.get_shader_parameter("tint") != paving.get_shader_parameter("tint"),
		"Pale gravel edging differs from the paving of the stone street")
	street.free()

func sentry_box() -> void:
	var path := "res://src/runtime/houses/sentry_box.tscn"
	check(OverlaySchema.valid_value("house_model", path), "registered standalone house scene")
	check(not OverlaySchema.valid_value("house_model", "res://src/runtime/launcher/launcher.tscn"), "other scenes cannot be houses")
	var parts := MapRoof.file_parts(path)
	var bounds := AABB()
	var leaves := 0
	for part: Array in parts:
		var frame: Transform3D = part[1]
		var mesh: Mesh = part[0]
		var box := frame * mesh.get_aabb()
		bounds = bounds.merge(box)
		if str(part[3]) == "leaf_oak":
			leaves += 1
			check_eq(box.size.is_equal_approx(Vector3(1.4, 2.6, 0.14)), true, "oak door matches opening")
			check_eq(is_zero_approx(box.position.y) and is_zero_approx(box.get_center().x), true, "door stands on the centred threshold")
			check_eq(is_equal_approx(frame.origin.x, box.position.x), true, "hinge at edge")
	check_eq(leaves, 1, "one operable leaf")
	check_eq(bounds.size.is_equal_approx(Vector3(8, 6.7, 10)), true, "the sentry house stands at its plan's size")

func house_skirt_rule() -> void:
	var rim := PackedVector2Array([Vector2(-2, -2), Vector2(2, -2), Vector2(2, 2), Vector2(-2, 2), Vector2(-2, -2)])
	var flat := func(_at: Vector2) -> float: return 0.0
	check(ModelFooting.house_skirt(rim, 0.0, flat, 0.25) == null, "level ground needs no house skirt")
	var slope := func(at: Vector2) -> float: return at.x * 2.0
	var skirt := ModelFooting.house_skirt(rim, 0.0, slope, 0.25)
	check(skirt != null, "the low bank is supported")
	if skirt != null:
		var box := skirt.get_aabb()
		check(is_zero_approx(box.end.y) and box.position.y < -4.0, "support reaches below soil but never above threshold")
		check(box.size.x <= 4.001 and box.size.z <= 4.001, "support stays inside the wall outline")
	var closed := ModelFooting.house_skirt(rim, 0.0, slope, 0.25, true)
	check(closed != null and not GpuReadback.triangles(closed).intersect_segment(Vector3(0.5, 1, 0.3), Vector3(0.5, -0.5, 0.3)).is_empty(),
		"a closed footing has a top between its walls")
	faces_out(closed, "a footing's walls and top")

	var path := PackedVector2Array([Vector2(4, 0), Vector2(1, 0), Vector2(1, 4)])
	var support := ModelFooting.waterway_support(rim, 0, func(_point: Vector2) -> float: return -2.0, 1, {"path": path, "half": 0.5})
	check(support != null, "a channel under the house needs a spanning floor")
	if support != null:
		faces_out(support, "a footing over a channel")
		var faces := GpuReadback.triangles(support)
		check(faces.intersect_segment(Vector3(3, -1, 0), Vector3(1, -1, 0)).is_empty(), "inlet under the house stays open")
		check(faces.intersect_segment(Vector3(1, -1, 0), Vector3(1, -1, 3)).is_empty(), "the bend stays open to the outlet")
		check(not faces.intersect_segment(Vector3(1, 1, 0), Vector3(1, -1, 0)).is_empty(), "a floor spans the bend")
		check(not faces.intersect_segment(Vector3(-3, -1, 0), Vector3(-1, -1, 0)).is_empty(), "dry masonry still supports the house")

## Every face of a stone footing shows its front to the side its normal points to, and the walls round the outline point away from
## the middle: stone is drawn on its front only, so a face wound the other way leaves a hole.
func faces_out(mesh: ArrayMesh, what: String) -> void:
	var arrays: Array = GpuReadback.arrays(mesh, 0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var order := PackedInt32Array(range(points.size()))
	if arrays[Mesh.ARRAY_INDEX] != null:
		order = arrays[Mesh.ARRAY_INDEX]
	var hidden: int = 0
	var inward: int = 0
	for i: int in range(0, order.size(), 3):
		var a: Vector3 = points[order[i]]
		var b: Vector3 = points[order[i + 1]]
		var c: Vector3 = points[order[i + 2]]
		var normal: Vector3 = normals[order[i]]
		hidden += int((b - a).cross(c - a).dot(normal) >= 0.0)
		var middle: Vector3 = (a + b + c) / 3.0
		var round_the_rim: bool = is_equal_approx(maxf(absf(middle.x), absf(middle.z)), 2.0)
		inward += int(round_the_rim and absf(normal.y) < 0.5 and normal.dot(Vector3(middle.x, 0.0, middle.z)) <= 0.0)
	check_eq(hidden, 0, "%s: faces wound away from their normal" % what)
	check_eq(inward, 0, "%s: outer walls that face the inside" % what)

func causeway_rule() -> void:
	var room := MapRoomView.new()
	var widths := Vector4(3.8, 0, 0, 3.8)
	room.ground_facts.road_lines = RoadLines.road_record(widths, widths, Vector4.ONE * 3, Vector4.ZERO, Vector2.ONE)
	StreetDressing.embankment(room, {"kind": "embankment", "condition": "old", "material": "stone"})
	var bank := room.get_node_or_null("Causeway") as MeshInstance3D
	check(bank != null and bank.get_aabb().size.y > 2.5, "retaining faces reach the low ground beside the raised road")
	if bank != null:
		var faces := GpuReadback.triangles(bank.mesh)
		var walk := RoadLines.road_line({"kind": "corner", "sides": [0, 3]}, widths, Vector4.ONE * 3, Vector4.ZERO, Vector2.ONE * Grid.SIZE * 0.5)
		for point: Vector2 in walk:
			var at := Vector3(point.x, 0, point.y)
			check(faces.intersect_segment(at + Vector3.UP, at + Vector3.DOWN).is_empty(), "retaining masonry crosses the walking line")
	room.free()

func settlement_rule() -> void:
	var space := "space:bree"
	var row := {"id": "gem.bree", "gem": "instance_front", "space": space, "drawn": true, "laid": true, "settlement": true,
		"rooms": {"117063": "away", "117097": "away"}}
	var surface := preload("res://src/shared/map/world_surface.gd").new()
	surface.read_sockets({"list": [row]})
	var layout := MapLayout.new(MapCatalogue.new())
	layout.ground = GroundHeight.new()
	layout.ground.land.surface = surface
	for road: String in ["117097", "117063"]:
		check(GemStand.way_piece(layout, {}, space, road) == GemStand.FRONTED, "Both roads share the drawn town")
