# tier: fast
extends "res://tests/test_support.gd"

# The looks the second Meshy batch of 2026-10-07 added to the prop kinds (docs/current/assets-and-models.md, "Meshy kits"),
# built through MapProps.place() without a map:
#   - an appearance's `of` swaps one piece among a kind's several: a dwarven mine's works and a dwarven tool rack
#     stand the dwarven pickaxe, the timbering, the ore and the rack unchanged; anywhere else the plain pick;
#   - the hearth is the stone hearth model with the built fire (RoomObjectView.build_hearth_fire()) inside its
#     firebox: one fire of the hearth's kind, over the firebox's floor and under its arch, between its cheeks, behind
#     its front; and the one hearth light PropLights gives it (FEAT.610);
#   - the lamp is one of two posts, the rustic one or the lantern post, at one height; the elven lamp stays the elven
#     one;
#   - the archway's pointed frame, where it stands, is as tall as the kind says and not stretched.
#
#   - with --map: the prominent statues that are done stand in their rooms as their own models (check_memorials()).
#
#   ./run.sh --headless --script tests/meshy_looks_smoke.gd [-- --map=$(tools/store_paths.py map)]

const RoomCeiling = preload("res://src/runtime/rooms/room_ceiling.gd")

var failed: bool = false

## The pieces a prop stands, by the names of `among` whose models they are.
func pieces_of(holder: Node3D, among: Array[String]) -> PackedStringArray:
	var found: PackedStringArray = []
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		for piece: String in among:
			if (node as MeshInstance3D).mesh == NatureMeshes.mesh(piece):
				found.append(piece)
	return found

func stood(kind: String, appearance: String, at: Vector3 = Vector3.ZERO) -> Node3D:
	var group := Node3D.new()
	root.add_child(group)
	return MapProps.place(group, PropNames.kind_row(kind), appearance, {"position": at, "yaw": 0.0}, null)

func run() -> void:
	if not NatureKit.available() or NatureMeshes.mesh("single_pickaxe_dwarven") == null:
		skip("the nature kit or the Meshy singles are not installed")
		return
	var pick: Mesh = NatureMeshes.mesh("single_pickaxe_dwarven")
	var plain: Mesh = NatureMeshes.mesh("pickaxe")
	for kind: String in ["mineworks", "tool_rack"]:
		var counts: Dictionary = {}
		for appearance: String in ["", "dwarven"]:
			var holder: Node3D = stood(kind, appearance)
			var meshes: Array[Mesh] = []
			for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
				meshes.append((node as MeshInstance3D).mesh)
			counts[appearance] = meshes.size()
			check((pick in meshes) == (appearance == "dwarven") and (plain in meshes) == (appearance == ""),
				"%s%s stands %s pickaxe" % [kind, ":" + appearance if not appearance.is_empty() else "", "the dwarven" if appearance == "dwarven" else "the plain"])
			if kind == "mineworks":
				check(NatureMeshes.mesh("timbering") in meshes, "and its timbering stays (%s)" % appearance)
			else:
				var rack: String = str((PropNames.kind_row(kind)["pieces"] as Array)[0]["piece"])
				check(NatureMeshes.mesh(rack) in meshes, "and its rack %s stays (%s)" % [rack, appearance])
			holder.get_parent().free()
		check(int(counts[""]) == int(counts["dwarven"]), "%s draws as many pieces in either look: %s" % [kind, str(counts)])
	check(PropLooks.culture_appearance(PropNames.kind_row("mineworks"), "", "dwarven") == "dwarven"
		and PropLooks.culture_appearance(PropNames.kind_row("mineworks"), "", "") == "", "a dwarven room's mine works are in the dwarven look")

	var hearth: Node3D = stood("hearth", "")
	var body: MeshInstance3D = null
	for node: Node in hearth.get_children():
		if node is MeshInstance3D and (node as MeshInstance3D).mesh == NatureMeshes.mesh("single_hearth_stone"):
			body = node
	check(body != null, "The hearth is the stone hearth model")
	var fires: Array[Node] = hearth.find_children("Fire", "FireView", true, false)
	check(fires.size() == 1 and (fires[0] as FireView).kind == "hearth", "with one hearth fire: %d" % fires.size())
	check(hearth.find_children("*", "Light3D", true, false).size() == 1, "that gives one light, PropLights' hearth light")
	if body != null and fires.size() == 1:
		var box: AABB = body.transform * body.mesh.get_aabb()
		check(absf(box.size.y - 1.6) < 0.02 and box.size.x > 1.8 and box.size.x < 2.0, "the model 1.6 tall and about 1.9 wide: %s" % str(box.size))
		check(absf(box.position.z + 0.47) < 0.03, "its back where the built hearth's is, at -0.47: %.2f" % box.position.z)
		var fire: Node3D = fires[0]
		var at: Vector3 = NatureMeshes.relative_transform(fire, hearth).origin
		var size: float = body.scale.y
		check(at.y > 0.165 * size - 0.02 and at.y < 0.67 * size, "the fire over the firebox's floor and under its arch: y %.2f in %.2f..%.2f" % [at.y, 0.165 * size, 0.67 * size])
		check(absf(at.x) < 0.1 and at.z - body.position.z > -0.30 * size and at.z - body.position.z < 0.18 * size,
			"between its cheeks, behind its front and before its back: %s" % str(at))
		var bed: Array[Node] = hearth.find_children("*", "RoomObjectView", true, false)
		check(bed.size() == 1 and is_equal_approx((bed[0] as Node3D).scale.x, 0.5), "the built fire at half size")
		if bed.size() == 1:
			var bed_box: AABB = AABB()
			var first: bool = true
			for node: Node in bed[0].find_children("*", "MeshInstance3D", true, false):
				if node.get_parent() is FireView or node is FireView:
					continue
				var one: AABB = NatureMeshes.relative_transform(node as MeshInstance3D, hearth) * (node as MeshInstance3D).get_aabb()
				bed_box = one if first else bed_box.merge(one)
				first = false
			check(not first and bed_box.position.x > -0.32 * size and bed_box.end.x < 0.32 * size,
				"its log and embers between the firebox's cheeks: %s" % str(bed_box))
	hearth.get_parent().free()
	var built := RoomObjectView.new()
	built.build("hearth")
	root.add_child(built)
	check(built.find_children("Fire", "FireView", true, false).size() == 1 and built.get_child_count() > 5, "The built hearth (a furniture door's) keeps its surround and its fire")
	built.free()

	var lamps: Dictionary = {}
	var posts: Array[String] = ["rustic_lamp_post", "single_lantern_post", "lamp_post_elven"]
	for i: int in range(40):
		var lamp: Node3D = stood("lamp", "", Vector3(i, 0, 0))
		for piece: String in pieces_of(lamp, posts):
			lamps[piece] = true
		var post := lamp.get_child(0) as MeshInstance3D
		check(absf((post.transform * post.mesh.get_aabb()).size.y - 2.9) < 0.02, "a lamp post stands 2.9 tall")
		lamp.get_parent().free()
	check(lamps.size() == 2 and lamps.has("single_lantern_post") and lamps.has("rustic_lamp_post"),
		"Lamps are the rustic post or the lantern post: %s" % str(lamps.keys()))
	var elven: Node3D = stood("lamp", "elven")
	check(pieces_of(elven, posts) == PackedStringArray(["lamp_post_elven"]), "an elven lamp stays the elven lamp: %s" % str(pieces_of(elven, posts)))
	elven.get_parent().free()

	var frame: MeshInstance3D = MapProps.kit_piece({"piece": "mossy_arch_frame_c", "height": 3.4}, null)
	check(frame != null, "The mossy arch frame is installed")
	if frame != null:
		var box: AABB = frame.transform * frame.mesh.get_aabb()
		check(absf(box.size.y - 3.4) < 0.02 and is_equal_approx(frame.scale.x, frame.scale.y) and box.size.x > 2.2 and box.size.x < 2.5,
			"3.4 tall and unstretched, 2.4 wide: %s" % str(box.size))
		frame.free()
	check_put_to_use()
	print("meshy looks smoke OK" if not failed else "meshy looks smoke FAILED")
	end_test(1 if failed else 0)

