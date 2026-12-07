# tier: map
extends "res://tests/test_support.gd"

# Rooms under a roof or rock whose floors stand at different heights, where they meet inside an instance (the readings'
# ways, data/overlays/readings_ways.json until FEAT.109, lines of the hand layer since: 261 rooms of Moria on slope runs; TODO FEAT.18 and data/world/readings/cloud/moria-ways/
# APPLIED.md: "dark pointed wedges along its south wall and two pale triangles at its west end, where rooms of different
# heights meet"). The map is laid out as the game lays it (LayoutPipeline.load(): the tests' bare layout has no
# instance and none of the ways' heights where the game draws them).
#
#   ./run.sh --headless --script tests/sloping_runs_smoke.gd -- --map=$(tools/store_paths.py map)
#
# - The count: the rooms of the ways' layer on the map, and every other room under a roof or rock in an instance
#   with a neighbour of its frame and storey on another height.
# - Round rooms of four runs, built as the window builds them, with their ceilings: along every side two such rooms
#   are joined across (the floor runs on as a slope, MapElevation.across()),
#     floor:   the two floors meet at the side (no step, no hole);
#     ceiling: where the side is open under both ceilings, they meet too, or the higher comes down to the lower;
#     walls:   a wall piece on a side stands on the ground under it, and goes up to its room's ceiling there.
# - The surround (InstanceSurround, the rock round the rooms): between rooms on different heights its ground is one
#   slope, not the nearest room's height with a jump where the nearest room changes (the wedges), and beside a
#   sloping room it follows that room's edge. A side over an open shaft's void (Durin's Chimney, ChimneyShaft) is not
#   the surround's: it is counted apart ("void_edges").

const MapSource = preload("res://tests/map_source.gd")
const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")
const MapElevation = preload("res://src/shared/map/height/map_elevation.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

## The rooms the windows are built round: Azaghal's Way west of the Chimney at three places, A Sloping Tunnel, the
## Great Stairway inside Durin's Gate, Hwain's Way.
const CENTRES: Array[String] = ["41110", "37211", "37206", "38132", "34356", "37880"]

var _probes: Dictionary = {}
var failed: bool = false

func run() -> void:
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	check_field()
	check_shell_level()
	if map_path.is_empty():
		print("sloping_runs_smoke: no --map, the field alone")
		end_test(1 if failed else 0)
		return
	var laid: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, MapSource.layers())
	check(laid.catalogue != null and laid.overlay != null, "The map lays out as the game lays it")
	var world: MapCatalogue = laid.catalogue
	var visuals: MapOverlay = laid.overlay
	var layout: MapLayout = world.layout
	# The count.
	# The ways reading's rooms: the hand layer's lines from it (readings_ways.json, retired into it 2026-10-24, FEAT.109).
	var ways := MapOverlay.new()
	check(OverlayIO.load_files(ways, [MapOverlay.SPACES], world), ways.error)
	var of_ways: Dictionary = {}
	for key: Variant in ways.data["rooms"]:
		var line: Dictionary = ways.data["rooms"][key]
		var said: String = str((line.get("local", {}) as Dictionary).get("evidence", "")) + str(line.get("note", ""))
		if world.rooms.has(str(key)) and "(readings_ways.json, retired" in said:
			of_ways[str(key)] = true
	var others: int = 0
	var joined_pairs: int = 0
	var faced_pairs: int = 0
	for id: String in world.rooms:
		if layout.frame_of(id) == MapLayout.WORLD or not world.drawn(id) or RoomSky.sky_of(world, visuals, id) == RoomSky.OPEN:
			continue
		var apart: bool = false
		for side: int in range(4):
			var step: Dictionary = MapElevation.across(world, id, side)
			if step.is_empty() or absf(float(step["ground"])) <= MapElevation.SAME:
				continue
			apart = true
			if int(id) < int(str(step["room"])):
				joined_pairs += int(bool(step["joined"]))
				faced_pairs += int(not bool(step["joined"]))
		others += int(apart and not of_ways.has(id))
	print("sloping_runs_smoke: %d rooms of the ways' layer on the map; %d other rooms under a roof or rock in an instance beside a room on another height; pairs joined by a slope %d, apart at a face %d"
		% [of_ways.size(), others, joined_pairs, faced_pairs])
	check(of_ways.size() > 250, "The ways' layer binds to the map: %d rooms" % of_ways.size())
	var total: Dictionary = {}
	for centre: String in CENTRES:
		if not world.rooms.has(centre):
			continue
		var near := MapWindow.new()
		near.radius = 4
		root.add_child(near)
		near.configure(world, visuals, centre)
		near.build_all_pending()
		near.update_boundaries()
		near.roofing.set_ceilings(true)
		var found: Dictionary = survey(near, world)
		print("Round %s (%s): %s" % [centre, world.rooms[centre].get("name", ""), found])
		for key: String in found:
			if found[key] is int:
				total[key] = int(total.get(key, 0)) + int(found[key])
		check(int(found["pairs"]) > 0, "Round %s rooms on different heights are joined by a slope: %s" % [centre, found["pairs"]])
		check(int(found["floor_steps"]) == 0, "Round %s the floors of two rooms joined by a slope meet at their side: %s" % [centre, found["floor_at"]])
		check(int(found["ceiling_gaps"]) == 0, "Round %s the ceilings of two rooms joined by a slope meet over an open side: %s" % [centre, found["ceiling_at"]])
		check(int(found["floating"]) == 0, "Round %s every wall piece of a sloping room stands on its ground: %s" % [centre, found["floating_at"]])
		check(int(found["short"]) == 0, "Round %s every wall of a sloping room reaches its ceiling: %s" % [centre, found["short_at"]])
		var rock: Dictionary = survey_surround(near, world, visuals)
		print("  surround: %s" % rock)
		check(int(rock["points"]) > 100, "Round %s the surround is made: %s" % [centre, rock["points"]])
		check(float(rock["steepest"]) <= SURROUND_STEEPEST, "Round %s the rock round the rooms has no wedge: the floor it stands on steps at the most %.2f between two points %s apart (at %s)"
			% [centre, rock["steepest"], InstanceSurround.FINE, rock["steepest_at"]])
		check(int(rock["over_edges"]) == 0, "Round %s the rock at a room's edge stands at that edge's floor: %d of %d do not, %s"
			% [centre, rock["over_edges"], rock["edges"], rock["over_at"]])
		near.queue_free()
		await process_frame
	print("sloping_runs_smoke: in all %s" % total)
	end_test(1 if failed else 0)

