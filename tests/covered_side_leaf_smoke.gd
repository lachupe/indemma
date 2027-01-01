# tier: fast
extends "res://tests/test_support.gd"

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const WayFixture = preload("res://tests/way_fixture.gd")
const NEAR: float = 0.002
const ROOMS: Dictionary[String, String] = {"a": "1", "b": "2"}
const DIRS: Dictionary[String, String] = {"a": "east", "b": "west"}
const DEEP: Dictionary[String, Dictionary] = {
	"slab": {"material": "stone", "slab": {"family": "worked", "kit": ""}, "found_leaf": "boulder", "found_material": "rock"},
	"boulder": {"material": "rock"},
	"heap": {"material": "rock"},
	"furniture": {"material": "timber", "slab": {"family": "worked", "kit": ""}, "furniture": {"piece": "barrel", "width": 0.45, "height": 1.3, "depth": 0.4, "lie": 0}},
	"shelf": {"kind": "furniture", "material": "timber", "slab": {"family": "worked", "kit": ""}, "furniture": {"piece": "shelf", "width": 0.9, "height": 3.2, "depth": 0.4, "lie": 0}},
	"cloth": {"material": "cloth", "cloth": "folded"},
	"thicket": {"material": "growth", "growth": {"style": "thicket", "tall": 1.0, "thorny": false}},
	"branches": {"material": "growth"},
	"burrow": {"material": "earth"},
}

var failed: bool = false
var map: MapCatalogue
var policy: DiscoveryPolicy
var doors: WayFixture.FakeDoors
var views: Dictionary[String, MapRoomView] = {}

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	build()
	for shown: String in ["a", "b"]:
		for kind: String in DEEP:
			check_deep(kind, shown)
		check_thin(shown)
		check_set_back(shown)
		check_past_the_line(shown)
		check_label(shown)
		check_open_and_found(shown)
		for kind: String in ["thicket", "branches", "boulder"]:
			check_over_cover(kind, shown)
		for kind: String in ["boulder", "heap"]:
			check_behind_wall(kind, shown)
		check_low_leaf(shown)
		check_hidden_behind("numenorean", shown)
		check_hidden_behind("", shown)
		check_seen_through(shown)
		check_found_in_timber(shown)
		check_found_in_metal(shown)
	check_when()
	print("covered_side_leaf_smoke: %s" % ("FAILED" if failed else "ok"))
	PlacePeople.reset()
	end_test(1 if failed else 0)

func build() -> void:
	map = MapCatalogue.new()
	LayoutOrder.add_room(map, "1", Vector3i(0, 0, 0), "INDOORS", {}, {"area": "Delving"})
	LayoutOrder.add_room(map, "2", Vector3i(1, 0, 0), "INDOORS", {}, {"area": "Delving"})
	for f: String in ROOMS:
		map.room_table.set_exit(ROOMS[f], DIRS[f], {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "door", "outgoing": [ROOMS[other(f)]]})
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the made-up map's edges are baked")
	for f: String in ROOMS:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, ROOMS[f])
		RoomMaterials.dress(view, map, overlay)
		views[f] = view
	doors = WayFixture.FakeDoors.new()
	root.add_child(doors)
	policy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)

func other(f: String) -> String:
	return "b" if f == "a" else "a"

func row_of(shown: String, leaf: Dictionary) -> Dictionary:
	var row: Dictionary = WayFixture.row_between("1", 2, "2", leaf.merged({"hinge": shown}), true, 1.4, 2.4, 0.6, true)
	for f: String in ROOMS:
		row["faces"][f]["covered"] = f != shown
	row["faces"][shown].merge({"secret": false, "cover": null}, true)
	return row

func hang(row: Dictionary, f: String, tall: float = 1.0) -> WayObject:
	var view: MapRoomView = views[f]
	var holder: Node3D = view.get_node_or_null(WayObject.HOLDER) as Node3D
	if holder == null:
		holder = Node3D.new()
		holder.name = WayObject.HOLDER
		view.add_child(holder)
	var way: WayObject = WayObject.make(row, f, tall)
	holder.add_child(way)
	way.follow(map, doors, policy)
	return way