## The box of everything a prop stands, in the prop's own frame (the wall behind it at -Z, along the wall X).
## By the vertices, not by the meshes' boxes: a model turned in its piece (`yaw`) has a box turned with it, and the
## box of a turned box is wider than what is drawn.
func box_of(holder: Node3D) -> AABB:
	var box := AABB()
	var first: bool = true
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		var to_holder: Transform3D = NatureMeshes.relative_transform(drawn, holder)
		for surface: int in range(drawn.mesh.get_surface_count()):
			for vertex: Vector3 in drawn.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at: Vector3 = to_holder * vertex
				box = AABB(at, Vector3.ZERO) if first else box.expand(at)
				first = false
	return box

## The installed kit items put to use on 2026-10-08 (the user: "are they all assigned and in use?"; the catalogues'
## `assign` of that day): each stands as its model, at the kind's size, the long ones along the wall.
func check_put_to_use() -> void:
	# The trough: the wooden trough model, about 1.6 long along the wall as the built one was, under 1.1 deep.
	var trough: Node3D = stood("trough", "")
	check(pieces_of(trough, ["decor_trough_wooden"]).size() == 1 and trough.find_children("*", "RoomObjectView", true, false).is_empty(),
		"The trough is the wooden trough model, and no built shape beside it")
	var trough_box: AABB = box_of(trough)
	check(trough_box.size.x > 1.5 and trough_box.size.x < 1.8 and trough_box.size.z < 1.1 and trough_box.size.y > 0.35 and trough_box.size.y < 0.65,
		"about 1.6 long along the wall, under 1.1 deep, about half a metre high: %s" % str(trough_box.size))
	check(trough_box.size.x * 0.5 <= float(PropNames.kind_row("trough")["footprint"]) + 0.01, "within the kind's footprint")
	trough.get_parent().free()

	# The lectern: the great book on its stand, under a reader's eyes, squared to the wall.
	var lectern: Node3D = stood("lectern", "")
	check(pieces_of(lectern, ["alchemy_book_lectern"]).size() == 1, "The lectern is the open book on its stand")
	var lectern_box: AABB = box_of(lectern)
	check(absf(lectern_box.size.y - 0.95) < 0.02 and lectern_box.size.x < 1.15 and lectern_box.size.z < 1.15,
		"0.95 tall and about a metre across: %s" % str(lectern_box.size))
	lectern.get_parent().free()

	# The apothecary's shelf: one of two, the low potion shelf and the temple bookcase, none wider than 2.0 or taller than 2.0.
	var shelves: Dictionary = {}
	var shelf_models: Array[String] = ["alchemy_shelf_low_potions", "temple_bookshelf_cabinet"]
	for i: int in range(60):
		var shelf: Node3D = stood("apothecary_shelf", "", Vector3(i, 0, 0))
		for piece: String in pieces_of(shelf, shelf_models):
			shelves[piece] = true
		var shelf_box: AABB = box_of(shelf)
		check(shelf_box.size.x <= 2.02 and shelf_box.size.z <= 2.02 and shelf_box.size.y <= 2.02 and shelf_box.size.y > 0.6,
			"an apothecary's shelf is at most 2.0 wide and 2.0 tall: %s" % str(shelf_box.size))
		shelf.get_parent().free()
	check(shelves.size() == shelf_models.size(), "The apothecary's shelf is one of two models: %s" % str(shelves.keys()))

	# Hay: a haystack round its pole with a stook of sheaves beside it (made 2026-10-08; the baler's bale is gone).
	var hay: Node3D = stood("hay", "")
	check(pieces_of(hay, ["made_haystack", "made_sheaves"]).size() == 2 and pieces_of(hay, ["hay_bale"]).is_empty(), "Hay is a haystack and a stook of sheaves, no bale")
	var hay_box: AABB = box_of(hay)
	check(absf(hay_box.size.y - 1.9) < 0.05 and hay_box.size.x < 3.2, "the stack 1.9 tall: %s" % str(hay_box.size))
	hay.get_parent().free()
	check_first_props()
	check_batch_three()
	check_statues()
	check_statue_fountain()
	check_from_images()
	check_downloads_1011()
	check_drawn_plants()
	var map_path: String = ""
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--map="):
			map_path = argument.trim_prefix("--map=")
	if map_path.is_empty():
		print("no --map= given: the memorials in their rooms are not checked (check_memorials())")
	else:
		check_memorials(map_path)

	# The any-lists: the kit items added to kinds that had models already.
	for row: Array in [["crate", 0, "arcane_crates_pair"], ["bones", 0, "dungeon_rib_bones_b"], ["ruins", 2, "decor_pedestal_mossy"],
			["graves", 1, "temple_headstone_rubble"]]:
		var piece: Dictionary = PropNames.kind_row(row[0])["pieces"][row[1]]
		check(row[2] in (piece.get("any", []) as Array) and NatureMeshes.mesh(row[2]) != null,
			"%s's piece %d may be %s" % [row[0], row[1], row[2]])
	# A grave's three stones: the first and the last stay headstones, so no grave is three steles.
	var graves: Array = PropNames.kind_row("graves")["pieces"]
	check(not graves[0].has("any") and not graves[2].has("any"), "only the middle stone of a grave may be the stele")
	# Crates stay within the kind's widest, the joined pair too.
	var pair: MeshInstance3D = MapProps.kit_piece(PropNames.kind_row("crate")["pieces"][0].merged({"piece": "arcane_crates_pair"}, true), null)
	var pair_box: AABB = pair.transform * pair.mesh.get_aabb()
	check(maxf(pair_box.size.x, pair_box.size.z) <= 0.92, "the pair of crates is held to 0.9 across: %s" % str(pair_box.size))
	pair.free()
	# Chests likewise within their kind's footprint (FIX.86): the iron-bound crate among them stood 1.31 across.
	for model: String in (PropNames.kind_row("chest")["pieces"][0]["any"] as Array):
		if NatureMeshes.mesh(model) == null:
			continue
		var chest: MeshInstance3D = MapProps.kit_piece(PropNames.kind_row("chest")["pieces"][0].merged({"piece": model}, true), null)
		var chest_box: AABB = chest.transform * chest.mesh.get_aabb()
		check(maxf(chest_box.size.x, chest_box.size.z) <= 1.02, "a chest (%s) is held to 1.0 across: %s" % [model, str(chest_box.size)])
		chest.free()

	# White flowers: the leafy white-flowered plant, in every place of the clump; yellow ones are not.
	var white: Node3D = stood("flowers", "white")
	check(pieces_of(white, ["forest_flowers_white_leafy"]).size() == 3 and white.find_children("*", "RoomObjectView", true, false).is_empty(),
		"White flowers are the white-flowered plant, three to a clump: %s" % str(pieces_of(white, ["forest_flowers_white_leafy"])))
	var white_box: AABB = box_of(white)
	check(white_box.size.y <= 0.62 and maxf(white_box.size.x, white_box.size.z) < 2.2, "a clump no taller than the other flowers: %s" % str(white_box.size))
	white.get_parent().free()
	var yellow: Node3D = stood("flowers", "yellow")
	check(pieces_of(yellow, ["forest_flowers_white_leafy"]).is_empty(), "yellow flowers are not")
	yellow.get_parent().free()

