# tier: fast
extends "res://tests/test_support.gd"

# FIX.1682: the hut that stands as a part of a gem row hangs its own door where the model has it, and a hidden way is a wall until it is found:
#   - the hung leaf stands where the uncut part's own leaf node stands at the part's spot, turn and scale (within 2 cm);
#   - a leaf of a way that is hidden and unfound is hidden and a patch of the model's own wall closes the opening, at the wall's plane;
#   - on the signal WayObject follows (found) the patch goes and the leaf shows, opens and shuts, is the room's door for the hover;
#   - a way that is not hidden never gets a patch, and the patch carries no door.
#
#   ./run.sh --headless --script tests/gem_panel_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const PIECE: String = "houses_small_cabin"
const LEAF_NODE: String = "leaf_east_101065"
const KEY: String = "31:east|40:west"
const SOUTH: String = "31:south|40:north"

var failed: bool = false

func _initialize() -> void: call_deferred("run")

class Sides extends SidePieces:
	func _init() -> void:
		loaded = true
		edges = [KEY, SOUTH]
		edge_index = {KEY: 0, SOUTH: 1}
		closed = PackedByteArray([1, 1])
		_walls = PackedInt32Array([-1, -1])
		room_a = PackedStringArray(["31", "31"])
		room_b = PackedStringArray(["40", "40"])
		_lit.resize(2)
		for room: String in ["31", "40"]:
			add_room_tile(room, Vector4i(0, 0, 0, 0))

	func key_of(_ways: BakedEdges, id: String, side: int) -> String:
		for key: String in edges:
			if "%s:%s" % [id, Grid.SIDES[side]] in key.split("|"):
				return key
		return ""

func face(room: String, far: String, dir: String, hidden: bool, at: Array) -> Dictionary:
	return {"room": room, "far": far, "frame": "space:l", "dir": dir, "exit": true, "wall": "kit", "secret": hidden, "covered": hidden,
		"cover": {"of": "kit", "family": "worked", "kit": "", "reach": [0.5, 0.5]} if hidden else null,
		"window": {"at": at, "width": 1.24, "height": 2.26, "depth": 0.3}}

func way(key: String, drawer: String, a: Dictionary, b: Dictionary) -> Dictionary:
	return {"key": key, "kind": "door", "states": ["open", "closed"], "drawer": drawer, "frame": {"kind": WayObject.FREE_FRAME, "size": [1.24, 2.26]},
		"leaf": {"kind": "plank", "material": "timber", "file": "", "hinge": "a", "pivot": "left", "size": [1.24, 2.26]}, "faces": {"a": a, "b": b}}

func town(hidden: bool) -> MapCatalogue:
	var map := MapCatalogue.new()
	LayoutOrder.add_room(map, "40", Vector3i(50, 50, 0))
	LayoutOrder.add_room(map, "31", Vector3i(0, 1, 0), "FIELD", {"south": "40", "east": "40"})
	for direction: String in ["south", "east"]:
		map.room_table.change_exit("31", direction, {"flags": ["EXIT", "DOOR"]})
	BakedFixture.room_rows(map, {"31": {"sky": BakedRooms.OPEN}, "40": {"sky": BakedRooms.OPEN}})
	map.layout.take_grounds({"31": {"f": 0.0}, "40": {"f": 0.0}})
	var pieces := BakedEdges.new()
	pieces.bake_pieces = Sides.new()
	map.set_meta(BakedEdges.HELD, pieces)
	var file := WayRecords.new()
	file.found = true
	file.side_rows = {
		KEY: way(KEY, "model:gem:space:l", face("31", "40", "east", hidden, [8.0, 0.0]), face("40", "31", "west", hidden, [-8.0, 0.0])),
		SOUTH: way(SOUTH, WayObject.DRAWER, face("31", "40", "south", false, [0.0, -8.0]), face("40", "31", "north", false, [0.0, 8.0]))}
	map.set_meta(&"way_records", file)
	return map

func hut_row(map: MapCatalogue, panel: Dictionary) -> Dictionary:
	return {"id": "gem.l", "gem": "instance_front", "piece": null, "space": "space:l", "laid": true, "drawn": true, "centre": [0.0, 0.0], "turn": 0.0, "level": 0.0,
		"base": "pad", "sink": 0.0, "rooms": {"31": "away"}, "carrier": "31", "size": [12.0, 12.0],
		"parts": [{"piece": PIECE, "at": [2.0, 0.0], "turn": 270.0, "scale": 0.6}],
		"leaves": [{"room": "31", "direction": "east", "kind": "from_wall", "piece": PIECE, "panel": panel,
			"nodes": [{"node": LEAF_NODE, "hinge": [-1.205, 0.08, 2.2248], "turn": -80.0}]}]}

func real_panel() -> Dictionary:
	var file := FileAccess.open("res://data/props/imported_pieces.json", FileAccess.READ)
	var pieces: Dictionary = (JSON.parse_string(file.get_as_text()) as Dictionary)["pieces"]
	return pieces[PIECE]["gem"]["leaves"]["openings"]["the way in"]["panel"]

