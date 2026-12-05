# tier: map
extends "res://tests/test_support.gd"

# Ways up and down that are doors, and ways up and down that nothing but their arrow shows (FIX.217; the user,
# 2026-10-15, at the Ice Mound, 60221, the bottom of the chasm of Unqalome: "Whats up with the exit down?").
#
#   ./run.sh --headless --script tests/door_ways_down_smoke.gd -- --map=$(tools/store_paths.py map)
#
# On the real map, the shipped layers, in the game itself:
#   - the Ice Mound's way down (a DOOR, SPECIAL exit to the Crypt Entrance, 60222, three storeys straight under) is a
#     trapdoor with its door, placed by hand in the open floor where the trail ends, and the Crypt Entrance's way up
#     stands at the same spot; it was built in the default far corner (north-west), inside the south face of Chasm
#     Trail (60218) over the room, so that neither the room nor the camera saw it;
#   - drawn there: the way's pieces, its hatch with a leaf, its arrow, and the lines of sight to the hatch from the
#     body's eyes at the room's middle and from the map camera (north, at the play angle and the steepest) clear of
#     anything drawn;
#   - walked: the step down from the Ice Mound and the step up back are climbed (Walker.step_way()), as any way that
#     is built, though the exits are SPECIAL (Walker.paired_special());
#   - the Shallow Gulf (110683, a room of the Gulf wreck's stack, a miniature) shows the arrow over its way down to
#     the wreck (open water: nothing is built, so the arrow is all of it): a miniature's quieted labels hid it
#     (LocalSpaceRoot.quiet_labels());
#   - 12926's "darkness" (a trapdoor over stairs, its room below not straight under) and every surfaced room built round it:
#     a way down the land covers shows its opening on the land and the way going down into it (FIX.430);
#   - map-wide: every up or down exit to a room of the map (a door or not) has a way placed (RoomLayout.placed_ways());
#     none with a door is drawn as its arrow alone at both ends. Printed, not held: the up and down doors whose two
#     ends stand straight over each other more than a storey apart and are placed by the default rules (the Ice
#     Mound's class), and the ways of miniatures' rooms drawn as nothing but their arrow.

const MapSource = preload("res://tests/map_source.gd")

var failed: bool = false
var app: MapExplorer

func _initialize() -> void:
	call_deferred("run")

func settle_scene() -> void:
	await await_frames_until(func() -> bool: return app.window.drawn_whole())
	await create_timer(1.5).timeout
	for i: int in range(6):
		await process_frame

func go(id: String) -> void:
	app.navigator.confirm_room(id, true)
	await settle_scene()

## The triangles of every visible mesh under `node`, in the world, but those under the nodes named in `skip`.
func gather(node: Node, skip: Array[String], found: Array[PackedVector3Array]) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if str(node.name) in skip:
		return
	if node is MeshInstance3D and (node as MeshInstance3D).mesh != null:
		var instance := node as MeshInstance3D
		var faces: PackedVector3Array = instance.mesh.get_faces()
		if not faces.is_empty():
			var moved := PackedVector3Array()
			moved.resize(faces.size())
			for i: int in range(faces.size()):
				moved[i] = instance.global_transform * faces[i]
			found.append(moved)
	for child: Node in node.get_children():
		gather(child, skip, found)

## A way down of `view` that goes down into the land (what is built of it reaches more than a storey's step under the land at
## its middle) is seen through a hole the land cuts at its opening (ADR 0247, LandHoles): its opening marked for the land, and no
## painting of it on the land (no "Mouth" with a "Way" of flat treads, rails or a rope).
func opening_shown(view: MapRoomView) -> void:
	var descent: Node3D = view.find_child("Descent", true, false)
	if descent == null or WayModel.is_way(view, "down"):
		return
	var box := AABB()
	var any: bool = false
	for piece: Node in descent.find_children("*", "MeshInstance3D", true, false):
		if (piece as MeshInstance3D).mesh != null:
			var one: AABB = MapRoomView.CeilingScript.box_in(piece as MeshInstance3D, view)
			box = one if not any else box.merge(one)
			any = true
	if not any or box.position.y > GroundHeight.in_room(view, box.get_center()) - 1.0:
		return
	var painted: bool = false
	for node: Node in view.find_children("Mouth", "", true, false):
		if str(node.get_meta(&"way_direction", "")) == "down" and node.has_node("Way"):
			painted = true
	var kind: String = str(view.anchors.get("exit:down", {}).get("way", ""))
	check(not view.surfaced or LandHoles.opening_of(view).has_area(),
		"%s's way down (%s), under the land, is marked for the land's hole" % [view.id, kind])
	check(not painted, "%s's way down (%s) is not painted on the land" % [view.id, kind])