## The box of the piece `model` a prop stands, in the prop's frame; a negative size when it stands none.
func model_box(holder: Node3D, model: String) -> AABB:
	for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh == NatureMeshes.mesh(model):
			return NatureMeshes.relative_transform(node as MeshInstance3D, holder) * (node as MeshInstance3D).get_aabb()
	return AABB(Vector3.ZERO, Vector3(-1, -1, -1))

## FEAT.28 (2026-10-15, data/props/meshy_kits/props-from-images.json): the crude kinds most drawn, redone with models
## from pictures and from the kits already installed, several models to a field or a pool; each at its kind's size,
## no built shape beside it, and the built shape back where a model does not load (`built`).
func check_from_images() -> void:
	var made: Array[String] = ["img_pool_rock_rim", "img_mailbox_pigeonholes", "img_crops_wheat_patch", "img_chair_plain_oak", "img_counter_plank"]
	for model: String in made:
		check(NatureKit.has(model) and NatureMeshes.mesh(model) != null, "The model %s is installed and loads" % model)
	var pool: Node3D = stood("pool", "")
	check(pieces_of(pool, ["img_pool_rock_rim"]).size() == 1 and pieces_of(pool, ["tevy_sedge_tuft"]).size() == 2
		and pieces_of(pool, ["tevy_water_lily_pads"]).size() == 1 and pieces_of(pool, ["rustic_grass_tuft_large"]).size() == 1,
		"A pool is the rock-rimmed water with two sedge tufts, a grass tuft and a lily bed: %s" % str(pieces_of(pool, ["img_pool_rock_rim", "tevy_sedge_tuft", "tevy_water_lily_pads", "rustic_grass_tuft_large"])))
	check(pool.find_children("*", "RoomObjectView", true, false).is_empty(), "and no built pool beside it")
	var rim: AABB = model_box(pool, "img_pool_rock_rim")
	check(absf(maxf(rim.size.x, rim.size.z) - 2.2) < 0.03 and rim.end.y > 0.35 and rim.end.y < 0.65 and rim.position.y < -0.15,
		"its rim 2.2 across, about half a metre over the ground and sunk into it: %s" % str(rim))
	check(box_of(pool).size.y < 1.2 and maxf(box_of(pool).size.x, box_of(pool).size.z) < 3.0, "the whole pool low and under 3 across: %s" % str(box_of(pool).size))
	pool.get_parent().free()
	var murky: Node3D = stood("pool", "murky")
	check(pieces_of(murky, ["img_pool_rock_rim"]).size() == 1, "A murky pool is the same model")
	murky.get_parent().free()
	var frozen: Node3D = stood("pool", "frozen")
	var ice: Array[Node] = frozen.find_children("*", "RoomObjectView", true, false)
	check(ice.size() == 1 and (ice[0] as RoomObjectView).shape_kind == "pool" and pieces_of(frozen, ["img_pool_rock_rim", "tevy_cattail_clump_sparse", "tevy_sedge_tuft"]).is_empty()
		and box_of(frozen).position.y > -0.1, "A frozen pool is the built grey ice alone, on the ground (not sunk as the model is): %.2f" % box_of(frozen).position.y)
	frozen.get_parent().free()
	var spring: Node3D = stood("spring", "")
	var small: AABB = model_box(spring, "img_pool_rock_rim")
	check(absf(maxf(small.size.x, small.size.z) - 1.3) < 0.03 and pieces_of(spring, ["tevy_sedge_tuft"]).size() == 2, "A spring is a pool 1.3 across with its sedge: %s" % str(small.size))
	spring.get_parent().free()
	# Crops: six patches of wheat about 0.8 high and a stook, none of the nature kit's toy wheat; corn the corn.
	var crops: Node3D = stood("crops", "")
	check(pieces_of(crops, ["img_crops_wheat_patch"]).size() == 6 and pieces_of(crops, ["made_sheaves"]).size() == 1 and pieces_of(crops, ["wheat"]).is_empty(),
		"Crops are six patches of wheat and a stook: %s" % str(pieces_of(crops, ["img_crops_wheat_patch", "made_sheaves", "wheat"])))
	var patch: AABB = model_box(crops, "img_crops_wheat_patch")
	check(patch.size.y > 0.65 and patch.size.y < 0.95, "a patch about 0.8 high: %s" % str(patch.size))
	check(box_of(crops).size.y < 1.0 and maxf(box_of(crops).size.x, box_of(crops).size.z) < 4.6, "the field under a metre high and 4.6 across: %s" % str(box_of(crops).size))
	crops.get_parent().free()
	var corn: Node3D = stood("crops", "corn")
	check(pieces_of(corn, ["corn"]).size() == 7 and pieces_of(corn, ["img_crops_wheat_patch"]).is_empty(), "Corn is the corn at every place")
	corn.get_parent().free()
	# The mailbox, the counter: one model each at its height, no built shape.
	for row: Array in [["mailbox", "img_mailbox_pigeonholes", 1.2, 1.5], ["counter", "img_counter_plank", 0.95, 2.6]]:
		var holder: Node3D = stood(row[0], "")
		var box: AABB = model_box(holder, row[1])
		check(absf(box.size.y - float(row[2])) < 0.02 and box.size.x <= float(row[3]) and holder.find_children("*", "RoomObjectView", true, false).is_empty(),
			"A %s is the %s model %.2f high, at most %.1f long: %s" % [row[0], row[1], row[2], row[3], str(box.size)])
		holder.get_parent().free()
	# Chairs: the oak chair or the temple chair, never the dungeon kit's toy.
	var chairs: Dictionary = {}
	for i: int in range(40):
		var chair: Node3D = stood("chair", "", Vector3(i, 0, 0))
		for piece: String in pieces_of(chair, ["img_chair_plain_oak", "temple_wooden_chair", "chair"]):
			chairs[piece] = true
		check(absf(box_of(chair).size.y - 0.95) < 0.02, "a chair 0.95 high")
		chair.get_parent().free()
	check(chairs.has("img_chair_plain_oak") and chairs.has("temple_wooden_chair") and not chairs.has("chair"), "Chairs are the oak chair or the temple chair: %s" % str(chairs.keys()))
	# Pews: two settles 1.1 high, their backs to -Z.
	var pews: Node3D = stood("pews", "")
	check(pieces_of(pews, ["made_settle"]).size() == 2 and pews.find_children("*", "RoomObjectView", true, false).is_empty(), "Pews are two settles")
	check(absf(box_of(pews).size.y - 1.1) < 0.03 and box_of(pews).size.x > 1.6 and box_of(pews).size.x < 2.0, "1.1 high and about 1.8 long: %s" % str(box_of(pews).size))
	pews.get_parent().free()
	# The smithy's and the landing's barrel: the barrel kind's models, not the built one.
	var barrels: Array[String] = []
	barrels.assign(PropNames.kind_row("barrel")["pieces"][0]["any"])
	for kind: String in ["smithy", "landing"]:
		var holder: Node3D = stood(kind, "")
		check(pieces_of(holder, barrels).size() == 1 and holder.find_children("*", "RoomObjectView", true, false).is_empty(), "A %s's barrel is a barrel model" % kind)
		holder.get_parent().free()
	# The built shape where the model is not there.
	var group := Node3D.new()
	root.add_child(group)
	var lost: Node3D = MapProps.place(group, {"place": "quadrant", "pieces": [{"piece": "no_such_model", "width": 2.2, "built": "pool"}]}, "",
		{"position": Vector3.ZERO, "yaw": 0.0}, null)
	var stand_in: Array[Node] = lost.find_children("*", "RoomObjectView", true, false)
	check(stand_in.size() == 1 and (stand_in[0] as RoomObjectView).shape_kind == "pool", "A model that does not load leaves its built shape (`built`)")
	group.free()

