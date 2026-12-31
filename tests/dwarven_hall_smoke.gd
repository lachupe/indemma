# tier: fast
extends "res://tests/test_support.gd"

const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")


var failed: bool = false


func check_vault_span() -> void:
	var west := Rect2(-2.5, 0, 2.5, 2)
	var east := Rect2(0, 0, 2, 2)
	var catalogue := MapCatalogue.new()
	var frame := StringName(TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")[0])
	for id: String in ["1", "2"]:
		var bay := west if id == "1" else east
		catalogue.index_room({"room_id": id, "server_id": "", "map_position_enu": [int(id), 0, 0]})
		catalogue.layout.frames.frame_of[id] = frame
		catalogue.layout.places.local[id] = Vector3i(int(id), 0, 0)
		catalogue.layout.grounds[id] = {"f": 0.0}
		catalogue.layout.rects.centres[id] = bay.get_center()
		catalogue.layout.rects.sizes[id] = bay.size
	check(Ceiling.drawn_alike(catalogue, "1", "2", 2, true) and Ceiling.drawn_alike(catalogue, "2", "1", 0, true),
		"Both bays omit their end panels inside a shared dwarven vault")
	check(not Ceiling.drawn_alike(catalogue, "1", "2", 2), "Unequal bays outside the shared vault keep their caps")
	catalogue.layout.rects.scales["2"] = 0.8
	check(not Ceiling.drawn_alike(catalogue, "1", "2", 2, true), "Do not join different scales")
	check(Ceiling.same_span(west, east, 2) and Ceiling.same_span(east, west, 0), "Unequal bay lengths meet across a full arch")
	check(Ceiling.same_span(east, Rect2(0, 2, 2, 3), 1), "North-facing bays compare their width")
	check(not Ceiling.same_span(west, Rect2(0, 0, 2, 3), 2), "Keep the panel over a partial opening")
	check(not Ceiling.same_span(west, Rect2(0, 0.5, 2, 2), 2), "Keep the panel at an offset")
	check(not Ceiling.same_span(west, Rect2(1, 0, 2, 2), 2), "Do not span a gap")


func check_bearings() -> void:
	var items: Array[Dictionary] = [{"prop": "column", "at": [-5.4, 5.25]}, {"prop": "column", "at": [-5.4, -4.5]},
		{"prop": "column", "at": [4.1, 5.25]}, {"prop": "column", "at": [4.1, -4.5]}, {"prop": "torch", "at": [0.0, 0.0]}]
	for turn: int in 4:
		var plan := {"kind": Ceiling.VAULT, "family": "worked", "variant": 0, "edge": 4.15, "rise": 2.5, "dwarven": true,
			"large": true, "turn": turn, "hole": Rect2(), "sides": ["wall", "wall", "wall", "wall"]}
		var generic := Ceiling.mesh_for(plan)
		var stations := Hall.column_stations(items, turn)
		plan["column_stations"] = stations
		var fitted := Ceiling.mesh_for(plan)
		check(fitted != generic and fitted == Ceiling.mesh_for(plan), "Cache only matching stone rib centres together")
		check(stations.size() == 2, "Use one rib per transverse pair and ignore wall lights")
		var points: PackedVector3Array = GpuReadback.arrays(fitted, 0)[Mesh.ARRAY_VERTEX]
		var basis := Basis(Vector3.UP, turn * PI * 0.5)
		for item: Dictionary in items:
			if item["prop"] != "column":
				continue
			var seat: Vector3 = PropPlan.pinned_slot(TypedRead.arr(item, "at"))["position"]
			var local := basis.inverse() * seat
			var edges: Array[float] = []
			for point: Vector3 in points:
				if is_zero_approx(point.z) and absf(point.x - local.x) < 0.75 and is_equal_approx(point.y, Ceiling.course_height(plan, 0.0) - 0.42) and point.x not in edges:
					edges.append(point.x)
			check(edges.size() == 2 and is_equal_approx((edges[0] + edges[1]) * 0.5, local.x), "Both rib edges straddle the pinned column centre")
		for side: int in [1, 3]:
			var piers := Hall.piers(plan, posmod(side - turn, 4))
			check(piers.size() == stations.size(), "One wall pier per transverse rib")
			for i: int in piers.size():
				var along := (TypedRead.num(piers[i], "from") + TypedRead.num(piers[i], "to")) * 0.5
				check(is_equal_approx(along, stations[i] if side == 1 else -stations[i]), "Reverse the wall tangent on the far face")
		plan["painted"] = true
		check(Hall.interior_ribs(plan) == stations, "Keep fitted stone ribs beneath painted panels")
		plan.erase("column_stations")
		check(Hall.interior_ribs(plan).is_empty(), "Keep the original painted vault without columns")


func check_cut_ribs(room: MapRoomView, catalogue: MapCatalogue, overlay: MapOverlay, basis: Basis) -> void:
	var along := 4.2
	var opening := basis * Vector3(along, 0.0, 0.0)
	room.vertical_exits.append("up")
	room.anchors["exit:up"] = {"way": "stairs", "size": [1.0, 1.0], "at": [opening.x, -opening.z], WayShape.REACH: 10.0}
	var blank := Ceiling.plan_for(room, catalogue, overlay)
	check((blank["hole"] as Rect2).has_area(), "Stairs clip the transverse rib")
	room.ceiling.mesh = Ceiling.mesh_for(blank)
	var clear := basis * Vector3(along, 0.0, 4.0)
	room.loose_hall_columns.append(clear)
	Ceiling.refresh_columns(room, catalogue, overlay)
	var plan := Ceiling.plan_for(room, catalogue, overlay)
	var drop := Ceiling.rib_depth(plan) + Ceiling.RIB_RECESS
	var scale := Ceiling.scale_of_view(room, catalogue)
	var y := Ceiling.course_height(plan, 4.0) - drop
	var points: PackedVector3Array = GpuReadback.arrays(room.ceiling.mesh, 0)[Mesh.ARRAY_VERTEX]
	var edges: Array[float] = []
	for point: Vector3 in points:
		if is_equal_approx(point.z, 4.0) and is_equal_approx(point.y, y) and absf(point.x - along) < 0.75 and point.x not in edges:
			edges.append(point.x)
	check(edges.size() == 2 and is_equal_approx((edges[0] + edges[1]) * 0.5, along), "An early ceiling gains the surviving rib over a loose column")
	check(is_equal_approx(Ceiling.height_over(room, catalogue, overlay, clear, true), y * scale), "Meet the surviving portion of a cut rib")
	check(is_equal_approx(Ceiling.height_over(room, catalogue, overlay, opening, true), Ceiling.height_over(room, catalogue, overlay, opening)), "No rib crosses the stair opening")
	plan["hole"] = Rect2()
	plan["roof"] = Ceiling.HALF
	plan["variant"] = 0
	plan["column_stations"] = Hall.STATIONS
	var crown := Ceiling.course_height(plan, 0.0)
	check(is_equal_approx(Ceiling.bearing_height(plan, Vector3(-4, 0, 0), crown), crown - drop), "A surviving arch in a broken roof keeps its depth")
	check(is_equal_approx(Ceiling.bearing_height(plan, Vector3(4, 0, 0), crown), crown), "Missing masonry cannot carry a column")


func check_return_walls() -> void:
	for stretch: float in [1.0, 2.0, 2.5]:
		var depth := Hall.return_depth(stretch)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		Hall.return_wall(tool, [Vector3(-8, 0, 7.98), Vector3(-6, 0, 7.98), Vector3(0, 0, 1)] as Array[Vector3], 0.0, 4.0, depth)
		var low := INF
		var points: PackedVector3Array = tool.commit_to_arrays()[Mesh.ARRAY_VERTEX]
		for point: Vector3 in points:
			if absf(point.y - 4.0) < 0.001:
				low = minf(low, point.z)
		var out := (8.0 - low) * stretch
		check(out < Hall.PANEL_DEPTH or out >= Hall.COLUMN_DEPTH,
			"An end wall that hides the wall behind it hides its columns too, in a room %.1f cells deep: %.2f" % [stretch, out])
	check(is_equal_approx(Hall.return_depth(1.0), Hall.RETURN_DEPTH), "In a room of one cell the end wall keeps its depth")
	var stretch := Vector2(2.5, 2.0)
	for turn: int in 4:
		for side: int in 4:
			var plan := {"turn": turn, "stretch": stretch}
			var normal: Vector3 = Basis(Vector3.UP, turn * PI / 2.0) * Ceiling.side_ends(plan, side)[2]
			check(is_equal_approx(Ceiling.return_stretch(plan, side), stretch.x if absf(normal.x) > 0.5 else stretch.y),
				"The %s end wall is stretched along its own depth, turn %d" % [Grid.SIDES[side], turn])


func check_loose_rows() -> void:
	var room := MapRoomView.new()
	room.id = "1"
	room.masonry = "worked"
	room.wall_kit = "dwarven"
	room.sky = BakedRooms.UNDERGROUND
	room.boundary_styles.assign(["wall", "wall", "wall", "wall"])
	var catalogue := MapCatalogue.new()
	catalogue.index_room({"room_id": room.id, "server_id": "", "map_position_enu": [0, 0, 0]})
	catalogue.layout.frames.frame_of[room.id] = StringName(TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")[0])
	catalogue.layout.places.local[room.id] = Vector3i.ZERO
	catalogue.layout.grounds[room.id] = {"f": 0.0}
	catalogue.layout.rects.scales[room.id] = 0.8
	catalogue.set_meta(BakedEdges.HELD, BakedEdges.new())
	BakedFixture.room_rows(catalogue, {room.id: {"kit": room.wall_kit, "masonry": room.masonry, "sky": room.sky, "look_sky": room.sky, "people": "dwarven"}})
	var overlay := MapOverlay.new()
	overlay.looks = func(_id: String) -> Variant: return {"hand": [{"prop": "column", "n": 8}]}
	var blank := Ceiling.plan_for(room, catalogue, overlay)
	var scale := Ceiling.scale_of_view(room, catalogue)
	var turn := TypedRead.int_of(blank, "turn")
	var basis := Basis(Vector3.UP, turn * PI * 0.5)
	var props := Node3D.new()
	props.name = "Props"
	room.add_child(props)
	room.ceiling = MeshInstance3D.new()
	room.add_child(room.ceiling)
	room.ceiling.mesh = Ceiling.mesh_for(blank)
	var first := room.ceiling.mesh
	var closed: Array[bool] = [false, false, false, false]
	var slots := PropArrangement.spots({"count": 8, "plural": true}, room.normals, closed, closed, closed)
	check(slots.size() == 8, "The loose two-row case has four transverse pairs")
	for slot: Dictionary in slots:
		var holder := Node3D.new()
		props.add_child(holder)
		holder.position = slot["position"]
		MapProps.fit_standing(holder, room, catalogue, overlay, "column", {})
	Ceiling.refresh_columns(room, catalogue, overlay)
	var plan := Ceiling.plan_for(room, catalogue, overlay)
	check(first != room.ceiling.mesh and room.ceiling.mesh == Ceiling.mesh_for(plan), "Early and late ceiling builds use the same final stations")
	check(Hall.interior_ribs(plan).size() == 4 and not Hall.full_piers(plan), "Loose rows carry four ribs without adding ground obstacles")
	LocalSpaceRoot.unstretch_by(room, catalogue.layout.dims_of(room.id), scale)
	var points: PackedVector3Array = GpuReadback.arrays(room.ceiling.mesh, 0)[Mesh.ARRAY_VERTEX]
	var drop := Ceiling.rib_depth(plan) + Ceiling.RIB_RECESS
	for i: int in slots.size():
		var holder := props.get_child(i) as Node3D
		check(holder.position == slots[i]["position"], "Preserve every clear seat, including the two inner pairs")
		var local := basis.inverse() * holder.position
		var edges: Array[float] = []
		for point: Vector3 in points:
			if is_zero_approx(point.z) and absf(point.x - local.x) < 0.75 and is_equal_approx(point.y, Ceiling.course_height(plan, 0.0) - drop) and point.x not in edges:
				edges.append(point.x)
		check(edges.size() == 2 and is_equal_approx((edges[0] + edges[1]) * 0.5, local.x), "Each of eight seats is centred under a drawn rib")
		var placed := holder.transform * MapProps.extent_of(holder)
		var underside := Ceiling.course_height(plan, local.z) - drop
		check(absf(placed.end.y - (underside + MapProps.CEILING_INTO) * scale) < 0.006, "Scaled capital still bears after furniture is unstretched")
	room.loose_hall_columns.clear()
	Ceiling.refresh_columns(room, catalogue, overlay)
	check(room.ceiling.mesh == first, "A new placement pass forgets the previous loose rows")
	check_cut_ribs(room, catalogue, overlay, basis)
	room.free()


func check_mixed_site() -> void:
	var catalogue := MapCatalogue.new()
	catalogue.index_room({"room_id": "1", "server_id": "100", "map_position_enu": [0, 0, 0]})
	catalogue.index_room({"room_id": "2", "server_id": "", "map_position_enu": [1, 0, 0]})
	catalogue.layout.frames.frame_of["1"] = &"mixed"
	catalogue.layout.frames.frame_of["2"] = &"mixed"
	var kit := {"fitted_rooms": {"mixed": [RoomKey.server("100")]}}
	check(Hall.selected(catalogue, "1", kit), "Fit a named interior in a mixed place")
	check(not Hall.selected(catalogue, "2", kit), "Keep adjoining natural chambers out")
	catalogue.layout.frames.frame_of["1"] = &"elsewhere"
	check(not Hall.selected(catalogue, "1", kit), "Do not follow a room into an unrelated place")
	kit = {"fitted_rooms": {"mixed": [MapCatalogue.lineage_key("2")]}}
	check(not Hall.selected(catalogue, "2", kit), "An unchecked map cannot inherit local room keys")
	catalogue.lineage_state = "same"
	check(Hall.selected(catalogue, "2", kit), "An unserved room belongs to its map lineage")


func check_placement() -> void:
	var catalogue := MapCatalogue.new()
	BakedRooms.hold(catalogue, BakedRooms.new())
	var overlay := MapOverlay.new()
	overlay.looks = func(_id: String) -> Variant: return {}
	var room := MapRoomView.new()
	room.id = "hall"
	room.masonry = "worked"
	room.wall_kit = "dwarven"
	room.sky = BakedRooms.UNDERGROUND
	room.boundary_styles.assign(["wall", "none", "wall", "none"])
	room.doors.append(Grid.SIDES[0])
	catalogue.layout.frames.frame_of[room.id] = StringName(TypedRead.arr(WallKits.row("dwarven"), "fitted_halls")[0])
	catalogue.set_meta(BakedEdges.HELD, BakedEdges.new())
	check(Hall.fitted_edge(catalogue, PackedStringArray([room.id])), "Select the hall's own wall")
	check(not Hall.fitted_edge(catalogue, PackedStringArray([room.id, "outside"])), "Keep a shared wall in its original material")
	room.wall_kit = "dwarven_ruined"
	check(TypedRead.flag(Ceiling.plan_for(room, catalogue, overlay), "dwarven"), "Surviving vaults keep their stonework")
	room.wall_kit = "dwarven_cut"
	check(not Hall.fitted(room, catalogue), "Leave cut tunnels alone")
	room.wall_kit = "dwarven"
	room.masonry = "natural"
	check(not Hall.fitted(room, catalogue), "A natural cave in a hall complex stays natural")
	room.masonry = "worked"
	var plan := Ceiling.plan_for(room, catalogue, overlay)
	var turned := posmod(int(plan["turn"]), 4)
	check(turned in [1, 3] and int(plan["dwarven_openings"]) == (1 << turned), "Turn the door with the ribs")
	room.built_facts.wall_parts.assign([[], [], [], []])
	room.reserve_piers(catalogue, overlay)
	check(PropWallArt.wall_parts(room, 0).is_empty() and PropWallArt.wall_parts(room, 2).size() == 2, "Reserve solid piers when dressing the completed shell")
	for pair: Array in [[Hall.STATIONS[0], false], [Hall.STATIONS[1], false], [0.0, true]]:
		var along: float = pair[0]
		var normal: Vector3 = room.normals[2]
		var seat := {"side": 2, "position": normal * (Grid.SIZE * 0.5 - PropPlan.WALL_INSET) + Vector3(-normal.z, 0.0, normal.x) * along}
		check(PropSlots.clear_of_opening(room, [], seat, 0.15) == pair[1], "Hang nothing across a pier, only between")
	for hand: float in [-1.0, 1.0]:
		var shelf := PropSlots.beside_pier(room, 2, hand * 4.8, 0.9)
		var torch := PropSlots.beside_pier(room, 2, hand * 3.6, 0.2)
		check(shelf * hand > 1.8 and absf(shelf) + 0.9 < 3.475, "Keep shelf clear of the pier and central seat")
		check(torch * hand > 1.8 and absf(torch) + 0.2 < 3.475, "Keep torch beside the central relief")
		check(PropSlots.beside_pier(room, 0, hand * 4.8, 0.9) == hand * 4.8, "An ordinary wall keeps its shelf")
	catalogue.layout.rects.sizes[room.id] = Vector2(2.5, 2.0)
	for station: float in Hall.STATIONS:
		var bearing := Node3D.new()
		bearing.position = Basis(Vector3.UP, turned * PI * 0.5) * Vector3(station, 0.0, 3.5)
		MapProps.fit_standing(bearing, room, catalogue, overlay, "column", {"at": [bearing.position.x, -bearing.position.z]})
		var box := bearing.transform * MapProps.extent_of(bearing)
		var underside := Ceiling.height_over(room, catalogue, overlay, bearing.position) - Ceiling.rib_depth(plan) - Ceiling.RIB_RECESS
		check(absf(box.end.y - underside - MapProps.CEILING_INTO) < 0.006, "The stepped capital meets the underside of the actual rib")
		check(box.size.x > PropArrangement.ARRANGED_WIDEST and box.size.x <= 2.0 * PropArrangement.ARRANGED_WIDEST, "Broad columns use the clear width of a stretched bay")
		bearing.free()
	for offset: float in [0.0, 5.0]:
		var holder := Node3D.new()
		holder.position = Vector3(offset, 0.1, 0.0)
		if offset > 0.0:
			MapProps.fit_standing(holder, room, catalogue, overlay, "column", {"at": [offset, 0.0], "evidence": "obsidian pillars"})
		else:
			var column := MapProps.own_pillar(holder, room, catalogue, "obsidian pillars")
			MapProps.reach_ceiling(holder, room, catalogue, overlay, column)
			PropArrangement.slim(holder)
		var placed := holder.transform * MapProps.extent_of(holder)
		var roof := Ceiling.height_over(room, catalogue, overlay, holder.position)
		check(is_equal_approx(placed.position.y, holder.position.y), "Keep the column foot on its seat")
		check(absf(placed.end.y - roof - MapProps.CEILING_INTO) < 0.006, "Reach the local curve after slimming")
		var pillar := holder.get_child(0) as MeshInstance3D
		check(pillar.mesh == Hall.column(placed.size.y, Hall.Finish.OBSIDIAN), "Vault fitting retains the pillar finish")
		holder.free()
	room.free()


func check_finishes() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	Hall.ruby(tool, Vector3.ZERO, Vector3.BACK, 4.0, 0.45)
	var bounds := GpuReadback.made(tool).get_aabb()
	check(bounds.size.z < 0.02 and is_equal_approx(bounds.size.y, 4.0), "Run the inlay flush up the shaft")
	var rock := {"kind": Ceiling.ROCK, "family": "natural", "variant": 1, "edge": 8.0, "rise": 2.0,
		"large": true, "turn": 0, "hole": Rect2(), "sides": ["wall", "open", "open", "open"],
		"skirts": [3.0, -1.0, -1.0, -1.0], "crags": false}
	var original := Ceiling.mesh_for(rock)
	rock["crags"] = true
	var cut := Ceiling.mesh_for(rock)
	check(cut != original and cut == Ceiling.mesh_for(rock), "Share only matching cliff profiles")
	check(cut.surface_get_array_len(0) > original.surface_get_array_len(0), "Facet the high solid wall")


func check_jewel_fruit() -> void:
	const JewelFruit = preload("res://src/runtime/rooms/jewel_fruit.gd")
	var sockets: Array[Array] = [[-0.21, 0.6, 0.0], [0.21, 0.5, 0.12]]
	var first := MeshInstance3D.new()
	var second := MeshInstance3D.new()
	JewelFruit.hang(first, "test_tree", sockets)
	JewelFruit.hang(second, "test_tree", sockets)
	var fruit := first.get_child(0) as MeshInstance3D
	check(fruit.mesh == (second.get_child(0) as MeshInstance3D).mesh, "Share one cut fruit mesh across all copies")
	var bounds := fruit.mesh.get_aabb()
	check(is_equal_approx(bounds.end.y, 0.6) and bounds.position.y > 0.3 and bounds.position.y < 0.4, "Hang each fruit below the bough and above the base")
	var vertices: PackedVector3Array = GpuReadback.arrays(fruit.mesh, 0)[Mesh.ARRAY_VERTEX]
	var attached: Array[bool] = [false, false]
	var clear := true
	for point: Vector3 in vertices:
		var hand := 0 if point.x < 0.0 else 1
		var bough := Vector3(-0.21, 0.6, 0.0) if hand == 0 else Vector3(0.21, 0.5, 0.12)
		attached[hand] = attached[hand] or is_equal_approx(point.y, bough.y)
		clear = clear and absf(point.x - bough.x) < 0.03 and absf(point.z - bough.z) < 0.03
	check(attached.all(func(value: bool) -> bool: return value) and clear, "Each pendant meets its own socket within the tree silhouette")
	first.free()
	second.free()
	for piece: String in ImportedPieces.column("jewel_sockets"):
		if not model_released(piece):
			continue
		var model := MapProps.kit_piece({"piece": piece}, null)
		check(model != null and model.get_child_count() > 0, "Mount fruit on the installed carving " + piece)
		if model != null:
			for child: Node in model.get_children():
				if child is MeshInstance3D:
					var cluster := child as MeshInstance3D
					check(model.get_aabb().merge(cluster.transform * cluster.get_aabb()).is_equal_approx(model.get_aabb()), "Preserve exact height and footprint for " + piece)
			model.free()


func check_returns() -> void:
	var ramp := Rect2(21, -44.5, 2.5, 2)
	var landing := Rect2(19, -45.5, 2, 2)
	for runs: Array in [Ceiling.returns_at(ramp, landing, 0), Ceiling.returns_at(landing, ramp, 2)]:
		check(runs == [Vector3(0, Grid.SIZE * 0.5, -0.15)], "Keep the shared half of the descent clear")
	check(Ceiling.returns_at(ramp, Rect2(19, -44.5, 2, 2), 0).is_empty(), "Keep the whole width of an aligned descent")
	check(Ceiling.returns_at(ramp, Rect2(17, -45.5, 2, 2), 0).is_empty(), "Leave a distant portal alone")

	for side: int in 4:
		var stone := SurfaceTool.new()
		stone.begin(Mesh.PRIMITIVE_TRIANGLES)
		var ends := Ceiling.side_ends({"turn": 1}, side)
		Hall.landing_arch(stone, ends, [Vector3(0, 8, -0.15)], 6.5, Vector2.ZERO)
		var points: PackedVector3Array = stone.commit_to_arrays()[Mesh.ARRAY_VERTEX]
		var along := (ends[1] - ends[0]).normalized()
		var seats: Array[bool] = [false, false]
		for point: Vector3 in points:
			check(point.y >= 3.6, "Leave headroom on the way up")
			var u := along.dot(point)
			if point.y < 5.0:
				if absf(u) < 0.3:
					seats[0] = true
				elif absf(u + 8.0) < 0.3:
					seats[1] = true
				else:
					check(false, "Only the masonry at the sides carries the arch")
		check(seats.all(func(seat: bool) -> bool: return seat), "Both corners bear on stone at the actual opening")


func run() -> void:
	check_jewel_fruit()
	check_returns()
	check_finishes()
	check_mixed_site()
	check_placement()
	check_vault_span()
	check_bearings()
	check_return_walls()
	check_loose_rows()
	for name: String in ["gate", "door-leaf", "wall-niche", "wall-band", "corner", "wall-ruined", "wall-ruined-b", "gate-ruined", "corner-broken"]:
		check(Hall.panel_kind(WallKits.kit_path("dwarven/" + name)).is_empty(), "Keep " + name)
	check(Hall.panel_kind(WallKits.kit_path("hewn/wall")).is_empty(), "Keep natural rock")
	for part: String in Hall.WALLS:
		check(Hall.panel_kind(WallKits.kit_path("dwarven/" + part)) == part, "Identify " + part)
		var width := 2.0 if part in ["wall-half", "wall-half-course"] else 4.0
		var depth := 1.55 if part == "wall-half-column" else 1.0
		var box := AABB(Vector3(-width * 0.5, 0, -depth), Vector3(width, 4.15, depth))
		if part.ends_with("-course"):
			box.position.z = -0.85
			box.size.z = 0.62
		check(Hall.panel(box, depth > 1.0).get_aabb().is_equal_approx(box), "Preserve panel seats and face clearance")
	var lining := SideKitDraw.make_mesh("kit:wallkits/dwarven/wall:lining",
		{"path": WallKits.kit_path("dwarven/wall"), "flat": 0.15}, "wall")
	check(is_equal_approx(lining.get_aabb().size.z, 0.15), "Carve the reverse lining within its own seat")
	check(Hall.finish_of("a marble floor, an obsidian throne and stone pillars") == Hall.Finish.STONE, "Keep other furnishings separate")
	check(Hall.finish_of("dotted with marble pillars") == Hall.Finish.MARBLE, "Read pillar stone")
	check(Hall.finish_of("a large hall of black stone streaked with gold") == Hall.Finish.OBSIDIAN, "Carry the hall stone and gold through the pillars")
	check(Hall.finish_of("a throne of black stone streaked with gold") == Hall.Finish.STONE, "Restrict the streaks to the named object")
	check(Hall.finish_of("tall obsidian pillars rise") == Hall.Finish.OBSIDIAN, "Read volcanic glass")
	check(Hall.finish_of("pillars spun with glittering threads of metal") == Hall.Finish.THREADED, "Read metal inlay")
	var radius := float(PropNames.kind_row("column")["footprint"])
	for height: float in [1.65, 4.15, 11.8]:
		var extent := Hall.column(height).get_aabb()
		check(is_zero_approx(extent.position.y) and is_equal_approx(extent.end.y, height), "Fit column to measured vault")
		check(extent.size.x <= 1.8 and extent.size.z <= 1.8, "Respect original column foot")
		var half := Hall.SHAFT_WIDTH * Hall.CORE * 0.5
		var vertices: PackedVector3Array = GpuReadback.arrays(Hall.column(height), 0)[Mesh.ARRAY_VERTEX]
		var cuts: Dictionary[float, bool] = {}
		for point: Vector3 in vertices:
			if absf(point.x) < half * 0.7 and point.z > half * 0.8 and point.z < half - 0.01:
				cuts[signf(point.x)] = true
		check(cuts.has(-1.0) and cuts.has(1.0), "Cut a shadow channel on each side of the shaft face")
		for finish: int in [Hall.Finish.MARBLE, Hall.Finish.THREADED, Hall.Finish.OBSIDIAN]:
			var mesh := Hall.column(height, finish)
			check(mesh != Hall.column(height) and mesh == Hall.column(height, finish), "Share only matching finishes")
			check(mesh.get_aabb().is_equal_approx(extent), "Fit all inlays inside the column")
			if finish != Hall.Finish.MARBLE:
				check(mesh.get_surface_count() == 2, "Metal has its own surface")
			var holder := Node3D.new()
			var column := MeshInstance3D.new()
			column.mesh = mesh
			holder.add_child(column)
			holder.rotation.y = PI / 4.0
			PropArrangement.slim(holder)
			var bounds := MapProps.extent_of(holder)
			for corner: int in 8:
				var placed := holder.transform * bounds.get_endpoint(corner)
				check(Vector2(placed.x, placed.z).length() <= radius, "Keep turned corners inside walk clearance")
			holder.free()
	var plan := {"kind": Ceiling.VAULT, "family": "worked", "variant": 0, "edge": 4.15, "rise": 2.5,
		"large": true, "turn": 0, "hole": Rect2(), "sides": ["wall", "wall", "wall", "wall"]}
	var plain := Ceiling.mesh_for(plan)
	plan["dwarven"] = true
	var carved := Ceiling.mesh_for(plan)
	check(carved != plain and carved == Ceiling.mesh_for(plan), "Cache carved vault separately")
	check(Hall.piers(plan, 1).size() == 2 and is_zero_approx(carved.get_aabb().position.y), "Seat both interior ribs on solid wall piers")
	plan["brackets_only"] = true
	check(Hall.piers(plan, 1).is_empty() and Ceiling.mesh_for(plan).get_aabb().position.y > 0.0, "Graded floors carry no suspended feet")
	plan["brackets_only"] = false
	plan["ruby"] = true
	check(Ceiling.mesh_for(plan) != carved, "Keep gem settings out of plain stone halls")
	plan["ruby"] = false
	for side: int in [1, 3]:
		plan["dwarven_openings"] = 1 << side
		var doorway := Ceiling.mesh_for(plan)
		var points: PackedVector3Array = GpuReadback.arrays(doorway, 0)[Mesh.ARRAY_VERTEX]
		var over_door := INF
		var over_wall := INF
		for point: Vector3 in points:
			if (point.z < 0.0) == (side == 1):
				over_door = minf(over_door, point.y)
			else:
				over_wall = minf(over_wall, point.y)
		check(over_door > over_wall, "Only the solid wall carries hanging brackets")
	plan["dwarven_openings"] = 0
	plan["sides"] = ["wall", "open", "wall", "open"]
	var passage := Ceiling.mesh_for(plan)
	check(passage != carved, "Do not reuse closed supports across a passage")
	end_test(1 if failed else 0)