## The node named `named` of `view`'s way down's lid (RoomExits.build_vertical_door()), null for none.
func lid_node(view: MapRoomView, named: String) -> MeshInstance3D:
	var hatch: Node = view.get_node_or_null("Hatch_down")
	return null if hatch == null else hatch.find_child(named, false, false) as MeshInstance3D

## A way down's leaf or cover, shut, covers exactly its opening (RoomWays.hole(): the throat's outline), in the way's frame: no part of
## the opening is left uncovered, and a plank leaf or cover is no wider than it.
func covers_opening(view: MapRoomView, named: String) -> void:
	var piece: MeshInstance3D = lid_node(view, named)
	if piece == null:
		check(false, "%s's way down has its %s" % [view.id, named])
		return
	var hole: Rect2 = RoomWays.hole(view.anchors.get("exit:down", {}))
	var box: AABB = piece.transform * piece.mesh.get_aabb()
	var flat := Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z))
	var plank: bool = not piece.has_meta("made")
	check(flat.grow(0.02).encloses(hole) and (not plank or hole.grow(0.02).encloses(flat)),
		"%s's way down: its %s (%s) lies over exactly its opening %s" % [view.id, named, flat, hole])

func blocked(meshes: Array[PackedVector3Array], from: Vector3, to: Vector3) -> bool:
	var low: Vector3 = from.min(to) - Vector3.ONE * 0.01
	var high: Vector3 = from.max(to) + Vector3.ONE * 0.01
	for mesh: PackedVector3Array in meshes:
		for i: int in range(0, mesh.size() - 2, 3):
			var a: Vector3 = mesh[i]
			var b: Vector3 = mesh[i + 1]
			var c: Vector3 = mesh[i + 2]
			if maxf(a.x, maxf(b.x, c.x)) < low.x or minf(a.x, minf(b.x, c.x)) > high.x \
					or maxf(a.y, maxf(b.y, c.y)) < low.y or minf(a.y, minf(b.y, c.y)) > high.y \
					or maxf(a.z, maxf(b.z, c.z)) < low.z or minf(a.z, minf(b.z, c.z)) > high.z:
				continue
			if Geometry3D.segment_intersects_triangle(from, to, a, b, c) != null:
				return true
	return false

