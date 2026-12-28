# tier: map
extends "res://tests/test_support.gd"

# The ruined catacomb entrance at a way down into an underground ruin (a space's hand `stairwell_model`,
# LocalSpaceRoot.configure()). The user, 2026-10-10: "Added ruin catacom, may be a great entrance to underground 'ruin'
# places. Exit down."; the places from the data (docs/current/map-layout.md, "Named places").
#
#   ./run.sh --headless --script tests/catacomb_entrance_smoke.gd -- --map=/path/to/arda.xml
#
# With the map, under the shipped layers: at the Ruins of a Citadel (4574) and Weathertop's Fallen Inn (4725) the
# space below is marked at the stairwell by the catacomb model, no wider or deeper than the stairwell's room for it and
# no taller than a storey and a half; a way down with no such hand entry keeps its built head of a stair or rim of a
# shaft; the key is a model path the schema takes.
# The ways down that are their rooms' own (RoomWays; the user, 2026-10-10: "cant we put the same miniaturized way down
# in the room? As a way down."): at Fornost's Inside the Fallen Walls (3965) and the Old East Road's Ruined Tower (5586),
# the room's overlay `way_models` {"down": "ruined_catacomb_entrance"} makes the catacomb the way down, in place of the
# built stair (no box, no lining, no hole), within the room and clear of its sides, at a ruin's size where the room has room
# (most of the eleven 2.5 tall or more); a room without it has none.
# Every catacomb, in a room and at a space's way down, sits in the land by its ground line (WayModel.ground_line(); the user,
# 2026-11-05: its ground layer "sit on the terrain, a little deeper to cover holes"): nothing of its narrow base under its paving
# stands over the land, its paving's edge is at the land, and no foot of rock stands under it.

const MapSource = preload("res://tests/map_source.gd")
const CATACOMB: String = "res://assets/props/meshy-entrances/Ruined_Catacomb_Entrance.glb"
## The eleven rooms (docs/current/map-layout.md, "Named places").
const ELEVEN: Array[String] = ["3965", "13328", "13332", "13322", "5640", "18242", "5808", "101155", "10972", "13189", "5586"]
## Anchor room -> a room of the space below it (the space is found by that room, space_holding()).
const PLACES: Dictionary = {"4574": "mume:11465838", "4725": "mume:12341401"}