## The first props made for the lists (2026-10-08, data/props/meshy_kits/props-generated.json): each kind stands its
## model and no built shape, at the size its kind says, long things along the wall.
func check_first_props() -> void:
	var seats: Dictionary = {}
	for i: int in range(40):
		var bench: Node3D = stood("bench", "", Vector3(i, 0, 0))
		for piece: String in pieces_of(bench, ["made_bench_plank", "made_settle"]):
			seats[piece] = true
		var bench_box: AABB = box_of(bench)
		check(bench_box.size.x > 1.4 and bench_box.size.x <= 1.62 and bench_box.size.y <= 1.47 and bench_box.size.z < 1.0, "a bench is 1.6 long along the wall and no taller than 1.45: %s" % str(bench_box.size))
		bench.get_parent().free()
	check(seats.size() == 2, "A bench is the plank bench or the settle: %s" % str(seats.keys()))
	var dwarf_bench: Node3D = stood("bench", "dwarven")
	check(box_of(dwarf_bench).size.x <= 1.22, "a dwarf's bench is 1.2 long: %s" % str(box_of(dwarf_bench).size))
	dwarf_bench.get_parent().free()
	# A kind drawn by several models (`any`): any one of them, stood alone at the kind's height.
	for row: Array in [["cage", ["made_cage_wooden"], 1.6], ["table", ["made_table_trestle"], 0.85],
			["notice", ["made_notice_board", "single_signboard_rustic", "single_signboard_posts"], 1.8], ["statue", ["made_statue_figure"], 2.4]]:
		var prop: Node3D = stood(row[0], "")
		var models: Array[String] = []
		models.assign(row[1])
		check(pieces_of(prop, models).size() == 1 and prop.find_children("*", "RoomObjectView", true, false).is_empty(), "The %s is its model alone" % row[0])
		check(absf(box_of(prop).size.y - float(row[2])) < 0.03, "%.2f tall: %s" % [row[2], str(box_of(prop).size)])
		check(maxf(box_of(prop).size.x, box_of(prop).size.z) * 0.5 <= float(PropNames.kind_row(row[0])["footprint"]) + 0.15, "within its footprint: %s" % str(box_of(prop).size))
		prop.get_parent().free()
	var bed: Node3D = stood("bed", "")
	var bed_box: AABB = box_of(bed)
	check(pieces_of(bed, ["made_bed_box"]).size() == 1 and absf(bed_box.size.z - 2.0) < 0.03 and bed_box.size.x < 1.4 and bed_box.size.y < 1.2, "The bed is the box bed, 2.0 long: %s" % str(bed_box.size))
	bed.get_parent().free()
	var dwarf_bed: Node3D = stood("bed", "dwarven")
	check(absf(box_of(dwarf_bed).size.z - 1.47) < 0.03, "a dwarf's bed 1.47 long: %s" % str(box_of(dwarf_bed).size))
	dwarf_bed.get_parent().free()
	var roots: Node3D = stood("roots", "")
	var roots_box: AABB = box_of(roots)
	check(pieces_of(roots, ["made_roots_tangled"]).size() == 1 and roots_box.size.x <= 2.05 and roots_box.size.y < 1.5, "Roots are the tangled roots, 2.0 across: %s" % str(roots_box.size))
	roots.get_parent().free()

## The laptop's Meshy batch 3 put to use (2026-10-08, data/props/meshy_kits/singles-2026-10-08.json): the roofed stone
## well among the wells, every well 2.6 tall; the weathered cart, the table with stools and the arch of mossy slabs in
## their kinds' lists; the stone pick where orcs built; and by the words: a heap of bones, a hollow tree, driftwood.
func check_batch_three() -> void:
	var wells: Dictionary = {}
	for i: int in range(60):
		var well: Node3D = stood("well", "", Vector3(i, 0, 0))
		for piece: String in pieces_of(well, ["rustic_well", "rustic_well_low", "single_well_stone_roofed"]):
			wells[piece] = true
		var well_box: AABB = box_of(well)
		check(absf(well_box.size.y - 2.6) < 0.05 and maxf(well_box.size.x, well_box.size.z) <= 2.47, "a well is 2.6 tall and at most 2.45 across: %s" % str(well_box.size))
		well.get_parent().free()
	check(wells.size() == 3, "A well is one of three: %s" % str(wells.keys()))
	for row: Array in [["cart", 0, "single_cart_weathered"], ["table", 0, "single_table_plank_stools"]]:
		var piece: Dictionary = PropNames.kind_row(row[0])["pieces"][row[1]]
		check(row[2] in (piece.get("any", []) as Array) and NatureMeshes.mesh(row[2]) != null, "%s may be %s" % [row[0], row[2]])
	# The arch of slabs is NOT an archway: at the kind's height its opening is under 0.9 wide below head height (0.67
	# as measured here), too tight for a figure, so it stays an installed piece without a kind.
	var arch: MeshInstance3D = MapProps.kit_piece(PropNames.kind_row("archway")["pieces"][0].merged({"piece": "single_archway_mossy_slabs"}, true), null)
	var narrowest: float = INF
	for surface: int in range(arch.mesh.get_surface_count()):
		for vertex: Vector3 in arch.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			var at: Vector3 = arch.transform * vertex
			if at.y > 0.3 and at.y < 1.9 and absf(at.x - (arch.transform * arch.mesh.get_aabb().get_center()).x) < 1.0:
				narrowest = minf(narrowest, absf(at.x - (arch.transform * arch.mesh.get_aabb().get_center()).x))
	check(narrowest * 2.0 < 0.9 and not "single_archway_mossy_slabs" in (PropNames.kind_row("archway")["pieces"][0].get("any", []) as Array),
		"The arch of mossy slabs is too tight to walk through (%.2f) and is no archway's model" % (narrowest * 2.0))
	arch.free()
	check(not (PropNames.kind_row("archway")["appearances"]["worked"] as Dictionary).has("any"), "and it is no town's (worked) archway")
	for kind: String in ["mineworks", "tool_rack"]:
		var orcish: Node3D = stood(kind, "orcish")
		check(pieces_of(orcish, ["single_pickaxe_stone"]).size() == 1 and pieces_of(orcish, ["single_pickaxe_dwarven"]).is_empty(), "An orcs' %s stands the stone pick" % kind)
		orcish.get_parent().free()
	for look: String in ["heap", "pile"]:
		var heap: Node3D = stood("bones", look)
		check(pieces_of(heap, ["dungeon_skeleton_heap"]).size() == 1 and pieces_of(heap, ["single_bones_heap"]).is_empty() and box_of(heap).size.y < 0.9 and maxf(box_of(heap).size.x, box_of(heap).size.z) <= 1.95,
			"A %s of bones is the pale skeleton heap: %s" % [look, str(box_of(heap).size)])
		heap.get_parent().free()
	var plain: Node3D = stood("bones", "")
	check(pieces_of(plain, ["single_bones_heap"]).is_empty(), "plain bones are not")
	plain.get_parent().free()
	var hollow: Node3D = stood("tree", "hollow")
	check(pieces_of(hollow, ["single_tree_hollow_old"]).size() == 1 and absf(box_of(hollow).size.y - 5.0) < 0.05, "A hollow tree is the hollow trunk, 5 tall: %s" % str(box_of(hollow).size))
	hollow.get_parent().free()
	var drift: Node3D = stood("log", "driftwood")
	check(pieces_of(drift, ["single_driftwood_bough"]).size() == 1, "Driftwood is the bare bough")
	drift.get_parent().free()
	# The words: the rules read them (data/props/rules.json; tests/props_seeding_smoke.gd asks every room).
	var by_id: Dictionary = {}
	for rule: Variant in (JSON.parse_string(FileAccess.get_file_as_string("res://data/props/rules.json")) as Dictionary)["rules"]:
		by_id[str((rule as Dictionary).get("id", ""))] = rule
	check(by_id.has("hollow-tree-desc") and by_id.has("driftwood-desc") and str(by_id["bones-desc"].get("appearance", "")).contains("heap"), "The rules read a hollow tree, driftwood and a heap of bones")
	check(DoorLook.pieces_of("ruin").has("single_gate_ruined_carved") and DoorLook.pieces_of("ruin").has("single_ruin_stairs_arched"),
		"The ruined gate and the ruin's stair are ways into ruins: %s" % [DoorLook.pieces_of("ruin")])

	# The wall torch: the bracket's model hung with its top 2.15 up, burning one torch's flame; and two huts.
	var torch: Node3D = stood("torch", "")
	check(pieces_of(torch, ["made_torch_sconce"]).size() == 1 and torch.find_children("*", "RoomObjectView", true, false).is_empty(), "The torch is the bracket's model")
	var flames: Array[Node] = torch.find_children("Fire", "FireView", true, false)
	check(flames.size() == 1 and (flames[0] as FireView).kind == "torch", "burning one torch's flame: %d" % flames.size())
	var bracket: MeshInstance3D = null
	for node: Node in torch.find_children("*", "MeshInstance3D", true, false):
		if (node as MeshInstance3D).mesh == NatureMeshes.mesh("made_torch_sconce"):
			bracket = node
	var torch_box: AABB = NatureMeshes.relative_transform(bracket, torch) * bracket.get_aabb()
	check(absf(torch_box.end.y - 2.6) < 0.05 and torch_box.position.y >= PropSlots.HEAD_HEIGHT - 0.01, "its top 2.6 up the wall and its foot over head height: %s" % str(torch_box))
	torch.get_parent().free()
	# The Dunlendings' round hut is their round house (FEAT.200 slice 2), a house of its own beside the room.
	for row: Array in [["round", "next_dunland_round_house", 3.2, 6.0], ["lean_to", "made_hut_lean_to", 2.2, 4.0]]:
		var hut: Node3D = stood("hut", row[0])
		check(pieces_of(hut, [row[1]]).size() == 1 and hut.find_children("*", "RoomObjectView", true, false).is_empty(), "A %s hut is its model" % row[0])
		var hut_box: AABB = box_of(hut)
		check(absf(hut_box.size.y - float(row[2])) < 0.05 and hut_box.size.x < float(row[3]) and hut_box.size.z < float(row[3]),
			"%.1f tall, under %.0f across: %s" % [row[2], row[3], str(hut_box.size)])
		hut.get_parent().free()
	var stone_hut: Node3D = stood("hut", "stone")
	check(not stone_hut.find_children("*", "RoomObjectView", true, false).is_empty(), "the stone hut is still built")
	stone_hut.get_parent().free()