func drop(ways: Array[WayObject]) -> void:
	for way: WayObject in ways:
		way.still_leaves()
		way.get_parent().remove_child(way)
		way.free()

func extent(way: WayObject, node_name: String) -> AABB:
	var out := AABB()
	var first: bool = true
	var home: Transform3D = way.global_transform.affine_inverse()
	for piece: MeshInstance3D in WayFixture.pieces(way, node_name):
		var at: Transform3D = home * piece.global_transform
		for surface: int in range(piece.mesh.get_surface_count()):
			for point: Vector3 in (GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
				out = AABB(at * point, Vector3.ZERO) if first else out.expand(at * point)
				first = false
	return out

func collider_end(way: WayObject) -> float:
	var body: Node3D = way.get_node_or_null(WayObject.LEAF_NODE + "/Collider") as Node3D
	if body == null:
		return -INF
	var board: CollisionShape3D = body.get_child(0) as CollisionShape3D
	return (way.global_transform.affine_inverse() * board.global_transform).origin.z + (board.shape as BoxShape3D).size.z * 0.5

func alike(one: AABB, two: AABB) -> bool:
	return one.position.distance_to(two.position) < NEAR and one.end.distance_to(two.end) < NEAR

func check_kept(said: String, open_way: WayObject, covered_way: WayObject) -> AABB:
	var kept: AABB = extent(open_way, WayObject.LEAF_NODE)
	var cover: AABB = extent(covered_way, WayObject.COVER_NODE)
	check(open_way.shown == WayObject.LEAF and kept.has_volume(), "%s: the room that sees the door has its leaf (%s, %s)" % [said, open_way.shown, kept])
	check(covered_way.shown == WayObject.COVER and cover.has_volume() and WayFixture.pieces(covered_way).is_empty(), "%s: the other room has its cover and no leaf" % said)
	check(cover.end.z <= -kept.end.z + NEAR, "%s: the leaf ends before the other room's cover begins (leaf to %.3f, cover from %.3f)" % [said, kept.end.z, -cover.end.z])
	check(collider_end(open_way) <= maxf(kept.end.z, 0.0) + NEAR, "%s: its collider stands on its own side too (%.3f)" % [said, collider_end(open_way)])
	return kept

## The baked bookcase door of a worked house: from the other room, every line of sight at the kept leaf meets the cover first.
func check_hidden_behind(kit: String, shown: String) -> void:
	var said: String = "bookcase behind the '%s' cover, seen from %s" % [kit, shown]
	policy.configure(map, {}, true)
	var row: Dictionary = row_of(shown, {"kind": "furniture", "material": "timber", "family": "furniture",
			"furniture": {"piece": "shelf", "width": 0.9, "height": 3.2, "depth": 0.4, "lie": 0}, "size": [4.0, 4.15]})
	for f: String in ROOMS:
		row["faces"][f]["window"].merge({"width": 4.0, "height": 4.15, "depth": 0.15 if f != shown else 0.5, "near": 0.5 if f != shown else 0.15}, true)
	row["faces"][other(shown)]["cover"] = {"family": "worked", "kit": kit, "of": "kit", "reach": [0.5, 0.15]}
	var open_way: WayObject = hang(row, shown)
	var covered_way: WayObject = hang(row, other(shown))
	var kept: AABB = extent(open_way, WayObject.LEAF_NODE)
	var cover: AABB = extent(covered_way, WayObject.COVER_NODE)
	var faces: PackedVector3Array = []
	var home: Transform3D = covered_way.global_transform.affine_inverse()
	for piece: MeshInstance3D in WayFixture.pieces(covered_way, WayObject.COVER_NODE):
		var at: Transform3D = home * piece.global_transform
		for point: Vector3 in piece.mesh.get_faces():
			faces.append(at * point)
	var open_lines: int = 0
	for i: int in range(20):
		for j: int in range(20):
			var x: float = lerpf(-kept.end.x, -kept.position.x, (i + 0.5) / 20.0)
			var y: float = lerpf(maxf(kept.position.y, 0.0), kept.end.y, (j + 0.5) / 20.0)
			var hit: bool = false
			for k: int in range(0, faces.size(), 3):
				if Geometry3D.ray_intersects_triangle(Vector3(x, y, -5.0), Vector3.BACK, faces[k], faces[k + 1], faces[k + 2]) != null:
					hit = true
					break
			open_lines += 0 if hit else 1
	print("%s: leaf %s, cover %s, %d of 400 lines pass the cover" % [said, kept, cover, open_lines])
	check(open_lines == 0, "%s: the cover hides the whole leaf (%d of 400 lines pass it)" % [said, open_lines])
	drop([open_way, covered_way] as Array[WayObject])

func check_deep(kind: String, shown: String) -> void:
	var said: String = "%s seen from %s" % [kind, shown]
	policy.configure(map, {}, true)
	var row: Dictionary = row_of(shown, (DEEP[kind] as Dictionary).merged({"kind": kind}))
	var open_way: WayObject = hang(row, shown)
	var covered_way: WayObject = hang(row, other(shown))
	var kept: AABB = check_kept(said, open_way, covered_way)
	check(kept.end.z <= NEAR, "%s: nothing of an unfound door's leaf passes the line between the rooms (%.3f)" % [said, kept.end.z])
	policy.configure(map, {}, false)
	open_way.refresh()
	covered_way.refresh()
	check(covered_way.shown == WayObject.NOTHING, "%s: no cover on a known way (%s)" % [said, covered_way.shown])
	if DEEP[kind].has("found_leaf"):
		check(open_way.hung_kind() == str(DEEP[kind]["found_leaf"]), "%s: known, the leaf is the one the row names for a found door, at once (%s)" % [said, open_way.hung_kind()])
	else:
		var whole: AABB = extent(open_way, WayObject.LEAF_NODE)
		check(whole.end.z > 0.1, "%s: this leaf is built for both rooms, so the rule has something to hold (%.3f)" % [said, whole.end.z])
		check(absf(whole.position.x - kept.position.x) < NEAR and absf(whole.size.x - kept.size.x) < NEAR and absf(whole.position.y - kept.position.y) < NEAR
				and absf(whole.size.y - kept.size.y) < NEAR, "%s: from its own room the kept leaf has the whole one's outline (%s, %s)" % [said, kept, whole])
		check(kept.position.z <= whole.position.z + NEAR and kept.position.z >= minf(whole.position.z, -0.3) - NEAR,
				"%s: and its front, no further into the room than the leaf or the wall's face stood (%.3f, %.3f)" % [said, kept.position.z, whole.position.z])
		var fresh: WayObject = hang(row, shown)
		check(alike(whole, extent(fresh, WayObject.LEAF_NODE)), "%s: with Discovery off the leaf is what it is when it was never kept back" % said)
		drop([fresh] as Array[WayObject])
		policy.configure(map, {}, true)
		open_way.refresh()
		check(alike(kept, extent(open_way, WayObject.LEAF_NODE)), "%s: unknown again, kept back again" % said)
	drop([open_way, covered_way] as Array[WayObject])

func check_thin(shown: String) -> void:
	policy.configure(map, {}, true)
	var row: Dictionary = row_of(shown, {"kind": "plank", "opening": {"depth": 0.6}})
	var open_way: WayObject = hang(row, shown)
	var covered_way: WayObject = hang(row, other(shown))
	var kept: AABB = check_kept("plank seen from %s" % shown, open_way, covered_way)
	policy.configure(map, {}, false)
	open_way.refresh()
	check(alike(kept, extent(open_way, WayObject.LEAF_NODE)), "a leaf that stands on its own side anyway is not touched, found or not (%s)" % kept)
	drop([open_way, covered_way] as Array[WayObject])

func check_set_back(shown: String) -> void:
	policy.configure(map, {}, true)
	var row: Dictionary = row_of(shown, {"kind": "field_gate"})
	var open_way: WayObject = hang(row, shown)
	var covered_way: WayObject = hang(row, other(shown))
	var kept: AABB = check_kept("field gate seen from %s" % shown, open_way, covered_way)
	policy.configure(map, {}, false)
	open_way.refresh()
	var whole: AABB = extent(open_way, WayObject.LEAF_NODE)
	check(kept.end.z <= NEAR and whole.end.z > 0.1, "a gate that hangs beyond the line is set back over it (%.3f, %.3f)" % [kept.end.z, whole.end.z])
	check(kept.size.distance_to(whole.size) < NEAR, "and keeps its shape and thickness (%s, %s)" % [kept.size, whole.size])
	drop([open_way, covered_way] as Array[WayObject])

func check_past_the_line(shown: String) -> void:
	policy.configure(map, {}, true)
	var row: Dictionary = row_of(shown, {"kind": "plank"})
	row["faces"][shown]["window"]["near"] = -0.1
	var open_way: WayObject = hang(row, shown)
	var covered_way: WayObject = hang(row, other(shown))
	var kept: AABB = check_kept("plank in a wall beyond the line, seen from %s" % shown, open_way, covered_way)
	check(kept.size.z > 0.1, "a thin leaf in a wall that stands beyond the line keeps its thickness, the cover makes room (%s)" % kept)
	drop([open_way, covered_way] as Array[WayObject])

func course_row(shown: String, leaf: Dictionary, mesh: String, stones: Array) -> Dictionary:
	var row: Dictionary = row_of(shown, leaf)
	row["faces"][other(shown)].merge({"wall": "course:made_up", "cover": {"of": "course", "kind": "made_up", "mesh": mesh, "piece": 1.8, "colour": "3f6232", "stones": stones}}, true)
	return row

func check_over_cover(kind: String, shown: String) -> void:
	var said: String = "%s over a low course, seen from %s" % [kind, shown]
	policy.configure(map, {}, true)
	var top: float = 1.3
	var row: Dictionary = course_row(shown, (DEEP[kind] as Dictionary).merged({"kind": kind}), "thicket",
			[["thicket", 0, 0.0, 0.0, 0.0, 1.0, 0.9, 0.0, "3f6232"], ["thicket", 0, 0.0, -0.2, 0.0, 2.0, top + 0.2, 0.0, "3f6232"]])
	var way: WayObject = hang(row, shown)
	var covered_way: WayObject = hang(row, other(shown))
	var secret: String = ROOMS[other(shown)]
	var rooms: Array[String] = [secret, ROOMS[shown], "3"]
	var hidden: Array[String] = [secret, "3"]
	check_leaf_from(way, rooms, hidden, said)
	check(covered_way.shown == WayObject.COVER and WayFixture.pieces(covered_way).is_empty(), "%s: the other room has its cover and no leaf" % said)
	var kept: AABB = extent(way, WayObject.LEAF_NODE)
	check(kept.end.y > top, "%s: the leaf as built stands above the other room's cover (%.3f over %.3f)" % [said, kept.end.y, top])
	check(kept.end.z <= NEAR, "%s: and none passes the line (%.3f)" % [said, kept.end.z])
	policy.configure(map, {}, false)
	way.refresh()
	var whole: AABB = extent(way, WayObject.LEAF_NODE)
	check(whole.end.y > top + 0.3, "%s: with Discovery off the leaf has its own height (%.3f)" % [said, whole.end.y])
	check(absf(whole.end.y - kept.end.y) < NEAR and absf(whole.position.y - kept.position.y) < NEAR and absf(whole.size.y - kept.size.y) < NEAR,
			"%s: from its own room the leaf is whole, at its own height (%s, %s)" % [said, kept, whole])
	check(absf(whole.position.x - kept.position.x) < NEAR and absf(whole.size.x - kept.size.x) < NEAR, "%s: and as wide" % said)
	var fresh: WayObject = hang(row, shown)
	check(alike(whole, extent(fresh, WayObject.LEAF_NODE)), "%s: and is what it is when it was never kept" % said)
	drop([fresh] as Array[WayObject])
	check_leaf_from(way, rooms, [], "%s with Discovery off" % said)
	policy.configure(map, {}, true)
	way.refresh()
	check_leaf_from(way, rooms, hidden, "%s shut and unfound again" % said)
	var key: String = doors.key_of(map, ROOMS[shown])
	doors.open(key, DIRS[shown], true)
	check_leaf_from(way, rooms, [], "%s open" % said)
	doors.open(key, DIRS[shown], false)
	check_leaf_from(way, rooms, hidden, "%s shut again" % said)
	policy.learn(secret, DIRS[other(shown)])
	check_leaf_from(way, rooms, [], "%s found" % said)
	drop([way, covered_way] as Array[WayObject])

func stands_past(way: WayObject, wall: float) -> bool:
	return extent(way, WayObject.LEAF_NODE).end.y > wall

func check_behind_wall(kind: String, shown: String) -> void:
	var said: String = "%s behind a kit wall, seen from %s" % [kind, shown]
	policy.configure(map, {}, true)
	var secret: String = ROOMS[other(shown)]
	var rooms: Array[String] = [secret, ROOMS[shown], "3"]
	var hidden: Array[String] = [secret, "3"]
	var none: Array[String] = []
	for wall: float in [4.15, 9.0]:
		var row: Dictionary = row_of(shown, (DEEP[kind] as Dictionary).merged({"kind": kind, "size": [2.7, 3.4]}))
		for f: String in ROOMS:
			row["faces"][f]["window"].merge({"width": 2.7, "height": 3.4}, true)
		row["faces"][other(shown)].merge({"cover": {"family": "worked", "kit": "", "of": "kit", "reach": [0.5, 0.15]}, "flanks": [wall, 9.0]}, true)
		var way: WayObject = hang(row, shown)
		var past: bool = stands_past(way, wall)
		check(past == (wall < 9.0), "%s: the door's rock stands over a wall of %.2f or not (%s)" % [said, wall, past])
		check_leaf_from(way, rooms, hidden if past else none, "%s of %.2f" % [said, wall])
		way.draw_state(false, true)
		check_leaf_from(way, rooms, hidden if past else none, "%s of %.2f, its near side known" % [said, wall])
		policy.learn(secret, DIRS[other(shown)])
		check_leaf_from(way, rooms, none, "%s of %.2f, found" % [said, wall])
		policy.configure(map, {}, true)
		drop([way] as Array[WayObject])
	for wide: float in [2.0, 9.0]:
		var course: Dictionary = course_row(shown, (DEEP[kind] as Dictionary).merged({"kind": kind}), "rock", [["rock", 0, 0.0, 0.0, 0.0, wide, 9.0, 0.0, "3f6232"]])
		course["faces"][other(shown)]["flanks"] = null
		var beside: WayObject = hang(course, shown)
		check_leaf_from(beside, rooms, hidden if wide < 9.0 else none, "%s, a course %.1f wide" % [said, wide])
		drop([beside] as Array[WayObject])

func check_low_leaf(shown: String) -> void:
	policy.configure(map, {}, true)
	var leaf: Dictionary = {"kind": "field_gate"}
	var beside: WayObject = hang(row_of(shown, leaf), shown)
	var under: WayObject = hang(course_row(shown, leaf, "thicket", [["thicket", 0, 0.0, 0.0, 0.0, 9.0, 5.0, 0.0, "3f6232"]]), shown)
	check(alike(extent(beside, WayObject.LEAF_NODE), extent(under, WayObject.LEAF_NODE)), "a leaf lower than the cover keeps its height")
	drop([beside, under] as Array[WayObject])

func check_seen_through(shown: String) -> void:
	policy.configure(map, {}, true)
	var fence: Array = [["fence", 0, 0.0, 0.0, 0.0, 1.4, 3.0, 0.0, "8b6b45"]]
	var row: Dictionary = course_row(shown, {"kind": "field_gate"}, "fence", fence)
	var way: WayObject = hang(row, shown)
	var covered_way: WayObject = hang(row, other(shown))
	var hidden: String = ROOMS[other(shown)]
	var rooms: Array[String] = [hidden, ROOMS[shown], "3"]
	var hidden_rooms: Array[String] = [hidden, "3"]
	var gate: AABB = extent(way, WayObject.LEAF_NODE)
	check(gate.end.y < 3.0 - 0.05, "the gate stands lower than the fence, so the fence's rails hide it (%.3f)" % gate.end.y)
	check_leaf_from(way, rooms, hidden_rooms, "unfound behind a fence")
	check(covered_way.shown == WayObject.COVER, "the fence's own cover closes the line there")
	InsideOnly.follow(self, ROOMS[shown])
	check(is_finite(collider_end(way)) and not WayFixture.swung_open(way), "and the leaf's collider stays")
	var key: String = doors.key_of(map, ROOMS[shown])
	doors.open(key, DIRS[shown], true)
	check_leaf_from(way, rooms, [], "open")
	doors.open(key, DIRS[shown], false)
	check_leaf_from(way, rooms, hidden_rooms, "shut again")
	policy.configure(map, {}, false)
	way.refresh()
	check_leaf_from(way, rooms, [], "with Discovery off")
	policy.configure(map, {}, true)
	way.refresh()
	policy.learn(hidden, DIRS[other(shown)])
	check_leaf_from(way, rooms, [], "found")
	drop([way, covered_way] as Array[WayObject])
	policy.configure(map, {}, true)
	var low: Dictionary = {"kind": "field_gate", "size": [1.4, 1.0]}
	var hedge_row: Dictionary = course_row(shown, low, "thicket", [["thicket", 0, 0.0, 0.0, 0.0, 2.0, 1.5, 0.0, "3f6232"]])
	var hedge: WayObject = hang(hedge_row, shown)
	var covered_hedge: WayObject = hang(hedge_row, other(shown))
	var low_top: AABB = extent(hedge, WayObject.LEAF_NODE)
	check(low_top.end.y < 1.5 - 0.05, "the low leaf stands under the hedge's top (%.3f)" % low_top.end.y)
	check_leaf_from(hedge, rooms, [], "low leaf behind a hedge")
	var tall_row: Dictionary = course_row(shown, {"kind": "field_gate", "size": [1.4, 2.4]}, "thicket", [["thicket", 0, 0.0, 0.0, 0.0, 2.0, 1.5, 0.0, "3f6232"]])
	var full: WayObject = hang(tall_row, shown)
	check_leaf_from(full, rooms, hidden_rooms, "a leaf over the hedge")
	var small: WayObject = hang(tall_row, shown, 0.5)
	check_leaf_from(small, rooms, [], "the same leaf in a room drawn half as high")
	drop([hedge, covered_hedge, full, small] as Array[WayObject])

func check_leaf_from(way: WayObject, rooms: Array[String], hidden: Array[String], said: String) -> void:
	for room: String in rooms:
		InsideOnly.follow(self, room)
		var leaf: Node3D = way.get_node(WayObject.LEAF_NODE) as Node3D
		check(leaf.visible != (room in hidden), "%s: from room %s the leaf is %s" % [said, room, "drawn" if leaf.visible else "not drawn"])

func check_label(shown: String) -> void:
	policy.configure(map, {}, true)
	var row: Dictionary = row_of(shown, {"kind": "plank"})
	var way: WayObject = hang(row, shown)
	if way.label == null:
		way.label = RoomExits.marker_label("door", Vector3.UP * 2.8, Color.WHITE, way)
		way.refresh()
	for room: String in [ROOMS[other(shown)], ROOMS[shown]]:
		InsideOnly.follow(self, room)
		check(way.label.visible == (room == ROOMS[shown]), "unfound: the door's name is read in room %s only (in %s: %s)" % [ROOMS[shown], room, way.label.visible])
	policy.learn(ROOMS[other(shown)], DIRS[other(shown)])
	InsideOnly.follow(self, ROOMS[other(shown)])
	check(way.label.visible, "found: the name is there for both rooms")
	drop([way] as Array[WayObject])

func check_open_and_found(shown: String) -> void:
	policy.configure(map, {}, true)
	var row: Dictionary = row_of(shown, {"kind": "boulder", "material": "rock"})
	var way: WayObject = hang(row, shown)
	var key: String = doors.key_of(map, ROOMS[shown])
	check(way.kept_back, "unfound and shut: kept to its own room")
	doors.open(key, DIRS[shown], true)
	check(not way.kept_back and WayFixture.swung_open(way), "open: whole, and swung as any door")
	doors.open(key, DIRS[shown], false)
	check(way.kept_back and not WayFixture.swung_open(way), "shut again and still unfound: kept back again")
	var made: int = way.made
	policy.learn(ROOMS[other(shown)], DIRS[other(shown)])
	check(not way.kept_back and way.made == made + 1 and way.hung_found(), "found: whole at once, its leaf hung again once as a found door's")
	drop([way] as Array[WayObject])

func hung_mesh(way: WayObject) -> Mesh:
	var leaves: Array[MeshInstance3D] = WayObject.hung_leaves(way)
	return leaves[0].mesh if not leaves.is_empty() else null

func check_found_in_timber(shown: String) -> void:
	policy.configure(map, {}, true)
	var leaf: Dictionary = {"kind": "kit", "material": "stone", "plain": true}
	var stone: WayObject = hang(row_of(shown, leaf), shown)
	var way: WayObject = hang(row_of(shown, leaf.merged({"found_leaf": "kit", "found_material": "timber"})), shown)
	check(hung_mesh(way) == hung_mesh(stone) and way.leaf_material() == "stone" and way.leaf_kind() == "kit",
			"unfound: the door is what it was, %s" % way.leaf_material())
	check(alike(extent(way, WayObject.LEAF_NODE), extent(stone, WayObject.LEAF_NODE)), "unfound: and stands where it stood")
	policy.learn(ROOMS[other(shown)], DIRS[other(shown)])
	way.refresh()
	check(way.hung_found() and way.leaf_material() == "timber" and hung_mesh(way) == CaveKit.door_leaf(false),
			"found: the timber leaf hangs (%s, %s)" % [way.leaf_material(), hung_mesh(way)])
	drop([stone, way] as Array[WayObject])

func check_found_in_metal(shown: String) -> void:
	policy.configure(map, {}, true)
	var leaf: Dictionary = {"kind": "kit", "material": "stone", "plain": true}
	var way: WayObject = hang(row_of(shown, leaf.merged({"found_leaf": "board", "found_material": "iron"})), shown)
	check(way.leaf_material() == "stone" and way.leaf_kind() == "kit", "unfound: no word of metal (%s, %s)" % [way.leaf_kind(), way.leaf_material()])
	policy.learn(ROOMS[other(shown)], DIRS[other(shown)])
	way.refresh()
	check(way.leaf_material() == "iron" and way.leaf_kind() == "plank", "found: a door of iron (%s, %s)" % [way.leaf_kind(), way.leaf_material()])
	drop([way] as Array[WayObject])

func check_when() -> void:
	var row: Dictionary = row_of("b", {"kind": "slab"})
	check(WayObject.keeps_to_own_room(row, "b", false, false), "one face covered, shut and unfound: the leaf keeps to its room")
	check(not WayObject.keeps_to_own_room(row, "b", true, false) and not WayObject.keeps_to_own_room(row, "b", false, true), "open or found: it does not")
	row["faces"]["a"]["frame"] = "space:den"
	check(not WayObject.keeps_to_own_room(row, "b", false, false), "the covered face in another frame: each room has its own leaf")
	row["faces"]["a"].merge({"frame": "world", "secret": false, "cover": null}, true)
	check(not WayObject.keeps_to_own_room(row, "b", false, false), "no covered face: a door for both rooms")