## The steepest the floor the rock stands on (Field.s_base) may be between two points of its lattice
## (InstanceSurround.FINE apart) within SURROUND_NEAR of a room: a slope between two rooms. A jump from one room's
## height to another's (the wedges) was up to 12.5 on this map.
const SURROUND_STEEPEST: float = 6.0
const SURROUND_NEAR: float = 12.0
## How far from every room a point is looked at: nearer, at the end of a face between two rooms that touch on
## different heights, the rock has to climb the face's height within the corner.
const SURROUND_OFF: float = 2.0

## The surround's field alone, no map: between two holes on different floors its ground is one slope.
func check_field() -> void:
	# A room rising eastward by one: half under its middle at its west side, half over it at its east
	# (TerrainFacts.relief_of(): from LIFT_AT the middle, west, north, east, south, and the four corners from north-west).
	var sloping := PackedFloat32Array()
	sloping.resize(TerrainFacts.LIFT_AT + 9)
	for entry: Array in [[1, -0.5], [3, 0.5], [5, -0.5], [6, 0.5], [7, 0.5], [8, -0.5]]:
		sloping[TerrainFacts.LIFT_AT + int(entry[0])] = float(entry[1])
	var holes: Array[Dictionary] = [
		{"rect": Rect2(0.0, 0.0, 16.0, 16.0), "floor": 0.0, "sky": RoomSky.UNDERGROUND},
		{"rect": Rect2(0.0, 32.0, 16.0, 16.0), "floor": 12.0, "sky": RoomSky.UNDERGROUND},
		{"rect": Rect2(16.0, 0.0, 16.0, 16.0), "floor": 1.0, "sky": RoomSky.UNDERGROUND, "relief": sloping},
	]
	var field := SurroundField.new(holes, {"rock": Color(0.3, 0.3, 0.3)}, 7)
	# Midway between the two rooms twelve apart: no jump along the line, and neither room's own height.
	var last: float = NAN
	var steepest: float = 0.0
	for step: int in range(0, 33):
		field.sample(Vector2(8.0, 16.0 + step * 0.5))
		if not is_nan(last):
			steepest = maxf(steepest, absf(field.s_base - last))
		last = field.s_base
	check(steepest < 1.0, "Between two rooms twelve apart the rock's ground rises evenly: %.2f at the most over half a unit" % steepest)
	field.sample(Vector2(8.0, 16.2))
	check(absf(field.s_base) < 0.4, "At the lower room's edge the rock's ground is that room's floor: %.2f" % field.s_base)
	field.sample(Vector2(8.0, 31.8))
	check(absf(field.s_base - 12.0) < 0.4, "At the higher room's edge it is that room's: %.2f" % field.s_base)
	# Beside a sloping room: its edge's height where the point is nearest it.
	field.sample(Vector2(31.0, 16.2))
	check(absf(field.s_base - 1.5) < 0.3, "Beside a sloping room's high end the rock's ground is that end's: %.2f" % field.s_base)
	field.sample(Vector2(17.0, -0.2))
	check(absf(field.s_base - 0.5) < 0.4, "Beside its low end, the low end's (between it and the room next to it): %.2f" % field.s_base)