## The `statue` kind's looks that are one memorial's own, or its people's common statue at a memorial's size
## (indemma-knowledge proposals/statues/prominent-statues.md): taller than the rule's.
## The three mountains of Gabil Felak over their guilds' halls (FEAT.285) are looks of the same kind, at their own heights;
## so is the Troll Warrens' petrified troll, the Great Olog Trix's own look (FEAT.285, by hand only).
const MEMORIAL_LOOKS: Array[String] = ["dwarven_stalagmite", "orcish_iced", "tomb_colossus", "tomb_wardens", "durin", "moria_bearer",
	"bm_zirakzigil", "bm_barazinbar", "bm_bundushathur", "petrified_troll"]

## The prominent statues that are done (indemma-knowledge proposals/statues/prominent-statues.md; the user, 2026-10-08: "Do all memorials!"),
## by the client's room number: the prop that stands for it ("kind:look"), how many, the height of the tallest in
## metres, and whether it is huge (taller than the walls, its hall's ceiling raised over it: `rise`). Without a
## `height` the tallest stands as tall as its look says times its hand line's `scale` (the rule, not today's numbers).
const MEMORIALS: Dictionary = {
	"119186": {"prop": "statue:tomb_colossus", "height": 11.0, "rise": 12.0, "model": "memorial_tomb_colossus"},
	"119192": {"prop": "statue:tomb_wardens", "height": 7.5, "rise": 5.5, "model": "memorial_tomb_wardens_pair"},
	"102656": {"prop": "statue:durin", "height": 2.0, "model": "memorial_durin"},
	"8006": {"prop": "fountain:ulmo", "height": 4.2, "model": "memorial_ulmo", "on": "fountain_basin"},
	"42138": {"prop": "statue:moria_bearer", "height": 9.1, "rise": 6.0, "model": "memorial_moria_bearer"},
	"102622": {"prop": "statue:dwarven_stalagmite", "height": 3.4, "model": "made_statue_dwarf"},
	"17812": {"prop": "statue:dwarven", "height": 2.97, "model": "made_statue_dwarf"},
	"116219": {"prop": "statue:orcish_iced", "height": 3.0, "model": "outpost_totem_skull_horns"},
	"6861": {"prop": "statue:petrified_troll", "model": "trw_petrified_troll"},
}
## The rooms that only see a memorial standing in the room beside them: no statue of their own.
const MEMORIAL_VIEWS: Array[String] = ["8005", "8007", "8014", "114372", "119187", "119189", "42130", "42137", "42140", "42131", "42129", "41099", "42141", "42139"]
## The Blackened Hall's seven rooms with no floor over them share one raised vault.
const BLACKENED_HALL: Array[String] = ["42138", "42137", "42140", "42131", "41099", "42141", "42139"]

## The largest `scale` of a room's hand lines that stand `prop` (1.0 when none says one).
func hand_scale(resolved: Dictionary, prop: String) -> float:
	var most: float = 0.0
	for line: Variant in resolved.get("hand", []):
		if line is Dictionary and str(line.get("prop", "")) == prop:
			most = maxf(most, float(line.get("scale", 1.0)))
	return most if most > 0.0 else 1.0

