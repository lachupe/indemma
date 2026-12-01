# tier: fast
extends "res://tests/test_support.gd"
# DoorLeafDispatch (FEAT.217 client half, prepared): a baked door record's `leaf` hangs the matching existing hanger; `leaf_size`
# is honoured where the hanger takes a size; a missing or unknown leaf hangs nothing, is a bake error and counts "unbaked" (FIX.448). Synthetic
# door records on one made-up room (the record does not exist in the bake yet, so nothing in the game calls the dispatch).
# A leaf of growth (thicket, branches) spans the opening the bake laid, whatever its width, and opened parts out of its middle
# (FIX.392); every hung leaf swings in Door.SWING_SECONDS, half a second to 0.8 (FIX.433).
#
#   ./run.sh --headless --script tests/door_leaf_dispatch_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const EAST: int = 1
const TOLERANCE: float = 0.12

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map := MapCatalogue.new()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	LayoutOrder.add_room(map, "10", Vector3i(0, 0, 0), "FIELD", {}, {"area": "Hamlet"})
	LayoutOrder.add_room(map, "20", Vector3i(1, 0, 0), "FIELD", {}, {"area": "Hamlet"})
	map.rooms["10"]["exits"]["east"] = {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "", "outgoing": ["20"]}
	map.rooms["20"]["exits"]["west"] = {"flags": ["EXIT", "DOOR"], "door_flags": [], "door_name": "", "outgoing": ["10"]}
	map.layout.apply_spaces({}, null, {})
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "10")
	var turn := Transform3D(Basis(Vector3.UP, CaveKit.facing(view.normals[EAST])), Vector3.ZERO)
	var tally: Dictionary = {}
	var fell_back: Array[String] = []
	for leaf: String in DoorLeafDispatch.LEAVES:
		var holder := Node3D.new()
		var surface := Node3D.new()
		view.add_child(holder)
		view.add_child(surface)
		var door: Dictionary = {"leaf": leaf, "kit": "dwarven", "named": ""}
		var made: String = DoorLeafDispatch.hang(view, door, holder, surface, turn, EAST, false, "", tally)
		var meshes: int = holder.find_children("*", "MeshInstance3D", true, false).size() + surface.find_children("*", "MeshInstance3D", true, false).size()
		if leaf == "none":
			check(made == "none" and meshes == 0, "A baked 'none' hangs nothing (%s, %d meshes)" % [made, meshes])
		else:
			check(made == leaf or made == "plank", "Leaf '%s' hangs itself or, its model absent, the plank (%s)" % [leaf, made])
			check(meshes > 0, "Leaf '%s' puts a node in the doorway (%d meshes)" % [leaf, meshes])
			if made != leaf:
				fell_back.append(leaf)
		if made == "slab":
			check(not surface.find_children("*", "DoorSlab", true, false).is_empty(), "A slab leaf is a DoorSlab")
		if made == "burrow":
			check(not holder.find_children("BurrowMound", "MeshInstance3D", true, false).is_empty(), "A burrow leaf has its mound")
		holder.free()
		surface.free()
	# A hedge gate is the bake's leaf, never the name's word: a field gate named "door" is hung as the gate, a plank door named "gate" is not.
	for row: Array in [["field_gate", "door"], ["palisade_gate", "door"], ["plank", "gate"]]:
		var gate_holder := Node3D.new()
		var gate_surface := Node3D.new()
		view.add_child(gate_holder)
		view.add_child(gate_surface)
		var hung_as: String = DoorLeafDispatch.hang(view, {"leaf": row[0], "named": row[1]}, gate_holder, gate_surface, turn, EAST)
		check(hung_as == row[0], "A baked %s leaf named \"%s\" is hung as the %s (got %s)" % [row[0], row[1], row[0], hung_as])
		gate_holder.free()
		gate_surface.free()
	check(not tally.has(DoorLeafDispatch.UNBAKED), "Named leaves are not counted unbaked (%s)" % JSON.stringify(tally))
	if not fell_back.is_empty():
		print("Door leaf dispatch: no model here for " + ", ".join(fell_back) + " (the plank hung)")
	# leaf_size is honoured where the hanger takes one: plank and the fence's gates
	for leaf: String in ["plank", "field_gate", "palisade_gate"]:
		var holder := Node3D.new()
		var surface := Node3D.new()
		view.add_child(holder)
		view.add_child(surface)
		var size := Vector2(1.5, 1.7)
		var made: String = DoorLeafDispatch.hang(view, {"leaf": leaf, "leaf_size": [size.x, size.y]}, holder, surface, turn, EAST)
		var box: AABB = leaf_box(holder, surface)
		var wide: float = maxf(box.size.x, box.size.z)
		check(box.size.y > 0.0, "Leaf '%s' sized: a leaf is there (hung as %s)" % [leaf, made])
		check(wide <= size.x + TOLERANCE and box.size.y <= size.y + TOLERANCE,
			"Leaf '%s' fits %.2f x %.2f (is %.2f x %.2f)" % [leaf, size.x, size.y, wide, box.size.y])
		holder.free()
		surface.free()
	# a missing leaf: a bake error, nothing hung, counted (FIX.448: no fallback leaf)
	tally = {}
	for door: Dictionary in [{}, {"leaf": ""}, {"leaf": "no_such_leaf"}]:
		var holder := Node3D.new()
		var surface := Node3D.new()
		view.add_child(holder)
		view.add_child(surface)
		var made: String = DoorLeafDispatch.hang(view, door, holder, surface, turn, EAST, false, "", tally)
		check(made == DoorLeafDispatch.UNBAKED and leaf_box(holder, surface).size.is_zero_approx(), "A door with no leaf (%s) hangs nothing" % JSON.stringify(door))
		holder.free()
		surface.free()
	check(int(tally.get(DoorLeafDispatch.UNBAKED, 0)) == 3, "Three unbaked faces counted (%s)" % JSON.stringify(tally))
	# the lids of a way up or down: the plank lid (hatch, trapdoor) is the builder's own default, the others lie over the opening
	for lid_leaf: String in DoorLeafDispatch.LIDS:
		var hatch := Node3D.new()
		view.add_child(hatch)
		var lid_done: bool = RoomExits.hang_lid(view, hatch, {"leaf": lid_leaf, "called": "carpet"}, "down", Vector3(0, 0, 0), Vector2(1.7, 0.8))
		var lid_meshes: int = hatch.find_children("DoorLeaf", "MeshInstance3D", true, false).size()
		if lid_leaf in ["hatch", "trapdoor"]:
			check(not lid_done and lid_meshes == 0, "The %s lid is the plank lid the builder lays itself" % lid_leaf)
		elif lid_done:
			check(lid_meshes == 1, "The %s lid is one leaf over the opening" % lid_leaf)
		else:
			print("Door leaf dispatch: no model here for the %s lid" % lid_leaf)
		hatch.free()
	for lid_leaf: String in ["hatch", "growth", "boulder", "carpet"]:
		var shown: Dictionary = DoorLeafDispatch.arch_leaf_of_lid({"leaf": lid_leaf, "called": "x"}, null)
		check(str(shown["leaf"]) == {"hatch": "kit", "growth": "thicket", "boulder": "boulder", "carpet": "kit"}[lid_leaf], "A %s lid in a way's doorway hangs as %s" % [lid_leaf, shown["leaf"]])
	# a secret found shows its baked found_leaf, not a new look
	check(DoorLeafDispatch.state_look({"leaf": "thicket", "found_leaf": "branches", "found_material": "growth"}, true)["leaf"] == "branches"
		and DoorLeafDispatch.state_look({"leaf": "thicket", "found_leaf": "branches"}, false)["leaf"] == "thicket", "A found secret hangs its found_leaf")
	# A way's plank lid is of what its record says, not stone for being secret (FIX.430): timber until found, its found material after.
	var lid: Dictionary = {"leaf": "trapdoor", "material": "timber", "secret": true, "found_leaf": "rock", "found_material": "rock"}
	check(not RoomExits.lid_of_stone(lid, false, false) and RoomExits.lid_of_stone(lid, true, false)
		and RoomExits.lid_of_stone({"leaf": "trapdoor", "material": "timber"}, false, true), "A lid's stone is its record's (or a seamless slab)")
	check_growth_leaves(view, turn)
	view.free()
	print("Door leaf dispatch smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

## A leaf of growth the bake drew the side round (`baked`, the entrance `gap` wide): shut, its halves cover the whole gap; open,
## they stand aside, out of the gap's middle; each swings in the one door timing.
func check_growth_leaves(view: MapRoomView, turn: Transform3D) -> void:
	check(Door.SWING_SECONDS >= 0.5 and Door.SWING_SECONDS <= 0.8,
		"A leaf swings open in half a second to 0.8 (%.2f s)" % Door.SWING_SECONDS)
	if not NatureKit.available():
		print("Door leaf dispatch: no nature kit here, the leaves of growth not checked")
		return
	for leaf: String in ["thicket", "branches"]:
		for gap: float in [1.4, 4.0]:
			var holder := Node3D.new()
			var surface := Node3D.new()
			view.add_child(holder)
			view.add_child(surface)
			var made: String = DoorLeafDispatch.hang(view, {"leaf": leaf}, holder, surface, turn, EAST, false, "", {}, {"baked": true, "gap": gap})
			var halves: Array[Node] = holder.find_children("DoorLeaf*", "MeshInstance3D", true, false)
			check(made == leaf and halves.size() == 2, "A %s leaf hangs as two halves (%s, %d)" % [leaf, made, halves.size()])
			var shut := Vector2(INF, -INF)
			var clear: float = INF
			for half: Node in halves:
				var door: Door = Door.of(half)
				check(door != null and is_equal_approx(door.seconds, Door.SWING_SECONDS), "and swings in the door timing")
				var box: AABB = turn.affine_inverse() * (half as MeshInstance3D).transform * (half as MeshInstance3D).mesh.get_aabb()
				shut = Vector2(minf(shut.x, box.position.x), maxf(shut.y, box.end.x))
				RoomDoors.turn_leaf(view, door.open_angle, half as MeshInstance3D)
				var open: AABB = turn.affine_inverse() * (half as MeshInstance3D).transform * (half as MeshInstance3D).mesh.get_aabb()
				var away: float = absf(open.get_center().x) - absf(box.get_center().x)
				check(away > 0.0 and absf(open.get_center().x) > gap * 0.25,
					"Open, a %s half stands aside, out of the middle of a %.1f gap (its middle at x %.2f, shut %.2f)" % [leaf, gap, open.get_center().x, box.get_center().x])
				if leaf == "thicket":
					clear = minf(clear, minf(absf(open.position.x), absf(open.end.x)) if signf(open.position.x) == signf(open.end.x) else 0.0)
			if leaf == "thicket":
				check(clear >= 0.5, "Open, a thicket leaves its middle clear a body wide either way (%.2f)" % clear)
			check(shut.x <= -gap * 0.5 + TOLERANCE and shut.y >= gap * 0.5 - TOLERANCE,
				"Shut, a %s leaf covers the whole %.1f gap the bake laid (x %.2f..%.2f)" % [leaf, gap, shut.x, shut.y])
			holder.free()
			surface.free()

## The box round every "DoorLeaf" mesh under the two nodes, in the world.
func leaf_box(holder: Node3D, surface: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for top: Node3D in [holder, surface]:
		for node: Node in top.find_children("DoorLeaf*", "MeshInstance3D", true, false):
			var piece := node as MeshInstance3D
			var part: AABB = piece.global_transform * piece.mesh.get_aabb()
			box = part if first else box.merge(part)
			first = false
	return box