func built(map: MapCatalogue, hidden: bool) -> Array:
	var view := MapRoomView.new()
	root.add_child(view)
	view.id = "31"
	var row: Dictionary = hut_row(map, real_panel())
	var hung: Array[MeshInstance3D] = GemLeaves.hang(view, GemStand.spot_in(row, map.layout, "31"), row, {}, map)
	return [view, hung, row]

func box_of(node: MeshInstance3D) -> AABB:
	return node.global_transform * node.get_aabb()

func span(box: AABB, axis: Vector3) -> Vector2:
	var low: float = axis.dot(box.position)
	var high: float = axis.dot(box.end)
	return Vector2(minf(low, high), maxf(low, high))

func differs(a: AABB, b: AABB) -> float:
	return maxf(maxf(a.position.distance_to(b.position), a.end.distance_to(b.end)), 0.0)

func uncut_leaf_box(view: MapRoomView, map: MapCatalogue, row: Dictionary) -> AABB:
	var part: Dictionary = (row["parts"] as Array)[0]
	var scene: PackedScene = load(NatureKit.path_of(PIECE))
	var uncut: Node3D = scene.instantiate()
	var body: MeshInstance3D = uncut.find_child("castle", true, false)
	var leaf: MeshInstance3D = uncut.find_child(LEAF_NODE, true, false)
	var original: AABB = NatureMeshes.relative_transform(body, uncut) * body.mesh.get_aabb()
	var stood: MeshInstance3D = MapProps.kit_piece({"piece": PIECE}, view)
	var drawn: AABB = stood.mesh.get_aabb()
	var shift := Vector3(drawn.get_center().x - original.get_center().x, drawn.position.y - original.position.y, drawn.get_center().z - original.get_center().z)
	var spot: Transform3D = GemStand.spot_in(row, map.layout, "31") * GemLeaves.part_spot(part, 0.0) * stood.transform
	var local: Transform3D = Transform3D(Basis(), shift) * NatureMeshes.relative_transform(leaf, uncut)
	var box: AABB = spot * local * leaf.mesh.get_aabb()
	uncut.free()
	stood.free()
	return box

func labels(map: MapCatalogue, view: MapRoomView, policy: DiscoveryPolicy) -> Dictionary:
	view.door_entries = [{}, {}, {}, {}]
	for side: int in 4:
		view.door_entries[side] = {"label": "DOOR " + Grid.SIDES[side], "shown_face": 0}
	var holder := Node3D.new()
	holder.name = WayObject.HOLDER
	view.add_child(holder)
	var made: Dictionary = {}
	for key: String in [KEY, SOUTH]:
		for f: String in ["a", "b"]:
			var held: WayObject = WayObject.make(WayRecords.sides(map)[key], f)
			if held == null:
				made["%s %s" % [key, f]] = "not drawn"
				continue
			holder.add_child(held)
			held.frame_node(Callable())
			held.follow(map, null, policy)
			made["%s %s" % [key, f]] = held
	return made