func check_memorials(map_path: String) -> void:
	var result: LayoutPipeline.LayoutResult = LayoutPipeline.load(map_path, preload("res://tests/map_source.gd").layers())
	check(result.error.is_empty(), "The map loads: %s" % result.error)
	if not result.error.is_empty():
		return
	var map: MapCatalogue = result.catalogue
	var overlay: MapOverlay = result.overlay
	var waiting: Dictionary = PropNames.kind_row("statue")["facets"]["rooms"]
	for id: String in MEMORIALS:
		var want: Dictionary = MEMORIALS[id]
		var label: String = "%s (%s)" % [id, map.room_table.name_of(id)]
		check(not waiting.has(OverlayKeys.stable_key(map, id)), "%s is done, so it has left the list of statues kept as the built shape" % label)
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		MapProps.build(view, map, overlay)
		var found: Array[Node3D] = []
		var built: int = 0
		for child: Node in (view.get_node("Props").get_children() if view.has_node("Props") else []):
			if str(child.get_meta("name", "")) == str(want["prop"]):
				found.append(child as Node3D)
			if str(child.get_meta("kind", "")) == "statue" and (str(child.get_meta("appearance", "")) in ["", "built"] or not child.find_children("*", "RoomObjectView", true, false).is_empty()):
				built += 1
		check(found.size() == int(want.get("count", 1)) and built == 0,
			"%s draws %s, %d of it, and no built or nameless statue: %d, %d" % [label, want["prop"], int(want.get("count", 1)), found.size(), built])
		check(not view.lidded, "%s is under no building's lid, so nothing shrinks its statue" % label)
		var tallest: float = 0.0
		var models: Array[String] = [str(want["model"])]
		var prop: PackedStringArray = str(want["prop"]).split(":")
		var look: Dictionary = (PropNames.kind_row(prop[0]).get("appearances", {}) as Dictionary).get(prop[1], {})
		if look.get("any") is Array and str(want["model"]) in look["any"]:
			models.assign(look["any"])
		for holder: Node3D in found:
			check(pieces_of(holder, models).size() == 1, "%s stands the model %s, one of %s" % [label, want["model"], str(models)])
			var box: AABB = holder.transform * box_of(holder)
			tallest = maxf(tallest, box.size.y)
			var ground: float = DrawnGround.in_room(view, holder.position) if CaveRoomField.of(view) != null else 0.0
			check(absf(box.position.y - ground) < 0.12, "%s stands on the ground: %.2f over its floor at %.2f" % [label, box.position.y - ground, ground])
			check(box.position.x > -8.0 and box.end.x < 8.0 and box.position.z > -8.0 and box.end.z < 8.0, "%s stands inside its room: %s to %s" % [label, str(box.position), str(box.end)])
			if want.has("on"):
				var basin: AABB = AABB()
				var statue: AABB = AABB()
				for node: Node in holder.find_children("*", "MeshInstance3D", true, false):
					var drawn := node as MeshInstance3D
					var its: AABB = NatureMeshes.relative_transform(drawn, holder) * drawn.mesh.get_aabb()
					if drawn.mesh == NatureMeshes.mesh(str(want["on"])):
						basin = its
					elif drawn.mesh == NatureMeshes.mesh(str(want["model"])):
						statue = its
				check(basin.size.x > 4.0 and statue.size.x < basin.size.x - 0.8 and statue.size.z < basin.size.z - 0.8
					and Vector2(statue.get_center().x - basin.get_center().x, statue.get_center().z - basin.get_center().z).length() < 0.2
					and statue.position.y < basin.end.y and statue.end.y > basin.end.y + 2.0,
					"%s: the statue stands in the middle of its basin and rises over it: basin %s, statue %s" % [label, str(basin), str(statue)])
		var height: float = float(want["height"]) if want.has("height") else float(look.get("height", 0.0)) * hand_scale(overlay.resolve(map, id), str(want["prop"]))
		check(height > 0.0 and absf(tallest - height) < 0.06, "%s is %.2f tall: %.2f" % [label, height, tallest])
		if want.has("rise"):
			var ceiling: MeshInstance3D = RoomCeiling.build(view, map, overlay)
			var plan: Dictionary = ceiling.get_meta("ceiling_plan")
			var said: float = float(overlay.resolve(map, id).get("ceiling_rise", 0.0))
			check(is_equal_approx(said, float(want["rise"])) and float(plan["edge"]) + float(plan["rise"]) >= float(want["height"]) - 0.05,
				"%s: a rise of %.1f is said and the ceiling's crown stands over a statue of %.1f: its edge at %.2f, its form %.2f more" % [label, said, float(want["height"]), float(plan["edge"]), float(plan["rise"])])
			ceiling.free()
		if id == "119186":
			check_way_through(view, found[0] if not found.is_empty() else null, label)
		view.free()
	check_chimney_tower(map, overlay)
	for id: String in MEMORIAL_VIEWS:
		var seen: int = 0
		for name: String in overlay.room_props(map, id):
			seen += int(PropNames.kind_of(name) == "statue")
		check(seen == 0 and not waiting.has(OverlayKeys.stable_key(map, id)), "%s (%s) only sees the statue beside it and holds none: %d" % [id, map.room_table.name_of(id), seen])
	var crowns: Dictionary = {}
	for id: String in BLACKENED_HALL:
		var outline: Dictionary = RoomCeiling.outline_of(map, overlay, id)
		crowns[snappedf(float(outline["edge"]) + float(outline["rise"]), 0.05)] = true
	print("the Blackened Hall's vault: crowns at %s" % str(crowns.keys()))
	check(crowns.size() == 1 and float(crowns.keys()[0]) >= 9.05, "The Blackened Hall's seven rooms with no floor over them share one raised vault over the bearer: %s" % str(crowns.keys()))

## The rooms of Durin's Chimney that stood its central tower by hand, one a level of the chasm, until MAPEDIT.22.
const CHIMNEY_TOWER_ROOMS: Array[String] = ["37216", "37771", "37521", "37452", "34315", "37894", "37960"]

func check_chimney_tower(map: MapCatalogue, overlay: MapOverlay) -> void:
	for id: String in CHIMNEY_TOWER_ROOMS:
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(map, overlay, id)
		MapProps.build(view, map, overlay)
		var towers: Array[Node3D] = []
		for child: Node in (view.get_node("Props").get_children() if view.has_node("Props") else []):
			if str(child.get_meta("kind", "")) == "chimney_tower":
				towers.append(child as Node3D)
		var label: String = "%s (%s)" % [id, map.room_table.name_of(id)]
		check(towers.is_empty() and not view.lidded, "%s stands no tower of its own: the shaft draws it once: %d" % [label, towers.size()])
		view.free()

## The way from the middle of the Stone Hall (119186) to its east side, where the Gangway into a Tomb begins, runs
## between the colossus' legs: no part of the statue from shin to over a figure's head (0.3 to 2.4 m) within 1.25 m
## of the walked line, which is the room's own x axis (the mossy arch failed this at 0.67 m: check_batch_three()).
func check_way_through(view: MapRoomView, statue: Node3D, label: String) -> void:
	check(statue != null, "%s has its colossus" % label)
	if statue == null:
		return
	var nearest: float = INF
	var lowest_over: float = INF
	for node: Node in statue.find_children("*", "MeshInstance3D", true, false):
		var drawn := node as MeshInstance3D
		var to_room: Transform3D = statue.transform * NatureMeshes.relative_transform(drawn, statue)
		for surface: int in range(drawn.mesh.get_surface_count()):
			for vertex: Vector3 in drawn.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
				var at: Vector3 = to_room * vertex
				if at.y > 0.3 and at.y < 2.4:
					nearest = minf(nearest, absf(at.z))
				if absf(at.z) < 1.25:
					lowest_over = minf(lowest_over, at.y if at.y > 0.3 else INF)
	print("the way between the colossus' legs: %.2f clear each side of the line up to 2.4 m, the lowest stone over it at %.2f" % [nearest, lowest_over])
	check(nearest >= 1.25 and lowest_over >= 2.4, "%s: the way between the colossus' legs is clear for a figure: %.2f each side, %.2f overhead" % [label, nearest, lowest_over])

func check_statue_fountain() -> void:
	var holder: Node3D = stood("fountain", "ulmo")
	var basin := AABB()
	var waterline: float = INF
	var gems: Array[AABB] = []
	var streams: Array[AABB] = []
	for child: Node in holder.find_children("*", "MeshInstance3D", true, false):
		var drawn := child as MeshInstance3D
		var placement: Transform3D = NatureMeshes.relative_transform(drawn, holder)
		var bounds: AABB = placement * drawn.mesh.get_aabb()
		if drawn.mesh == NatureMeshes.mesh("fountain_basin"):
			basin = bounds
			for i: int in drawn.mesh.get_surface_count():
				var pool := drawn.mesh.surface_get_material(i) as StandardMaterial3D
				if pool != null and pool.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					var points: PackedVector3Array = GpuReadback.arrays(drawn.mesh, i)[Mesh.ARRAY_VERTEX]
					for vertex: Vector3 in points:
						waterline = minf(waterline, (placement * vertex).y)
		elif drawn.get_parent() is RoomObjectView:
			var surface := drawn.material_override as StandardMaterial3D
			if (surface != null and surface.emission_enabled and surface.emission != Color.BLACK and surface.emission_energy_multiplier > 0.0
					and surface.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA and surface.albedo_color.a < 1.0):
				gems.append(bounds)
			else:
				streams.append(bounds)
	check(basin.has_volume() and gems.size() == 1 and gems[0].position.y < basin.end.y and gems[0].end.y > basin.end.y,
		"One translucent, radiant crystal rests on the fountain's central drum")
	check(streams.size() == 1 and absf(streams[0].position.y - waterline) < 0.04 and streams[0].end.y > basin.end.y
		and streams[0].size.x < basin.size.x and streams[0].size.z < basin.size.z, "Water falls from above the drum into the basin")
	holder.get_parent().free()