static func level_land(_x: int, _y: int) -> float:
	return 10.0

func check_shell_level() -> void:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 1), "HILLS", {"east": "2"}, {}, "A Slope")
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 1), "HILLS", {"west": "1"}, {}, "A Cave")
	var layout: MapLayout = map.layout
	LayoutLand.set_land(layout, level_land)
	layout.apply_spaces({}, null, {})
	LayoutLand.apply_elevation(layout, {"heights": {"2": 1.0}})
	var east: int = 1 + Grid.SIDES.find("east")
	var was_given: bool = WayRules.shell_given
	var was_rooms: Dictionary = WayRules.shell_rooms
	WayRules.shell_given = true
	WayRules.shell_rooms = {}
	check(is_equal_approx(MapElevation.controls(map, "1")[east], 0.5) and not MapElevation.controls(map, "2").is_empty(),
		"Two rooms the relief draws meet halfway: %s" % [MapElevation.controls(map, "1")])
	WayRules.shell_rooms = {"2": true}
	var beside: PackedFloat32Array = MapElevation.controls(map, "1")
	check(is_equal_approx(beside[east], 1.0), "Beside a room the cave shell draws, the ground comes up to its floor at their side: %s" % [beside])
	check(MapElevation.controls(map, "2").is_empty(), "The shell's room keeps its own level: the relief lifts nothing in it")
	WayRules.shell_rooms = {"1": true, "2": true}
	check(MapElevation.controls(map, "1").is_empty() and MapElevation.controls(map, "2").is_empty(), "Two shell rooms: the shell alone shapes their floors")
	WayRules.shell_given = was_given
	WayRules.shell_rooms = was_rooms