func label_state(made: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: String in made:
		out[key] = made[key] if made[key] is String else ("label" if (made[key] as WayObject).label != null else "no label")
	return out

func run() -> void:
	NatureMeshes.mesh(PIECE)
	var asked: Dictionary = real_panel()
	GemLeaves.PANELS.remove_meta(GemLeaves.CUT)
	var first: int = Time.get_ticks_usec()
	var cut: ArrayMesh = GemLeaves.panel_mesh(PIECE, asked)
	var took: int = Time.get_ticks_usec() - first
	var again: int = Time.get_ticks_usec()
	var kept: ArrayMesh = GemLeaves.panel_mesh(PIECE, asked)
	check(cut != null and kept == cut, "the patch is cut once and kept under its key '%s'" % str(asked["key"]))
	print("gem_panel_smoke: the first cut of the hut's patch took %d us, the next %d us" % [took, Time.get_ticks_usec() - again])
	var map := town(true)
	var policy := DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	var made: Array = built(map, true)
	var view: MapRoomView = made[0]
	var hung: Array[MeshInstance3D] = made[1]
	var row: Dictionary = made[2]
	check(hung.size() == 1, "the hut's leaf is hung on its exit (%d)" % hung.size())
	if hung.size() != 1:
		end_test(1)
		return
	var leaf: MeshInstance3D = hung[0]
	var wanted: AABB = uncut_leaf_box(view, map, row)
	var got: AABB = box_of(leaf)
	check(differs(wanted, got) <= 0.02, "the hung leaf stands where the uncut part's own leaf node stands (off by %.3f m): %s against %s" % [differs(wanted, got), got, wanted])
	var stood: MeshInstance3D = MapProps.kit_piece({"piece": PIECE}, view)
	GemStand.lift(stood, view)
	check(GemStand.lift_gain(Palette.mean_colour(stood.mesh, 0)) > 1.0, "the hut's body is lifted (gain %.2f)" % GemStand.lift_gain(Palette.mean_colour(stood.mesh, 0)))
	var panel: Node3D = view.get_node_or_null(GemLeaves.PANEL + "east") as Node3D
	check(panel != null, "a hidden way's leaf has its wall patch")
	if panel == null:
		end_test(1)
		return
	var wall: MeshInstance3D = panel.get_node("Wall")
	GemStand.lift_hung([leaf, wall], view, false)
	var body_look: Material = stood.get_surface_override_material(0)
	check(body_look != null and leaf.get_surface_override_material(0) == body_look and wall.get_surface_override_material(0) == body_look, "body, leaf and patch of the part take the one lift")
	check(panel.is_visible_in_tree() and not leaf.is_visible_in_tree(), "unfound: the patch shows and the leaf node does not (%s, %s)" % [panel.is_visible_in_tree(), leaf.is_visible_in_tree()])
	check(WayLid.door_leaves(view, "east").size() == 1 and WayLid.shown_leaves(view, "east").is_empty(), "unfound: the leaf is the way's, and none of it can be hit, hovered or labelled")
	var patch: AABB = box_of(wall)
	var spec: Dictionary = real_panel()
	var scale: float = 0.6
	var basis: Basis = panel.global_transform.basis.orthonormalized()
	var out: Vector3 = basis * Vector3.BACK
	var along: Vector3 = basis * Vector3.RIGHT
	var rect: Array = spec["rect"]
	var ramp: float = float(spec["ramp"])
	var wide: float = (float(rect[1]) - float(rect[0]) + 2.0 * ramp) * scale
	var high: float = (float(rect[3]) + ramp - float(rect[2])) * scale
	var patch_across: Vector2 = span(patch, along)
	var leaf_across: Vector2 = span(got, along)
	check(absf(patch_across.y - patch_across.x - wide) <= 0.03, "the patch is as wide as the door frame and its ease: %.3f against %.3f" % [patch_across.y - patch_across.x, wide])
	check(absf(patch.size.y - high) <= 0.03, "and as high: %.3f against %.3f" % [patch.size.y, high])
	check(patch_across.x <= leaf_across.x - 0.1 and patch_across.y >= leaf_across.y + 0.1, "the patch covers the opening and the posts beside it")
	check(patch.position.y <= got.position.y + 0.01 and patch.end.y >= got.end.y + 0.1, "and the lintel over it")
	var front_patch: float = span(patch, out).y
	var front_leaf: float = span(got, out).y
	check(front_patch >= front_leaf + float(spec["front"]) * scale * 0.5, "the patch stands in front of the posts, not in the niche (%.3f against %.3f)" % [front_patch, front_leaf])
	check(Door.of(wall) == null and wall.get_child_count() == 0 and not wall.is_in_group(WayObject.GROUP), "the patch is no door and names none")
	check(wall.get_script() == null and not wall.has_meta(Door.META), "no door meta on the patch")
	var door_nodes: Array[MeshInstance3D] = WayLid.door_leaves(view, "east")
	check(not door_nodes.has(wall) and door_nodes.has(leaf), "the room's door for the exit is the leaf, never the patch")

	policy.visit("31")
	var drawn: Dictionary = labels(map, view, policy)
	print("gem_panel_smoke: unfound, ways drawn and their labels: ", label_state(drawn))
	policy.learn("31", "east")
	policy.learn("31", "south")
	print("gem_panel_smoke: found, ways drawn and their labels: ", label_state(drawn))
	check(not panel.is_visible_in_tree() and leaf.is_visible_in_tree(), "found: the patch is gone and the leaf shows (%s, %s)" % [panel.is_visible_in_tree(), leaf.is_visible_in_tree()])
	check(WayLid.shown_leaves(view, "east").size() == 1, "found: the leaf can be hit and hovered")
	var shut: AABB = box_of(leaf)
	WayLid.set_door_open(view, "east", true, false, false)
	check(differs(box_of(leaf), shut) > 0.3, "found, the door opens")
	WayLid.set_door_open(view, "east", false, false, false)
	check(differs(box_of(leaf), shut) <= 0.001, "and shuts")
	policy.configure(map, {}, true)
	check(panel.is_visible_in_tree() and not leaf.is_visible_in_tree(), "Discovery configured again: hidden again")
	policy.configure(map, {}, false)
	check(not panel.is_visible_in_tree() and leaf.is_visible_in_tree(), "Discovery off: the door is the leaf")
	view.queue_free()

	var open_map := town(false)
	DiscoveryPolicy.of(open_map).configure(open_map, {}, true)
	var plain: Array = built(open_map, false)
	var plain_view: MapRoomView = plain[0]
	check(plain_view.get_node_or_null(GemLeaves.PANEL + "east") == null, "a way that is not hidden never gets a patch")
	check((plain[1] as Array).size() == 1 and (plain[1][0] as MeshInstance3D).is_visible_in_tree(), "its leaf shows")
	plain_view.queue_free()
	await process_frame
	print("gem_panel_smoke: %s" % ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)