## A statue's look is who it shows and its state (PropLooks.faceted(), the kind's `facets`; the user, 2026-10-08): by
## the room's words where they say, else by who built the place; whole, broken or fallen by the words, else by the
## place's state and the room; a prominent one keeps the built shape; every look is a model that stands.
func check_statues() -> void:
	var kind: Dictionary = PropNames.kind_row("statue")
	var facets: Dictionary = kind["facets"]
	var looks: Dictionary = kind["appearances"]
	var cases: Array = [
		["A tall statue of a dwarf, dressed in metal armour stands here.", "", "", "dwarven"],
		["Ruined statues of Dwarven-lords line the walls.", "", "", "dwarven_broken"],
		["The corpse of the dwarven statue is lying here.", "elven", "", "dwarven_fallen"],
		["A statue of a troll is posed in a moment of flight yet forever frozen in stone.", "", "", "trollish"],
		["Along the wall are three large statues of Noldor elves.", "dwarven", "", "elven"],
		["A stone statue of a bear looks very lively.", "", "", "beast"],
		["A large statue of an unknown soldier stands here.", "", "", "mannish"],
		["Along the wall you can see a few statues of the former kings of Moria, toppled over and smashed.", "dwarven", "defiled", "dwarven_fallen"],
		["Statues of warriors are standing around the sarcophagus.", "elven", "", "elven"],
		["A weather-worn statue lies near the road here, having toppled over decades ago.", "", "", "figure_fallen"],
		["Along the walls there are broken statues.", "numenorean", "", "mannish_broken"],
		["A large statue stands before the eastern wall.", "dwarven", "", "dwarven"],
		["A large statue stands before the eastern wall.", "elven", "", "elven"],
		["A large statue stands before the eastern wall.", "orcish", "", "orcish"],
		["A large statue stands before the eastern wall.", "hobbit", "", "figure"],
		["A large statue stands before the eastern wall.", "", "", "figure"],
		["The dwarves fell here. A statue stands in the corner.", "", "", "figure"],
		["A large statue stands here in memory of the fallen elves.", "", "", "elven"],
	]
	for row: Array in cases:
		var got: String = PropLooks.faceted(facets, looks, "mume:1", row[0], row[1], row[2])
		check(got == row[3], "\"%s\" in a %s place is %s: %s" % [row[0], row[1] if not str(row[1]).is_empty() else "nameless", row[3], got])
	# Words silent: a defiled or ruined hall's statues are some whole, some broken, some fallen, a room's always the same;
	# a kept hall's whole.
	var by_state: Dictionary = {}
	for n: int in range(200):
		var look: String = PropLooks.faceted(facets, looks, "mume:%d" % n, "A statue stands here.", "dwarven", "defiled")
		by_state[look] = int(by_state.get(look, 0)) + 1
		check(look == PropLooks.faceted(facets, looks, "mume:%d" % n, "A statue stands here.", "dwarven", "defiled"), "a room's statue is the same every time") if n < 3 else null
		check(PropLooks.faceted(facets, looks, "mume:%d" % n, "A statue stands here.", "dwarven", "") == "dwarven", "a kept hall's statue is whole") if n < 3 else null
	check(by_state.size() == 3 and by_state.has("dwarven") and int(by_state["dwarven_broken"]) > int(by_state["dwarven_fallen"]) and int(by_state["dwarven"]) > 20,
		"A defiled dwarven hall's statues are whole, broken (most) and fallen: %s" % str(by_state))
	# A prominent one, by the hand's list, keeps the built shape whatever the words say.
	var hand: Dictionary = facets["rooms"]
	# (36 on 2026-10-08; a room leaves the list when it gets its own model or its people's common statue by hand:
	# check_memorials().)
	# Since 2026-10-10 none (the user: "We generated enough statue to fix this silly prop"): the prominent ones go by
	# their words and builders, and the built look is the hooded figure's model.
	check(hand.is_empty(), "No room keeps the built capsule figure: %d" % hand.size())
	# Every look stands: its model alone (the built one a built shape), on the ground, no taller than 3.1.
	for look: String in looks:
		var statue: Node3D = stood("statue", look)
		var built: bool = false
		check(statue.find_children("*", "MeshInstance3D", true, false).size() >= 1 and (not statue.find_children("*", "RoomObjectView", true, false).is_empty()) == built,
			"The statue's look %s stands as %s" % [look, "the built shape" if built else "a model"])
		if not built:
			var box: AABB = box_of(statue)
			# A memorial's own look (MEMORIAL_LOOKS) is as tall as its entry says; every other no taller than 3.1.
			if look in MEMORIAL_LOOKS:
				check(absf(box.position.y) < 0.05 and absf(box.size.y - float(looks[look]["height"])) < 0.05 and float(looks[look]["height"]) >= 2.0,
					"%s on the ground, as tall as it says (%s): %s" % [look, str(looks[look]["height"]), str(box.size)])
			else:
				check(absf(box.position.y) < 0.05 and box.size.y > 0.9 and box.size.y <= 3.1 and maxf(box.size.x, box.size.z) < 4.2, "%s on the ground, its size %s" % [look, str(box.size)])
			if look.ends_with("_broken") or look.ends_with("_fallen"):
				var whole: Node3D = stood("statue", look.get_slice("_", 0))
				check(box.size.y < box_of(whole).size.y - 0.3, "%s is lower than the whole statue" % look)
				whole.get_parent().free()
		statue.get_parent().free()

func check_drawn_plants() -> void:
	var drawn: Dictionary = ImportedPieces.column("drawn")
	check(not drawn.is_empty(), "some plants state the height they are drawn at")
	for piece: String in drawn:
		var own: float = NatureKit.drawn_height(piece)
		var one: MeshInstance3D = MapProps.kit_piece({"piece": piece, "height": own * 3.0, "widest": NatureKit.width_of(piece) * 0.01}, null)
		if one == null:
			check(false, "%s loads" % piece)
			continue
		var tall: float = one.position.y + first_level_box(one.mesh).end.y * one.scale.y
		check(absf(tall - own) < 0.01, "%s stands as high above the ground as its row says, whatever the rule: %.3f of %.3f" % [piece, tall, own])
		one.free()
		var spec: Dictionary = {"models": [piece], "height": [own, own]}
		var per: PackedFloat32Array = CoverSettle.look_facts(spec)["per"]
		for reduced: bool in [false, true]:
			var above: float = first_level_box(NatureMeshes.mesh(piece, reduced)).end.y - NatureKit.base_of(piece)
			var covered: float = per[0] * own * CoverCodecs.LAND_DETAIL_SCALE * above
			var leeway: float = own * LOWER_LEVEL_SHARE if reduced else 0.01
			check(absf(covered - own) < leeway, "%s in the cover, %s level first, stands as high above the ground as its row says: %.3f of %.3f"
				% [piece, "middle" if reduced else "full", covered, own])
	var box := PiecePlacer.area_of(Rect2(-8, -8, 16, 16))
	var bunch: Dictionary = {"least": 2, "most": 3, "apart": 0.4}
	for i: int in range(12):
		var lone: Array = [[Vector2(i * 0.7 - 4.0, 0.0), 0.0, 1.0, 0.0, 0, 1.0]]
		var stood: int = CoverPlan.bunched(lone, bunch, box, []).size()
		check(stood >= 2 and stood <= 3, "a bunched plant stands two or three where one was placed: %d" % stood)

