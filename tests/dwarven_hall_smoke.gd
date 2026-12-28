# tier: fast
extends "res://tests/test_support.gd"

const Hall = preload("res://src/runtime/rooms/dwarven_hall.gd")
const Ceiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")


var failed: bool = false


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


func run() -> void:
	check_vault_span()
	check_mixed_site()
	check_placement()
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
	check(Hall.finish_of("tall obsidian pillars rise") == Hall.Finish.OBSIDIAN, "Read volcanic glass")
	check(Hall.finish_of("pillars spun with glittering threads of metal") == Hall.Finish.THREADED, "Read metal inlay")
	var radius := float(PropNames.kind_row("column")["footprint"])
	for height: float in [1.65, 4.15, 11.8]:
		var extent := Hall.column(height).get_aabb()
		check(is_zero_approx(extent.position.y) and is_equal_approx(extent.end.y, height), "Fit column to measured vault")
		check(extent.size.x <= 1.8 and extent.size.z <= 1.8, "Respect original column foot")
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