## Round the rooms of a window that stand on another height than a room joined to them across a side.
func survey(window: MapWindow, world: MapCatalogue) -> Dictionary:
	var found: Dictionary = {"pairs": 0, "decks": 0, "floor_steps": 0, "in_rock": 0, "floor_at": [], "open_sides": 0, "ceiling_gaps": 0, "ceiling_at": [],
		"pieces": 0, "posts_off": 0, "floating": 0, "floating_at": [], "walls": 0, "short": 0, "short_at": []}
	var half: float = Grid.SIZE / 2.0
	var sloping: Dictionary = {}
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		if view.miniature or view.sky == RoomSky.OPEN:
			continue
		for side: int in range(4):
			var step: Dictionary = MapElevation.across(world, id, side)
			if step.is_empty() or not bool(step["joined"]) or absf(float(step["ground"])) <= MapElevation.SAME:
				continue
			sloping[id] = true
			var other: MapRoomView = window.views.get(str(step["room"]))
			if other == null or other.miniature or int(id) > int(other.id):
				continue
			# Only two rooms of one whole cell side by side: their sides are one line.
			if not RoomFacts.unit_room(world.layout, id) or not RoomFacts.unit_room(world.layout, other.id):
				continue
			# A bridge's deck is level whatever its neighbours (MapTerrain.build()): two decks on two heights meet at a
			# step, which nothing draws yet. Counted, not held.
			if view.bridge or other.bridge:
				found["decks"] += 1
				continue
			found["pairs"] += 1
			var normal: Vector3 = view.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			for k: int in range(7):
				var along: float = -6.0 + 2.0 * k
				var inside: Vector3 = normal * (half - 0.06) + tangent * along
				var edge: Vector3 = view.global_transform * (normal * half + tangent * along)
				var beyond: Vector3 = other.global_transform.affine_inverse() * (edge + normal * 0.06)
				if CaveRoomField.in_rock(view, inside, 0.0) or CaveRoomField.in_rock(other, beyond, 0.0):
					found["in_rock"] += 1
					continue
				var mine: float = view.global_position.y + GroundHeight.in_room(view, inside)
				var theirs: float = other.global_position.y + GroundHeight.in_room(other, beyond)
				if absf(mine - theirs) > 0.25:
					found["floor_steps"] += 1
					if (found["floor_at"] as Array).size() < 4:
						found["floor_at"].append("%s|%s side %d at %.0f: %.2f against %.2f" % [id, other.id, side, along, mine, theirs])
				if view.ceiling == null or other.ceiling == null or view.boundary_styles[side] != "none":
					continue
				# Under a way up the shaft takes the edge (ceilings_smoke looks at it).
				var plan: Dictionary = view.ceiling.get_meta("ceiling_plan")
				var plan_there: Dictionary = other.ceiling.get_meta("ceiling_plan")
				if (plan["room_hole"] as Rect2).grow(1.0).has_point(Vector2(inside.x, inside.z)) \
						or (plan_there["room_hole"] as Rect2).grow(1.0).has_point(Vector2(beyond.x, beyond.z)):
					continue
				var over: float = height_over(view, Vector2(inside.x, inside.z))
				var over_there: float = height_over(other, Vector2(beyond.x, beyond.z))
				if over == INF or over_there == INF:
					continue
				found["open_sides"] += int(k == 0)
				var a: float = view.global_position.y + over
				var b: float = other.global_position.y + over_there
				if absf(a - b) <= 0.3:
					continue
				# Open is what one sees out through: from under the lower of the two, a little back from the side, a line
				# up and across it at half a right angle either way meets neither ceiling (a rib at a vault's springing
				# hangs under the vault, and is no hole).
				var low: float = minf(a, b) - 0.3
				var seen_out: bool = false
				for way: float in [1.0, -1.0]:
					var from := Vector3(edge.x, low, edge.z) - normal * way * 0.8
					var to: Vector3 = from + (normal * way + Vector3.UP) * 3.0
					seen_out = seen_out or (not crosses(view, from, to) and not crosses(other, from, to))
				if seen_out:
					found["ceiling_gaps"] += 1
					if (found["ceiling_at"] as Array).size() < 4:
						found["ceiling_at"].append("%s|%s side %d at %.0f: %.2f against %.2f" % [id, other.id, side, along, a, b])
	for id: String in sloping:
		var view: MapRoomView = window.views[id]
		for side: int in range(mini(4, view.wall_groups.size())):
			var group: Node3D = view.wall_groups[side]
			var top: float = 0.0
			var any: bool = false
			for child: Node in group.get_children():
				var piece := child as MeshInstance3D
				if piece == null or piece.mesh == null or piece.has_meta(RoomSides.RISEN) or piece.has_meta(RoomSides.OVER_FACE) \
						or str(piece.name).begins_with("Course"):
					continue
				var box: AABB = RoomCeiling.box_in(piece, view)
				any = true
				top = maxf(top, box.end.y)
				found["pieces"] += 1
				# Its foot against the ground under its middle (as ceilings_smoke reads a floating piece).
				var worst: float = box.position.y - GroundHeight.in_room(view, box.get_center())
				if worst > 0.12 and not RoomSides.piece_kind(piece) in ["wall", "wall_half", "wall_detail"]:
					# A corner's post and a door's leaf stand by the ground round them, not under their middle: counted.
					found["posts_off"] += 1
				elif worst > 0.12:
					found["floating"] += 1
					if (found["floating_at"] as Array).size() < 4:
						found["floating_at"].append("%s side %d %s: %.2f over the ground" % [id, side, piece.name, worst])
			if not any or view.ceiling == null or view.boundary_styles[side] == "none":
				continue
			var step: Dictionary = view.side_steps[side] if side < view.side_steps.size() else {}
			# A wall in a face between two rooms stands in tiers, and is not carried up (RoomSides.raise_walls()).
			if bool(step.get("face", false)) and not str(step.get("room", "")).is_empty():
				continue
			found["walls"] += 1
			# The wall's top where it stands, its courses included, against the ceiling's edge over it: the edge's height
			# by the ceiling's plan, lifted as the ceiling is along the side (RoomCeiling.lifted()).
			var plan: Dictionary = view.ceiling.get_meta("ceiling_plan")
			var relief: PackedFloat32Array = view.ground_facts.relief
			var normal: Vector3 = view.normals[side]
			var axis: Vector3 = Vector3(-normal.z, 0.0, normal.x).abs()
			var worst: float = 0.0
			# A wall the bake draws (FEAT.67) stands on the ground at its foot, its kit's height over it (RoomBuild.side() `top`); the room's
			# own pieces on that side are dressing (a scramble's stones), not its wall.
			var baked_top: float = float(RoomBuild.side(view, side).get("top", 0.0))
			for along: float in [-6.0, -2.0, 2.0, 6.0]:
				var reach: float = -INF
				if baked_top > 0.0:
					var foot: Vector3 = normal * half + axis * along
					reach = baked_top + GroundHeight.room_lift_at(relief, Vector2(foot.x, foot.z))
				for child: Node in group.get_children() if baked_top <= 0.0 else []:
					var piece := child as MeshInstance3D
					# Not the wall of the room above a face (RoomSides.stand_in_tiers()); the courses of a risen wall count.
					if piece == null or piece.mesh == null or (piece.has_meta(RoomSides.OVER_FACE) and not piece.has_meta(RoomSides.RISEN)):
						continue
					var box: AABB = RoomCeiling.box_in(piece, view)
					if box.position.dot(axis) <= along and box.end.dot(axis) >= along:
						reach = maxf(reach, box.end.y)
				if reach == -INF:
					continue
				var at: Vector3 = normal * half + axis * along
				var needed: float = float(plan["tops"][side]) * float(plan["scale"]) + GroundHeight.room_lift_at(relief, Vector2(at.x, at.z))
				worst = maxf(worst, needed - reach)
			if worst > 0.15:
				found["short"] += 1
				if (found["short_at"] as Array).size() < 4:
					found["short_at"].append("%s side %d: the wall's top %.2f under the ceiling's edge" % [id, side, worst])
	return found