var failed: bool = false
var app: MapExplorer

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	check(OverlaySchema.space_error({"stairwell_model": CATACOMB}).is_empty()
		and not OverlaySchema.space_error({"stairwell_model": "res://assets/no/such.glb"}).is_empty(),
		"A space's `stairwell_model` is the res:// path of a .glb the project has")
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		end_test(1)
		return
	var layout: MapLayout = app.catalogue.layout
	for anchor: String in PLACES:
		var id: StringName = space_holding(layout, PLACES[anchor])
		check(str(layout.space(id).get("stairwell_model", "")) == CATACOMB and SpaceSchema.front_stair(layout.space(id)) == "down",
			"%s is entered down from %s and has the catacomb" % [id, anchor])
		app.navigator.request_room(anchor, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		var place: LocalSpaceRoot = app.window.local_spaces.space_roots.get(id)
		var icon: PortalIcon = place.icon if place != null else null
		check(icon != null and str(icon.get_meta("model", "")) == CATACOMB, "At %s the way down is the catacomb: %s" % [anchor,
			icon.get_meta("model", "") if icon != null else "no icon"])
		if icon != null:
			var box: AABB = icon.extent
			print("The catacomb at %s: %s" % [anchor, box])
			check(box.size.x > 2.0 and box.size.x <= 12.0 and box.size.z <= 12.0 and box.size.y > 1.0 and box.size.y <= Grid.LEVEL_HEIGHT * 1.5,
				"standing at the stairwell's size: %s" % box)
	var spaces: int = 0
	for key: StringName in SpaceRead.space_ids(layout):
		if str(layout.space(key).get("stairwell_model", "")) != CATACOMB:
			continue
		var anchor_room: String = str(layout.front_way(key).get("room", ""))
		if anchor_room.is_empty() or not app.catalogue.room_table.has(anchor_room):
			print("The catacomb of %s has no anchor room: %s" % [key, layout.front_way(key)])
			continue
		app.navigator.request_room(anchor_room, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		var made: LocalSpaceRoot = app.window.local_spaces.space_roots.get(key)
		if made == null or made.icon == null or not ModelFooting.applies(made):
			print("The catacomb of %s (from %s) is not on the land (%s)" % [key, anchor_room, "not drawn" if made == null or made.icon == null
				else "not in the world's frame"])
			continue
		spaces += 1
		var to_root: Transform3D = made.global_transform.affine_inverse()
		var land: Callable = LandPoints.ground_through(layout, app.window.origin, app.window.global_transform.affine_inverse() * made.global_transform)
		for piece: MeshInstance3D in made.icon.pieces:
			if not Placement.is_foot(piece):
				landed(piece, to_root * piece.global_transform, land, "%s (from %s)" % [key, anchor_room])
		check(made.icon.pieces.all(func(piece: MeshInstance3D) -> bool: return not Placement.is_foot(piece)),
			"%s: no foot of rock under the catacomb" % key)
		way_marks(app.window.view_of(anchor_room), anchor_room)
	check(spaces >= 2, "the catacombs at spaces' ways down were seen: %d" % spaces)
	var plain: int = 0
	for key: Variant in app.window.local_spaces.space_roots:
		var other: LocalSpaceRoot = app.window.local_spaces.space_roots[key]
		if other.icon != null and not SpaceSchema.front_stair(layout.space(key)).is_empty() and str(layout.space(key).get("stairwell_model", "")).is_empty():
			plain += 1
			check(str(other.icon.get_meta("model", "")).is_empty(), "%s keeps its head of a stair or rim of a shaft" % key)
	print("ways up or down with their built heads in the window: %d" % plain)
	await room_checks()
	if not failed:
		print("PASS: the catacomb entrance stands at the ways down into underground ruins")
	end_test(1 if failed else 0)

## The catacomb over a room's own way down.
func room_checks() -> void:
	var marked: Array[String] = []
	for id: String in ELEVEN:
		if str((app.overlay.resolve(app.catalogue, id).get("way_models", {}) as Dictionary).get("down", "")) == "ruined_catacomb_entrance":
			marked.append(id)
	check(marked.size() == ELEVEN.size(), "the eleven rooms have the catacomb over their way down: %s" % [marked])
	var tall: int = 0
	for id: String in ELEVEN:
		app.navigator.request_room(id, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		var view: MapRoomView = app.window.view_of(id)
		var head: MeshInstance3D = view.find_child("WayHead", true, false) as MeshInstance3D if view != null else null
		check(head != null, "%s: the catacomb is the way down" % id)
		if head == null:
			continue
		# The ruin is the way: nothing of the built stair under it, no box, no lining, no hole in the floor (the user,
		# 2026-10-10: "The exit down should NOT look like this. Ruins should sit on the floor, be part of the room.").
		var way: Node = head.get_parent()
		var built: Array = way.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: Node) -> bool: return mesh != head)
		check(built.is_empty() and not RoomExits.stair_hole(view).has_area(),
			"%s: nothing of the built way under it, and no hole: %s" % [id, built.map(func(mesh: Node) -> String: return str(mesh.name))])
		var box: AABB = view.global_transform.affine_inverse() * head.global_transform * head.mesh.get_aabb()
		var floor: float = (view.global_transform.affine_inverse() * (way as Node3D).global_transform).origin.y
		# Heights in the room's own units: a room of a miniature keeps its view's height at 1 and draws its walls and its way
		# at its scale (the way's pieces at the smaller of its two drawn sides). Since the stored arrow fixes (6d314e630,
		# arrows-apply's A077 slot miniature) Inside the Fallen Walls (3965) stands in a miniature at 0.09 of a cell, its
		# ruin 0.36 tall in the view's units: 3.9 in its own (FIX.160).
		var unit: float = app.catalogue.layout.scale_of(id) if view.miniature else 1.0
		# Its own height, not its tilted box's: it leans to the land (ModelFooting, RoomWaysBuilder.head_model()), and a leaned box
		# spills over its sides by its height times the lean.
		var lean: float = head.basis.y.angle_to(Vector3.UP)
		var up: Vector3 = (view.global_transform.affine_inverse().basis * head.global_transform.basis) * Vector3(0.0, head.mesh.get_aabb().size.y, 0.0)
		var tall_here: float = up.length() / maxf(unit, 0.001)
		print("The catacomb in %s: %s, scale %.2f, %.2f tall in the room's units" % [id, box, float(head.get_meta("head_scale", 0.0)), tall_here])
		var half: float = Grid.SIZE * 0.5 - RoomWaysBuilder.HEAD_INSET + 0.05 + box.size.y * sin(lean)
		check(tall_here > 1.0 and tall_here <= RoomWaysBuilder.HEAD_TALLEST + 0.01
			and box.position.x >= -half and box.end.x <= half and box.position.z >= -half and box.end.z <= half,
			"%s: within the room, clear of its sides, no taller than %.1f: %s" % [id, RoomWaysBuilder.HEAD_TALLEST, box])
		var to_view: Transform3D = view.global_transform.affine_inverse() * head.global_transform
		landed(head, to_view, func(at: Vector3) -> float: return DrawnGround.in_room(view, at * Vector3(1, 0, 1)), id)
		way_marks(view, id)
		if tall_here >= 2.5:
			tall += 1
	check(tall >= 8, "most of the eleven stand at a ruin's size, one walks into (2.5 tall or more): %d" % tall)
	app.navigator.request_room("4574", true)
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	var plain: MapRoomView = app.window.view_of("4574")
	check(plain != null and plain.find_child("WayHead", true, false) == null, "a room with no hand head has none")
	for anchor: String in PLACES:
		app.navigator.request_room(anchor, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		var room: MapRoomView = app.window.view_of(anchor)
		var descent: Node = room.find_child("Descent", true, false) if room != null else null
		var shown: Array = descent.find_children("*", "MeshInstance3D", true, false).filter(func(mesh: Node) -> bool: return (mesh as MeshInstance3D).is_visible_in_tree()) \
			if descent != null else []
		check(room != null and shown.is_empty() and not RoomExits.stair_hole(room).has_area(),
			"The anchor %s of a catacomb space builds no stair and cuts no hole under the catacomb (hole %s): %s" % [anchor, RoomExits.stair_hole(room) if room != null else Rect2(),
			shown.map(func(mesh: Node) -> String: return str(mesh.name))])

## How far a vertex under the catacomb's ground line may stand over the land and still count as in it, and how far its ground layer
## (the share of its height round the line) may stand over or under it: the land is read at points, a slope bends between them.
const LANDED_TOLERANCE: float = 0.15
const LAYER: float = 0.06

## Checks that `mesh` (as `to_frame` places it in the frame `land` reads: a point -> the land's height there) sits in the land by its
## ground line (WayModel.ground_line()): nothing under its ground layer stands over the land (its base is in the ground, never a
## plinth), and its ground layer meets the land at its edge (sunk WayModel.GROUND_LINE_SINK, give or take a slope). Prints the worst.
func landed(mesh: MeshInstance3D, to_frame: Transform3D, land: Callable, label: String) -> void:
	var box: AABB = mesh.mesh.get_aabb()
	var line: float = box.position.y + WayModel.ground_line_of_path(CATACOMB) * box.size.y
	var base_air: float = -INF
	var layer_low: float = INF
	var layer_high: float = -INF
	for surface: int in range(mesh.mesh.get_surface_count()):
		for vertex: Vector3 in (GpuReadback.arrays(mesh.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if vertex.y > line:
				continue
			var at: Vector3 = to_frame * vertex
			var over: float = at.y - float(land.call(at))
			if vertex.y < line - LAYER * box.size.y:
				base_air = maxf(base_air, over)
			elif absf(vertex.x - box.get_center().x) > box.size.x * 0.45 or absf(vertex.z - box.get_center().z) > box.size.z * 0.45:
				layer_low = minf(layer_low, over)
				layer_high = maxf(layer_high, over)
	print("The catacomb at %s: its base at most %.2f over the land, its ground layer's edge %.2f..%.2f over it" % [label, base_air, layer_low, layer_high])
	check(base_air <= LANDED_TOLERANCE, "%s: nothing under the catacomb's ground layer over the land (%.2f)" % [label, base_air])
	check(layer_low >= -1.0 and layer_low <= LANDED_TOLERANCE,
		"%s: the catacomb's ground layer on the land, a little into it (%.2f..%.2f)" % [label, layer_low, layer_high])

## The catacomb is the way down of `view`: no ring of stones round a mouth beside it (GroundWayBuilder.mouth()), and the lid of its door,
## where it has one, on the land, not hung at the floor's height over a slope (13612, the user, 2026-11-05).
func way_marks(view: MapRoomView, label: String) -> void:
	if view == null:
		return
	var rings: Array = view.find_children("Mouth", "Node3D", true, false).filter(func(node: Node) -> bool: return str(node.get_meta(&"way_direction", "")) == "down")
	check(rings.is_empty(), "%s: no ring of stones beside the catacomb" % label)
	var hatch: Node3D = view.get_node_or_null("Hatch_down") as Node3D
	if hatch == null:
		return
	var low: float = INF
	var at := Vector3.ZERO
	for piece: Node in hatch.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = piece as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box: AABB = view.global_transform.affine_inverse() * mesh.global_transform * mesh.mesh.get_aabb()
		if box.position.y < low:
			low = box.position.y
			at = box.get_center()
	if low == INF:
		return
	var head: MeshInstance3D = WayModel.head_of(view, "down")
	if head != null:
		lid_on_mouth(view, hatch, head, label)
		return
	var ground: float = DrawnGround.in_room(view, at * Vector3(1, 0, 1))
	print("The lid of the way down at %s: its foot %.2f, the land %.2f" % [label, low, ground])
	check(low <= ground + LANDED_TOLERANCE, "%s: the lid of the way down on the land (%.2f over it)" % [label, low - ground])

const ROUNDING: float = 0.001

func lid_on_mouth(view: MapRoomView, hatch: Node3D, head: MeshInstance3D, label: String) -> void:
	var mouth: Dictionary = WayModel.mouth(view, head)
	check(not mouth.is_empty(), "%s: the catacomb says where its way opens" % label)
	if mouth.is_empty():
		return
	var into: Transform3D = (mouth["frame"] as Transform3D).affine_inverse()
	var to_view: Transform3D = view.global_transform.affine_inverse()
	var lid := AABB()
	var first: bool = true
	for piece: Node in hatch.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = piece as MeshInstance3D
		if mesh.mesh == null:
			continue
		var box: AABB = into * to_view * mesh.global_transform * mesh.mesh.get_aabb()
		lid = box if first else lid.merge(box)
		first = false
	var half: Vector2 = (mouth["size"] as Vector2) * 0.5
	var middle: Vector3 = lid.get_center()
	print("The lid of the way down at %s: %s in the catacomb's mouth (half %s)" % [label, lid, half])
	check(absf(middle.x) <= half.x and absf(middle.z) <= half.y and lid.size.x >= half.x * 2.0 - ROUNDING and lid.size.z >= half.y * 2.0 - ROUNDING,
		"%s: the lid of the way down covers the catacomb's mouth, not the ground beside it: %s" % [label, lid])
	check(lid.position.y >= -LANDED_TOLERANCE and lid.position.y <= LANDED_TOLERANCE,
		"%s: the lid lies on the catacomb's rim (%.2f off it)" % [label, lid.position.y])
	var arrow: Node3D = view.find_child(RoomExits.WAY_ARROW + "down", true, false) as Node3D
	var point: Vector3 = into * (to_view * arrow.global_position) if arrow != null else Vector3.INF
	check(absf(point.x) <= half.x and absf(point.z) <= half.y and point.y > 0.0,
		"%s: the arrow of the way down stands over the catacomb's mouth: %s" % [label, point])

func _initialize() -> void: call_deferred("run")
