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
	map.layout.ground = GroundHeight.new()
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
	return pieces[PIECE]["gem"]["leaves"]["openings"]["101065 east"]["panel"]

func built(map: MapCatalogue, hidden: bool) -> Array:
	var view := MapRoomView.new()
	root.add_child(view)
	view.id = "31"
	var row: Dictionary = hut_row(map, real_panel())
	var hung: Array[MeshInstance3D] = GemLeaves.hang(view, GemStand.spot_in(row, map.layout, "31"), row, {}, map)
	return [view, hung, row]

func box_of(node: MeshInstance3D) -> AABB:
	return node.global_transform * node.get_aabb()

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
	var spot: Transform3D = GemStand.spot_in(row, map.layout, "31") * GemStand.part_spot(part, 0.0) * stood.transform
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
	var mesh: ArrayMesh = GemLeaves.panel_mesh(PIECE, real_panel())
	print("gem_panel_smoke: panel mesh ", mesh.get_aabb() if mesh != null else "null", " side row empty: ", WayRecords.side_row(map, "31", "east").is_empty(),
			" conceals: ", DiscoveryPolicy.row_conceals(WayRecords.side_row(map, "31", "east")))
	var dbg: Node3D = (load(NatureKit.path_of(PIECE)) as PackedScene).instantiate()
	for m: Node in dbg.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var ar: Array = mi.mesh.surface_get_arrays(0)
		var vv: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var nn: Variant = ar[Mesh.ARRAY_NORMAL]
		var uu: Variant = ar[Mesh.ARRAY_TEX_UV]
		var ii: Variant = ar[Mesh.ARRAY_INDEX]
		print("gem_panel_smoke: ", mi.name, " surfaces ", mi.mesh.get_surface_count(), " v ", vv.size(), " n ", (nn as PackedVector3Array).size() if nn != null else -1, " uv ", (uu as PackedVector2Array).size() if uu != null else -1, " idx ", (ii as PackedInt32Array).size() if ii != null else -1, " aabb ", mi.mesh.get_aabb(), " rel ", NatureMeshes.relative_transform(mi, dbg), " cut ", GemLeaves.is_cut(NatureKit.entry_of(PIECE)), " leaf ", GemLeaves.is_leaf(mi))
	var panel: Node3D = view.get_node_or_null(GemLeaves.PANEL + "east") as Node3D
	check(panel != null, "a hidden way's leaf has its wall patch")
	if panel == null:
		end_test(1)
		return
	var wall: MeshInstance3D = panel.get_node("Wall")
	check(panel.is_visible_in_tree() and not leaf.is_visible_in_tree(), "unfound: the patch shows and the leaf node does not (%s, %s)" % [panel.is_visible_in_tree(), leaf.is_visible_in_tree()])
	var patch: AABB = box_of(wall)
	var turn: Vector3 = panel.global_transform.basis * Vector3.FORWARD
	check(absf(patch.size.y - got.size.y) <= 0.06, "the patch is as high as the opening: %.2f against %.2f" % [patch.size.y, got.size.y])
	var along: Vector3 = Vector3.UP.cross(panel.global_transform.basis * Vector3.BACK).normalized()
	var width_patch: float = absf(along.dot(patch.size))
	check(absf(width_patch - absf(along.dot(got.size))) <= 0.06, "the patch is as wide as the opening: %.2f against %.2f" % [width_patch, absf(along.dot(got.size))])
	var out: Vector3 = panel.global_transform.basis * Vector3.BACK
	var front_patch: float = maxf(out.dot(patch.position), out.dot(patch.end))
	var front_leaf: float = maxf(out.dot(got.position), out.dot(got.end))
	check(front_patch >= front_leaf - 0.005, "the patch stands at the wall's plane, in front of the shut leaf (%.3f against %.3f)" % [front_patch, front_leaf])
	check(Door.of(wall) == null and wall.get_child_count() == 0 and not wall.is_in_group(WayObject.GROUP), "the patch is no door and names none")
	check(wall.get_script() == null and not wall.has_meta(Door.META), "no door meta on the patch")
	var door_nodes: Array[MeshInstance3D] = WayLid.door_leaves(view, "east")
	check(not door_nodes.has(wall) and door_nodes.has(leaf), "the room's door for the exit is the leaf, never the patch")
	check(turn.is_finite(), "ok")

	policy.visit("31")
	var drawn: Dictionary = labels(map, view, policy)
	print("gem_panel_smoke: unfound, ways drawn and their labels: ", label_state(drawn))
	policy.learn("31", "east")
	policy.learn("31", "south")
	print("gem_panel_smoke: found, ways drawn and their labels: ", label_state(drawn))
	check(not panel.is_visible_in_tree() and leaf.is_visible_in_tree(), "found: the patch is gone and the leaf shows (%s, %s)" % [panel.is_visible_in_tree(), leaf.is_visible_in_tree()])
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