func run() -> void:
	var map_path: String = real_map_path()
	if map_path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(map_path, MapSource.OVERLAY)
	while app.loading:
		await process_frame
	var catalogue: MapCatalogue = app.catalogue
	var overlay: MapOverlay = app.overlay
	check(catalogue.discovery != null, "the map keeps what the character found")

	# The Ice Mound's way down, as placed.
	var down: Dictionary = RoomLayout.placed_ways(catalogue, overlay, "60221").get("down", {})
	var up: Dictionary = RoomLayout.placed_ways(catalogue, overlay, "60222").get("up", {})
	check(str(down.get("way", "")) == "trapdoor" and bool(down.get("way_door", false)) and not RoomWays.arrow_only(down),
		"The Ice Mound's way down is a trapdoor with its door, built: %s" % [down])
	check(str(down.get("placed_by", "")) == "hand" and str(up.get("placed_by", "")) == "hand",
		"Both ends of the Ice Mound's shaft are placed by hand: %s, %s" % [down.get("placed_by"), up.get("placed_by")])
	var at_down: Vector3 = RoomLayout.point(down)
	var at_up: Vector3 = RoomLayout.point(up)
	check(Vector2(at_down.x - at_up.x, at_down.z - at_up.z).length() < 0.01,
		"and stand over each other: %s and %s" % [at_down, at_up])

	# Drawn, and seen.
	await go("60221")
	var view: MapRoomView = app.window.views["60221"]
	var descent: Node3D = view.find_child("Descent", true, false)
	check(descent != null and descent.is_visible_in_tree(), "The Ice Mound's way down is drawn")
	if descent != null:
		var pieces: int = 0
		for node: Node in descent.find_children("*", "MeshInstance3D", true, false):
			pieces += int((node as MeshInstance3D).is_visible_in_tree())
		check(pieces >= 2, "with its pieces: %d meshes" % pieces)
		var arrow: Node = descent.find_child(RoomExits.WAY_ARROW + "down", true, false)
		check(arrow != null and (arrow as Node3D).is_visible_in_tree(), "and its arrow")
		check(view.get_node_or_null("Hatch_down/DoorLeaf") != null, "and its hatch's leaf")
		var target: Vector3 = descent.global_position + Vector3.UP * 0.3
		var meshes: Array[PackedVector3Array] = []
		gather(app.window, ["Descent", "Hatch_down"], meshes)
		var eyes: Dictionary = {
			"the body's eyes at the room's middle": view.global_position + Vector3.UP * 1.7,
			"the body's eyes coming in from the west": view.global_position + Vector3(-6.5, 1.7, 0.0),
			"the map camera, north at the steepest": target + Vector3(0.0, sin(1.35), cos(1.35)) * 40.0,
		}
		for eye: String in eyes:
			check(not blocked(meshes, eyes[eye], target), "The hatch is in sight of %s" % eye)
		# At the play angle the chasm's own rock stands between the camera and much of its floor, by the accepted design
		# (tests/chasm_smoke.gd holds the floor only at the steepest angle): the hatch is held only where the floor's
		# middle is seen.
		var play := Vector3(0.0, sin(0.8), cos(0.8)) * 40.0
		var middle: Vector3 = view.global_position + Vector3.UP * 0.3
		var middle_seen: bool = not blocked(meshes, middle + play, middle)
		check(not middle_seen or not blocked(meshes, target + play, target),
			"At the play angle the hatch is seen wherever the floor's middle is (middle seen: %s)" % middle_seen)
	check(app.walker.step_way("60221", "60222") == "down" and app.walker.step_way("60222", "60221") == "up",
		"The way down from the Ice Mound and back up is climbed: %s, %s" % [app.walker.step_way("60221", "60222"),
			app.walker.step_way("60222", "60221")])

	# An opened way down shows its opening and the way the edge says, wherever the room below is laid (FIX.430: 12926's
	# "darkness", a trapdoor over stairs in a field, its room below 12929 not straight under: the lid lifted off flat ground).
	await go("12926")
	var field: MapRoomView = app.window.views["12926"]
	# FIX.795 step 5, the rule for every hidden way down (the user: "The cover of the secret should go away as soon as its discovered"):
	# until found its cover lies over exactly its opening, with no leaf; found (12926's "darkness" is a hidden trapdoor), the cover
	# goes at once, without the room built again, and the lid lies shut over the same outline.
	var darkness: Dictionary = MapPresentation.named_door(catalogue, "12926", "down", catalogue.exits_of("12926").get("down", {}))
	# (RoomExits.hidden_hatch()'s rule, asked of the map: the view lets go of its build once drawn.)
	var described: EdgeWays = EdgeWays.of(catalogue, overlay)
	if MapPresentation.secret_door(darkness) and not catalogue.discovery.secret_found("12926", "down") \
			and (described == null or not described.baked_described("12926", "down")):
		check(lid_node(field, RoomExits.COVER_NODE) != null and lid_node(field, "DoorLeaf") == null,
			"12926's hidden way down shows its cover and no leaf until found")
		covers_opening(field, RoomExits.COVER_NODE)
		# Until found the cover is all of it: no piece, throat, ring or arrow in the way's frame (RoomExits.hidden_down(); the ways trial
		# 2026-12-03 showed 12926's stair, its trench and its arrow, and no cover).
		check(field.stair_frames.has("down") and not field.stair_frames["down"].is_visible_in_tree(),
			"12926's hidden way down shows nothing but its cover until found (no piece, throat, ring or arrow)")
		catalogue.discovery.learn("12926", "down")
		await process_frame
		check(lid_node(field, RoomExits.COVER_NODE) == null and lid_node(field, "DoorLeaf") != null,
			"found, its cover goes at once and its lid lies there")
		check(field.stair_frames.has("down") and field.stair_frames["down"].is_visible_in_tree() and field.stair_frames["down"].get_child_count() > 0,
			"found, the way shows whole: its piece and its arrow")
	covers_opening(field, "DoorLeaf")
	check(WayLid.set_door_open(field, "down", true, false) or WayLid.door_open(field, "down"), "12926's trapdoor opens")
	check(str(field.anchors.get("exit:down", {}).get("way", "")) == "stairs", "12926's way down is the edge's stairs")
	opening_shown(field)
	# The land cuts it (ADR 0247): the opening is among the land's cuts and in its materials, once the window's rooms are gathered.
	if field.surfaced and LandHoles.opening_of(field).has_area():
		app.world_terrain.follow_way_holes()
		var mine: Array[Rect2] = LandHoles.of_views({field.id: field})
		var cut: bool = false
		for rect: Rect2 in app.world_terrain.cuts_of(&"ways"):
			cut = cut or (not mine.is_empty() and rect.has_point(app.world_terrain.plan_of(mine[0]).get_center()))
		var well_node: Node = field.find_child("Descent", true, false)
		check(well_node != null and well_node.find_child("Well", true, false) != null and well_node.find_children("*", "MeshInstance3D", true, false).size() > 2,
			"12926's real well and its way are built under the land's hole")
		check(cut and app.world_terrain.cuts_drawn() > 0, "the land cuts 12926's way down's opening (%d cuts drawn)" % app.world_terrain.cuts_drawn())
	# The rule, for every room built round it: a way down the land covers shows its opening, with its way going down into it.
	for other: String in app.window.views:
		var built: MapRoomView = app.window.views[other]
		if is_instance_valid(built) and built.surfaced:
			opening_shown(built)

	# The Shallow Gulf's way down, in a miniature.
	await go("110683")
	var gulf: MapRoomView = app.window.views.get("110683")
	var gulf_arrow: Node = gulf.find_child(RoomExits.WAY_ARROW + "down", true, false) if gulf != null else null
	check(gulf != null and gulf.miniature, "The Shallow Gulf is a room of a miniature")
	check(gulf_arrow != null and (gulf_arrow as Node3D).is_visible_in_tree(), "and shows the arrow over its way down")

	# Map-wide.
	var exits: int = 0
	var doors: int = 0
	var missing: PackedStringArray = []
	var bare_doors: PackedStringArray = []
	var deep: PackedStringArray = []
	var quiet: int = 0
	var layout: MapLayout = catalogue.layout
	var cache: Dictionary = {}
	for id: String in catalogue.rooms:
		var room_exits: Dictionary = catalogue.exits_of(id)
		for direction: String in ["up", "down"]:
			var entry: Dictionary = room_exits.get(direction, {})
			if not MapPresentation.visible_exit(entry):
				continue
			var far: String = RoomWays.far_end(catalogue, id, direction)
			if far.is_empty() or not catalogue.rooms.has(far):
				continue
			exits += 1
			var door: bool = "DOOR" in entry.get("flags", [])
			doors += int(door)
			var way: Dictionary = RoomLayout.placed_ways(catalogue, overlay, id, [], cache).get(direction, {})
			if way.is_empty():
				missing.append("%s %s" % [id, direction])
				continue
			if door and RoomWays.arrow_only(way):
				var back: Dictionary = RoomLayout.placed_ways(catalogue, overlay, far, [], cache).get("down" if direction == "up" else "up", {})
				if back.is_empty() or RoomWays.arrow_only(back):
					bare_doors.append("%s %s -> %s" % [id, direction, far])
			var offset: Vector3i = layout.cell_of(far) - layout.cell_of(id)
			if door and layout.frame_of(far) == layout.frame_of(id) and offset.x == 0 and offset.y == 0 and absi(offset.z) > 1 \
					and str(way.get("placed_by", "")) in ["default", "toward"]:
				deep.append("%s %s -> %s (%d storeys, %s)" % [id, direction, far, absi(offset.z), way.get("placed_by")])
			if layout.realised(id) and (RoomWays.arrow_only(way) or str(way.get("way", "")) == "water"):
				quiet += 1
	print("Map-wide: %d up or down exits to a room of the map, %d of them doors" % [exits, doors])
	check(missing.is_empty(), "Every one has a way placed: missing %s" % [missing])
	check(bare_doors.is_empty(), "No door up or down is its arrow alone at both ends: %s" % [bare_doors])
	print("  doors straight over each other more than a storey apart, placed by the default rules: %d %s" % [deep.size(), deep])
	print("  ways of miniatures' rooms shown by their arrow alone (kept since FIX.217): %d" % quiet)
	print("Door ways smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