## The rock round the rooms of a window as InstanceSurround makes it for their storey: how steep its ground stands
## between two neighbouring points near the rooms, and whether at a room's edge it stands at that edge's floor.
func survey_surround(window: MapWindow, world: MapCatalogue, visuals: MapOverlay) -> Dictionary:
	var found: Dictionary = {"points": 0, "steepest": 0.0, "steepest_at": "", "edges": 0, "over_edges": 0, "over_at": [], "void_edges": 0, "shell_edges": 0}
	var centre: String = window.current
	var space: StringName = world.layout.frame_of(centre)
	var state: Dictionary = InstanceSurround.gather_begin(world, visuals, window, space, world.layout.storey_of(centre), "test")
	InstanceSurround.gather_some(state, -1)
	var known: Dictionary = InstanceSurround.gather_end(state)
	if known.is_empty():
		return found
	var holes: Array[Dictionary] = known["holes"]
	var field := SurroundField.new(holes, known["look"], int(known["seed"]))
	# Round the window's rooms, on the lattice's spacing.
	var box := Rect2()
	var first: bool = true
	for id: String in window.views:
		var rect: Rect2 = SurroundMesh.window_rect(world.layout.rect_of(id), window.origin)
		box = rect if first else box.merge(rect)
		first = false
	box = box.grow(SURROUND_NEAR)
	var step: float = InstanceSurround.FINE
	var columns: int = int(box.size.x / step)
	var rows: int = int(box.size.y / step)
	var heights := PackedFloat32Array()
	heights.resize((columns + 1) * (rows + 1))
	var kept := PackedByteArray()
	kept.resize(heights.size())
	for j: int in range(rows + 1):
		for i: int in range(columns + 1):
			var at: Vector2 = box.position + Vector2(i, j) * step
			field.sample(at)
			heights[j * (columns + 1) + i] = field.s_base
			kept[j * (columns + 1) + i] = 1 if not field.s_inside and field.s_out >= SURROUND_OFF and field.s_out < SURROUND_NEAR and field.s_open <= 0.0 and field.s_sea <= 0.0 else 0
			found["points"] += int(kept[j * (columns + 1) + i])
	for j: int in range(rows + 1):
		for i: int in range(columns + 1):
			var index: int = j * (columns + 1) + i
			if kept[index] == 0:
				continue
			for next: Vector2i in [Vector2i(i + 1, j), Vector2i(i, j + 1)]:
				if next.x > columns or next.y > rows or kept[next.y * (columns + 1) + next.x] == 0:
					continue
				var apart: float = absf(heights[index] - heights[next.y * (columns + 1) + next.x])
				if apart > float(found["steepest"]):
					found["steepest"] = apart
					found["steepest_at"] = "%s" % [box.position + Vector2(i, j) * step]
	# At the edges of the window's rooms: the rock's foot against the floor drawn there.
	var half: float = Grid.SIZE / 2.0
	for id: String in window.views:
		var view: MapRoomView = window.views[id]
		# Not a bridge: its deck is laid level over a drop whatever its neighbours (MapTerrain.build()).
		if view.miniature or not RoomFacts.unit_room(world.layout, id) or view.sky != RoomSky.UNDERGROUND or view.bridge:
			continue
		for side: int in range(4):
			if not world.layout.beside(id, side).is_empty():
				continue
			var normal: Vector3 = view.normals[side]
			var tangent := Vector3(-normal.z, 0.0, normal.x)
			for along: float in [-6.0, 0.0, 6.0]:
				var edge: Vector3 = view.global_transform * (normal * (half + 0.1) + tangent * along)
				# Not a side over an open shaft's void (ChimneyShaft, MAPEDIT.22): the surround draws nothing there
				# (Field.in_void()), the shaft's own face falls from under the floor, and the hole's floor is only its
				# storey's level, under a room raised off it (Durin's Chimney 37216, 37218: 64.40 under 66.70).
				if field.in_void(edge):
					found["void_edges"] += 1
					continue
				field.sample(Vector2(edge.x, edge.z))
				var inside: Vector3 = normal * (half - 0.1) + tangent * along
				if field.s_shell or CaveRoomField.in_rock(view, inside, 0.0):
					found["shell_edges"] += 1
					continue
				var floor_there: float = view.global_position.y + GroundHeight.in_room(view, inside)
				found["edges"] += 1
				if absf(field.s_base - floor_there) > 0.45:
					found["over_edges"] += 1
					if (found["over_at"] as Array).size() < 4:
						found["over_at"].append("%s side %d at %.0f: the rock's ground %.2f, the floor %.2f" % [id, side, along, field.s_base, floor_there])
	return found