## The user's Meshy downloads of 2026-10-11 (data/props/meshy_kits/singles-2026-10-11.json, entrances-2026-10-11.json,
## imported 2026-10-16): each loads, joins its kind where its catalogue puts it, and stands at the kind's size.
func check_downloads_1011() -> void:
	for piece: String in ["single_shelf_weathered_timber", "single_ladder_leaning", "single_carpet_ornate", "single_wall_crenellated_mossy",
			"single_wagon_stones", "entrance_medieval_cottage", "entrance_tudor_cottage", "entrance_stonewatch_tower",
			"single_signboard_rustic", "single_chandelier_candlelit", "single_trapdoor_hatch", "entrance_gabled_timber_house",
			"single_rope_bridge_mossy", "single_rope_bridge_long"]:
		check(NatureMeshes.mesh(piece) != null, "%s loads" % piece)
	for row: Array in [["shelf", 0, "single_shelf_weathered_timber"], ["ladder", 0, "single_ladder_leaning"], ["ruins", 1, "single_wall_crenellated_mossy"],
			["notice", 0, "single_signboard_rustic"]]:
		var piece: Dictionary = PropNames.kind_row(row[0])["pieces"][row[1]]
		check(row[2] in (piece.get("any", []) as Array), "%s may be %s" % [row[0], row[2]])
		var one: MeshInstance3D = MapProps.kit_piece(piece.merged({"piece": row[2]}, true), null)
		var size: Vector3 = one.transform.basis.get_scale() * one.mesh.get_aabb().size
		var widest: float = float((piece.get("widest_of", {}) as Dictionary).get(row[2], piece.get("widest", 99.0)))
		check(maxf(size.x, size.z) <= widest + 0.01 and size.y <= float(piece.get("height", 99.0)) + 0.01,
			"%s's %s within the kind's size (%.2f wide, %.2f tall at most): %s" % [row[0], row[2], widest, float(piece.get("height", 99.0)), str(size)])
		one.free()
	var timber: int = 0
	for i: int in range(80):
		var shelf: Node3D = stood("shelf", "", Vector3(i * 3, 0, 0))
		timber += pieces_of(shelf, ["single_shelf_weathered_timber"]).size()
		shelf.get_parent().free()
	check(timber > 0 and timber < 80, "some shelves of 80 are the timber shelf: %d" % timber)
	var plain: Node3D = stood("rug", "")
	var woven: String = str((PropNames.kind_row("rug")["pieces"] as Array)[0]["piece"])
	check(pieces_of(plain, ["single_carpet_ornate"]).is_empty() and pieces_of(plain, [woven]).size() == 1, "a plain rug is the kind's plain rug, %s" % woven)
	plain.get_parent().free()
	var rich: Node3D = stood("rug", "rich")
	var carpet: AABB = box_of(rich)
	check(pieces_of(rich, ["single_carpet_ornate"]).size() == 1 and rich.find_children("*", "RoomObjectView", true, false).is_empty()
		and absf(carpet.size.x - 3.0) < 0.05 and carpet.size.z < 2.5 and carpet.size.y < 0.1,
		"a rich rug is the ornate carpet alone, 3.0 along the room, flat: %s" % str(carpet.size))
	rich.get_parent().free()
	var by_id: Dictionary = {}
	for rule: Variant in (JSON.parse_string(FileAccess.get_file_as_string("res://data/props/rules.json")) as Dictionary)["rules"]:
		by_id[str((rule as Dictionary).get("id", ""))] = rule
	for id: String in ["rug-desc", "rug-seen"]:
		var looks := RegEx.create_from_string(str(by_id[id].get("appearance", "")))
		var said: RegExMatch = looks.search("A rich, red carpet covers the floor.")
		check(said != null and said.get_string(1) == "rich" and PropNames.kind_row("rug")["appearances"].has(said.get_string(1)), "%s reads a rich carpet" % id)
		check(looks.search("A thick carpet of moss covers the stones.") == null and looks.search("An old rug lies here.") == null, "%s leaves a thick or an old rug built" % id)
	var quarry: Node3D = stood("stone_blocks", "")
	var wagon: AABB = model_box(quarry, "single_wagon_stones")
	check(pieces_of(quarry, ["single_wagon_stones"]).size() == 1 and absf(maxf(wagon.size.x, wagon.size.z) - 2.4) < 0.05,
		"a quarry's blocks have the wagon of stones, 2.4 long: %s" % str(wagon.size))
	quarry.get_parent().free()
	var lit: Node3D = stood("torch", "chandelier")
	var wheel: AABB = model_box(lit, "single_chandelier_candlelit")
	check(pieces_of(lit, ["single_chandelier_candlelit"]).size() == 1 and absf(wheel.end.y - 3.3) < 0.05 and absf(wheel.size.y - 0.9) < 0.05
		and wheel.position.y >= PropSlots.HEAD_HEIGHT - 0.01, "a chandelier hangs on its arm, top 3.3 up, 0.9 deep: %s" % str(wheel))
	lit.get_parent().free()
	var hung: Dictionary = by_id.get("chandelier-desc", {})
	check(hung.get("props", []) == ["torch:chandelier"] and RegEx.create_from_string(str(hung["description"])).search("A great chandelier hangs from the beams.") != null
		and RegEx.create_from_string(str(hung["not"])).search("A set of huge crystal chandeliers hang from the ceiling") != null
		and RegEx.create_from_string(str(hung["not"])).search("A large lantern hangs, almost like a chandelier.") != null,
		"chandelier-desc reads one hung chandelier, not a crystal one or a lantern like one")
	check(PropSlots.model_hangs("single_chandelier_candlelit") and not PropSlots.model_hangs("single_trapdoor_hatch"), "the chandelier hangs, the lid does not")
	check(absf(maxf(NatureKit.entry_of("single_rope_bridge_mossy")["width"], 0.0) - 2.0) < 0.02
		and absf(float(NatureKit.entry_of("single_rope_bridge_long")["width"]) - 16.0) < 0.02, "the rope bridges are 2 and 16 long")
	var spec: Dictionary = PropNames.kind_row("bridge")
	var group := Node3D.new()
	root.add_child(group)
	var rope: Node3D = MapProps.place(group, spec, "rope", {"position": Vector3.ZERO, "yaw": 0.0}, null)
	var span: AABB = model_box(rope, "single_rope_bridge_long")
	check(pieces_of(rope, ["single_rope_bridge_long"]).size() == 1 and rope.find_children("*", "RoomObjectView", true, false).is_empty()
		and absf(span.size.x - ObjectBridges.DECK_LENGTH) < 0.05 and absf(span.size.z - WayShape.deck_width()) < 0.05
		and absf(span.size.y - RopeBridgeModel.HEIGHT) < 0.05 and absf(span.position.y + RopeBridgeModel.SINK) < 0.02,
		"a rope bridge is the rope bridge model across the deck: %s" % str(span))
	var open: Node3D = MapProps.place(group, spec, "rope", {"position": Vector3(40, 0, 0), "yaw": 0.0, "openings": [Vector3(-2.0, 2.0, 1.0)]}, null)
	check(pieces_of(open, ["single_rope_bridge_long"]).is_empty() and not open.find_children("*", "RoomObjectView", true, false).is_empty(),
		"one with a way down opening beside its deck is the built rope bridge")
	var plank: Node3D = MapProps.place(group, spec, "", {"position": Vector3(80, 0, 0), "yaw": 0.0}, null)
	check(pieces_of(plank, ["single_rope_bridge_long"]).is_empty(), "a plank bridge is not")
	group.free()