func probe_of(mesh: Mesh) -> Dictionary:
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

## How high over the floor's level the lowest part of a room's ceiling is, straight above a point of the room.
func height_over(view: MapRoomView, at: Vector2) -> float:
	var local: Vector3 = view.ceiling.transform.affine_inverse() * Vector3(at.x, 0.0, at.y)
	var probe: Dictionary = probe_of(view.ceiling.mesh)
	var faces: PackedVector3Array = probe["faces"]
	var lowest: float = INF
	for t: int in probe["buckets"].get(Vector2i(floori(local.x), floori(local.z)), []):
		var hit: Variant = Geometry3D.segment_intersects_triangle(Vector3(local.x, -30.0, local.z),
			Vector3(local.x, 80.0, local.z), faces[t], faces[t + 1], faces[t + 2])
		if hit != null:
			lowest = minf(lowest, (hit as Vector3).y * view.ceiling.scale.y)
	return lowest

## Whether a short line in the world crosses any part of a room's ceiling.
func crosses(view: MapRoomView, from: Vector3, to: Vector3) -> bool:
	var into: Transform3D = (view.global_transform * view.ceiling.transform).affine_inverse()
	var a: Vector3 = into * from
	var b: Vector3 = into * to
	var probe: Dictionary = probe_of(view.ceiling.mesh)
	var faces: PackedVector3Array = probe["faces"]
	for x: int in range(floori(minf(a.x, b.x)), floori(maxf(a.x, b.x)) + 1):
		for z: int in range(floori(minf(a.z, b.z)), floori(maxf(a.z, b.z)) + 1):
			for t: int in probe["buckets"].get(Vector2i(x, z), []):
				if Geometry3D.segment_intersects_triangle(a, b, faces[t], faces[t + 1], faces[t + 2]) != null:
					return true
	return false
