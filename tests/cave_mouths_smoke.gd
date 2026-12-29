# tier: map
# world: readonly
extends "res://tests/test_support.gd"

const WayFixture = preload("res://tests/way_fixture.gd")
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")
const SpaceFixture = preload("res://tests/space_fixture.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	made_up()
	plates_before_the_back()
	abutment_opening_rule()
	bridge_leaves_the_way_open()
	opening_stands_on_its_bridge()
	a_way_in_without_a_model_is_drawn_as_its_word_says()
	stair_border_on_slope()
	if argument("map").is_empty():
		print("Cave mouths: made-up checks done; no --map, so the real map's are skipped")
		end_test(1 if failed else 0)
		return
	await real_map()
	mouths_keep_their_side()
	end_test(1 if failed else 0)

func hand_mouth_model_is_a_mouth() -> void:
	var free: Dictionary = MouthFrame.row_of(CaveMouth.FREE_FRAMES[0])
	check(not free.is_empty() and MouthFrame.mouth_model(str(free.get("path", ""))), "The free rock's file is a mouth model: %s" % [free.get("path")])
	check(not MouthFrame.mouth_model("res://assets/props/not_a_mouth.glb") and not MouthFrame.mouth_model(""), "Another file is no mouth model")
	if free.is_empty() or not ResourceLoader.exists(str(free["path"])):
		return
	var holder := Node3D.new()
	root.add_child(holder)
	var icon := PortalIcon.new()
	holder.add_child(icon)
	icon.build({"icon": "cave", "model": str(free["path"]), "id": &"space:made-up"}, {})
	check(labelled(icon, "Model").is_empty(), "A cave's hand mouth model is not drawn raw over its footprint")
	check(str(icon.get_meta(CaveMouth.HAND_MOUTH, "")) == CaveMouth.FREE_FRAMES[0], "The hand's mouth model is kept for its knob")
	var hand: Dictionary = CaveMouth.knob_frame(7, false, CaveMouth.FREE_FRAMES[0])
	check(str(hand.get("model", "")) == CaveMouth.FREE_FRAMES[0] and bool(hand.get(MouthFrame.OWN_COLOUR, false)), "The knob is the hand's own model: %s" % [hand])
	check(float((hand.get("scale", [9.0]) as Array)[0]) <= 1.0 and float((hand.get("scale", [9.0]) as Array)[1]) * 5.157 <= CaveMouth.KNOB_FREE.y + 0.01,
		"The hand's knob stands at its own size at most: %s" % [hand])
	var stood := PortalIcon.new()
	holder.add_child(stood)
	check(MouthFrame.build(stood, hand, Color(0.9, 0.9, 0.9)), "The hand's knob is drawn")
	var frames: Array[MeshInstance3D] = labelled(stood, "Frame")
	var mesh: Mesh = frames[0].mesh if not frames.is_empty() else null
	check(mesh != null and frames[0].material_override == mesh.surface_get_material(0), "The hand's knob keeps the model's own colours")
	check(not FootNumbers.lays_footprint_ground({"icon": "cave"}) and FootNumbers.lays_footprint_ground({"icon": "house"})
		and FootNumbers.lays_footprint_ground({"icon": "cave"}, "miniature"), "A cave's way in lays no footprint ground; a house's and a miniature's do")
	holder.free()

const POCKET_BACK: float = 0.6 - 0.2 + 0.25 - CaveMouth.SEAT_FRONT
const CUT_HALF: float = 2.0 / 8.0 / 2.0

func plates_before_the_back() -> void:
	var holder := Node3D.new()
	root.add_child(holder)
	var frames: Array[Dictionary] = [{"bare": [2.6, 3.3]}, {"bare": [1.8, 1.8]}, {"bare": [5.0, 2.4], "open": true}]
	var doc: Variant = JsonFile.cached(MouthFrame.MOUTH_FRAMES)
	for row: Variant in ((doc as Dictionary).get("frames", []) as Array) if doc is Dictionary else []:
		if row is Dictionary and (row as Dictionary).get("opening") is Dictionary:
			for deep: float in [1.0, 3.6]:
				frames.append({"model": str((row as Dictionary)["id"]), "scale": [1.0, 1.0, deep]})
	var late: Array[String] = []
	var drawn: int = 0
	for frame: Dictionary in frames:
		var icon := PortalIcon.new()
		holder.add_child(icon)
		if MouthFrame.build(icon, frame, Color(0.5, 0.5, 0.5)):
			for piece: MeshInstance3D in labelled(icon, "Mouth"):
				drawn += 1
				var box: AABB = piece.transform * piece.mesh.get_aabb()
				if box.get_center().z > POCKET_BACK - CUT_HALF:
					late.append("%s %s at %.2f" % [frame, str(piece.get_meta("label", "")), box.get_center().z])
		icon.free()
	holder.free()
	check(drawn >= 6 and late.is_empty(), "Every plate stands before the pocket's back line (%.2f behind the front): %d drawn, %s" % [
		POCKET_BACK - CUT_HALF, drawn, late])

func argument(name: String) -> String:
	for entry: String in OS.get_cmdline_user_args():
		if entry.begins_with("--%s=" % name):
			return entry.trim_prefix("--%s=" % name)
	return ""

func room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary, server: String = "") -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": server, "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

func labelled(icon: PortalIcon, label: String) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) == label:
			found.append(piece)
	return found

func rimmed(icon: PortalIcon, what: String) -> void:
	var pit: Array[MeshInstance3D] = labelled(icon, "Pit")
	var rim: Array[MeshInstance3D] = labelled(icon, "Rim")
	check(pit.size() == 1 and rim.size() >= 6, "%s: a dark opening ringed with rock pieces: %d pit, %d rim" % [what, pit.size(), rim.size()])
	check(labelled(icon, "Mouth").is_empty() and labelled(icon, "Hill").is_empty(),
		"%s: no black disc standing in rock and no heap of boulders: %s" % [what, icon.pieces.map(func(p: MeshInstance3D) -> String: return str(p.name))])
	if pit.size() != 1:
		return
	var box: AABB = pit[0].transform * pit[0].mesh.get_aabb()
	check(box.position.y < -0.4 and box.end.y > 0.0 and box.size.y >= 0.8, "%s: the opening goes down under the floor, a funnel not a flat disc: %s" % [what, box])
	var stand: float = 0.0
	for piece: MeshInstance3D in rim:
		stand = maxf(stand, (piece.transform * piece.mesh.get_aabb()).end.y)
	check(stand >= box.end.y and stand < 2.5, "%s: the rim stands over the opening's lip, low: %.2f over %.2f" % [what, stand, box.end.y])
	check(not labelled(icon, "Way").is_empty(), "%s: a track of stones leads to the rim" % what)

func leaves_fit() -> void:
	var door: Mesh = CaveKit.door_leaf()
	if door != null:
		for size: Vector2 in [Vector2(1.4, 2.2), Vector2(3.0, 3.6), Vector2(5.2, 4.1), Vector2(2.0, 5.0)]:
			var box: AABB = CaveKit.leaf_fit(door, size, 0.4) * door.get_aabb()
			check(is_equal_approx(box.size.x, size.x) and is_equal_approx(box.size.y, size.y) and absf(box.get_center().x) < 0.001 and absf(box.position.y) < 0.001,
				"a leaf in an opening %s is as wide and high as it, centred, on its floor: %s" % [size, box])
	var built: Array[PortalIcon] = []
	var inset := PortalIcon.new()
	inset.build_inset({})
	built.append(inset)
	var doc: Variant = JsonFile.cached(MouthFrame.MOUTH_FRAMES)
	for row: Variant in ((doc as Dictionary).get("frames", []) as Array) if doc is Dictionary else []:
		var framed := PortalIcon.new()
		framed.build_inset({}, true, false, {"model": str((row as Dictionary).get("id", "")), "scale": [1.0, 1.0, 1.0]})
		built.append(framed)
	for whole: bool in [false, true]:
		var knob := PortalIcon.new()
		CaveMouth.build_knob(knob, {}, whole)
		built.append(knob)
	var hole := PortalIcon.new()
	CaveMouth.build_hole(hole, 12.0, 8.0, {}, 0.0, true)
	built.append(hole)
	var leafy: Array[String] = []
	for icon: PortalIcon in built:
		if not labelled(icon, "DoorLeaf").is_empty():
			leafy.append(str(icon.get_meta("frame_model", icon.get_meta(CaveMouth.KNOB, "inset or hole"))))
		icon.free()
	check(leafy.is_empty(), "no cave mouth draws a leaf of its own (WayObject draws the way's): %s" % [leafy])

func ramp_rule() -> void:
	var icon := PortalIcon.new()
	CaveMouth.build_hole(icon, 12.0, 8.0, {}, 0.0, true)
	var ramp: Array[MeshInstance3D] = labelled(icon, "Ramp")
	var pit: Array[MeshInstance3D] = labelled(icon, "Pit")
	var plain := PortalIcon.new()
	CaveMouth.build_hole(plain, 12.0, 8.0, {}, 0.0, false)
	check(ramp.size() == 1 and labelled(plain, "Ramp").is_empty(), "the ramp is one piece, and only where asked")
	if ramp.size() == 1 and pit.size() == 1:
		var slope: AABB = ramp[0].transform * ramp[0].mesh.get_aabb()
		check(slope.size.y > 0.3 and slope.size.y < Grid.LEVEL_HEIGHT * 0.5 and slope.position.y < 0.0,
			"the ramp is a short slope going down, well under a storey: %s" % [slope])
		check(labelled(icon, "Rim").size() < labelled(plain, "Rim").size(), "the ring is open where the ramp comes in")
	check(plain.has_meta(CaveMouth.CENTRE), "a funnel has its middle for the seat")
	rimmed(plain, "A hole mouth")
	icon.free()
	plain.free()

func made_up() -> void:
	hand_mouth_model_is_a_mouth()
	tones_muted()
	hill_is_hump()
	leaves_fit()
	ramp_rule()
	var map := MapCatalogue.new()
	room(map, "1", Vector3i(0, 0, 0), "FIELD", {"north": "10", "east": "2"})
	room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1", "north": "11"})
	room(map, "10", Vector3i(40, 40, 0), "CAVERN", {"south": "1", "east": "11"})
	room(map, "11", Vector3i(41, 40, 0), "CAVERN", {"west": "10", "south": "2"})
	room(map, "20", Vector3i(5, 0, 0), "INDOORS", {})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({
		"cave:test": {"rooms": ["10", "11"], "front": "1 north", "origin": "hand", "display": "instance"},
		"house:test": {"rooms": ["20"], "front": "2 east", "origin": "hand", "display": "instance"}}))
	var overlay := MapOverlay.new()
	bake_made_up(map, overlay)
	var seats_path: String = map.bake_folder.path_join(BakeFolder.MOUTH_SEATS)
	var seats_file := FileAccess.open(seats_path, FileAccess.WRITE)
	seats_file.store_string(JSON.stringify({"drawn": {"1:north": {"drawn": "pocket"}}}))
	seats_file.close()
	BakedFixture.twin(seats_path)
	WorldPack.forget()
	var holder := Node3D.new()
	root.add_child(holder)
	var cave := LocalSpaceRoot.new()
	holder.add_child(cave)
	cave.configure(map, overlay, &"cave:test", null, Vector3i.ZERO)
	check(cave.icon != null and cave.icon.kind == "cave", "The test's cave is drawn as a cave front: %s" % [cave.icon.kind if cave.icon != null else ""])
	if cave.icon != null:
		check(labelled(cave.icon, "Pit").is_empty() and (cave.icon.has_meta(CaveMouth.KNOB) or not labelled(cave.icon, "Mouth").is_empty()),
			"A cave with no baked hole is an opening, never a funnel on flat ground: %s" % [cave.icon.pieces.map(func(p: MeshInstance3D) -> String: return str(p.get_meta("label", "")))])
	var house := LocalSpaceRoot.new()
	holder.add_child(house)
	house.configure(map, overlay, &"house:test", null, Vector3i.ZERO)
	check(house.icon != null and labelled(house.icon, "Pit").is_empty() and labelled(house.icon, "Rim").is_empty(),
		"A house front has no hole and no rim")
	holder.free()

func abutment_opening_rule() -> void:
	check(CaveMouth.LOOK_OF_WORD.get("abutment_opening") == CaveMouth.ABUTMENT and CaveMouth.ABUTMENT in CaveMouth.LOOKS,
		"The bake's abutment_opening is drawn as the abutment's opening")
	var icon := PortalIcon.new()
	root.add_child(icon)
	CaveMouth.build_abutment_opening(icon, BridgeAbutment.DEPTH)
	var darks: Array[MeshInstance3D] = labelled(icon, "Opening")
	check(labelled(icon, "Abutment").is_empty() and darks.size() == 1, "The opening is its own shape on the face, with no stone set round it: %d pieces" % icon.pieces.size())
	if darks.size() == 1:
		var dark: AABB = darks[0].transform * darks[0].mesh.get_aabb()
		var front: float = float(icon.get_meta("mouth_front", NAN))
		check(is_equal_approx(front, BridgeAbutment.DEPTH) and absf(dark.position.z) < 0.1,
			"The dark stands on the face, never out in the water, mouth_front behind it to the side line: %s, %.2f" % [dark, front])
		check(dark.position.y < 0.0, "The dark goes under the water: %s" % dark)
		passage_is_the_rings_stone(darks[0])
	check(icon.has_meta(CaveMouth.WATER) and icon.has_meta(CaveMouth.KNOB) and labelled(icon, BankMouth.LEDGE).is_empty() \
		and labelled(icon, "Knob").is_empty(), "The abutment's opening is stood at the water (knob_on_land()) and draws no rock at the waterline")
	icon.free()
	var river := PortalIcon.new()
	root.add_child(river)
	CaveMouth.build_abutment_opening(river, BridgeAbutment.DEPTH, Vector2(8.0, 4.4))
	var wide: MeshInstance3D = labelled(river, "Opening")[0]
	var hole: AABB = wide.transform * wide.mesh.get_aabb()
	check(absf(hole.size.x - 8.0) < 0.9 and absf(hole.end.y - 4.4) < 0.5, "A river's opening is as wide and high as its way is cut: %s" % hole)
	river.free()

func passage_is_the_rings_stone(dark: MeshInstance3D) -> void:
	var bridge: Node3D = BridgeModel.make(BridgeModel.HIGH)
	var ring := (bridge.get_node(BridgeAbutment.NODE_NAME) as MeshInstance3D).material_override as ShaderMaterial
	var drawn := dark.material_override as ShaderMaterial
	var same: bool = drawn != null and drawn.shader == ring.shader
	if same:
		for field: String in ["albedo_height", "layer", "metres", "tint"]:
			same = same and drawn.get_shader_parameter(field) == ring.get_shader_parameter(field)
	check(same, "The passage is drawn with the stone and light of the bridge's abutment round it (FIX.2346)")
	bridge.free()
	var arrays: Array = dark.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: Variant = arrays[Mesh.ARRAY_NORMAL]
	var colours: Variant = arrays[Mesh.ARRAY_COLOR]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	if normals == null or colours == null:
		check(false, "The passage gives its material normals and a fade (FIX.2346)")
		return
	var out_of_face: bool = true
	for normal: Vector3 in normals as PackedVector3Array:
		out_of_face = out_of_face and normal.dot(Vector3.FORWARD) > 0.99
	check(out_of_face, "The passage is lit as the face it is cut in, by the sun and the sky alike (FIX.2346)")
	var box: AABB = dark.mesh.get_aabb()
	var middle := Vector3(box.get_center().x, box.position.y + box.size.y * 0.4, box.get_center().z)
	var front: Array[float] = []
	var deepest: float = 1.0
	var nearest: float = INF
	for k: int in points.size():
		var share: float = (colours as PackedColorArray)[k].r
		if absf(points[k].x - box.position.x) < 0.001 or absf(points[k].x - box.end.x) < 0.001 or absf(points[k].y - box.end.y) < 0.001:
			front.append(share)
		if points[k].distance_to(middle) < nearest:
			nearest = points[k].distance_to(middle)
			deepest = share
	check(not front.is_empty() and front.min() >= 0.5 and front.max() < 1.0,
		"The front of the passage reads as its stone, never black and never lighter than the rock round it (FIX.2346): %s" % [front])
	check(not front.is_empty() and deepest > 0.0 and deepest < 0.25 * float(front.min()),
		"The open way is the short passage fading into shadow (FIX.1985): %.2f behind %s" % [deepest, front])
	var turned: int = 0
	for k: int in range(0, indices.size(), 3):
		var a: Vector3 = points[indices[k]]
		if (points[indices[k + 1]] - a).cross(points[indices[k + 2]] - a).dot(Vector3.FORWARD) > 0.0:
			turned += 1
	check(turned == 0, "Every face of the passage is turned to who looks into it: %d turned away" % turned)

func bridge_leaves_the_way_open() -> void:
	var sill: float = -Grid.LEVEL_HEIGHT
	var looks: Array[String] = ["", "stone", "marble", "log"]
	for piece: String in BridgeModel.BUILT:
		looks.append(BridgeModel.LOOK + piece)
	looks.append_array(ObjectBridges.PLACEHOLDERS)
	for row: Variant in ((JsonFile.cached(BridgeCatalogue.PATH) as Dictionary)["rooms"] as Dictionary).values():
		var model: String = str((row as Dictionary).get("model", ""))
		if not model.is_empty() and not looks.has(BridgeModel.LOOK + model) and not model in BridgeModel.CORNER_PIECES and BridgeModel.stands(BridgeModel.LOOK + model, {}):
			looks.append(BridgeModel.LOOK + model)
	for look: String in looks:
		var deck: Node3D = BridgeFace.built(look, {})
		root.add_child(deck)
		var depth: float = maxf(BridgeFace.depth_of(deck, sill, CaveMouth.ABUT_OPENING), BridgeAbutment.DEPTH)
		var icon := PortalIcon.new()
		root.add_child(icon)
		CaveMouth.build_abutment_opening(icon, depth)
		var dark: AABB = labelled(icon, "Opening")[0].transform * labelled(icon, "Opening")[0].mesh.get_aabb()
		var hidden: Array[String] = []
		for end: float in [-1.0, 1.0]:
			var face: float = end * (ObjectBridges.DECK_LENGTH * 0.5 - (float(icon.get_meta("mouth_front")) - dark.position.z))
			if columns_closed(deck, face, sill):
				hidden.append("end %+.0f, face at %.2f" % [end, face])
		check(hidden.is_empty(), "Under a bridge '%s' the way out in its end is in sight from the room: %s" % [look, hidden])
		icon.free()
		deck.free()

func columns_closed(deck: Node3D, face: float, sill: float) -> bool:
	for height: float in [0.3, 0.9, 1.5]:
		for across: float in [-0.6, -0.2, 0.2, 0.6]:
			var clear: bool = true
			for node: Node in deck.find_children("*", "MeshInstance3D", true, false):
				var piece := node as MeshInstance3D
				var into: Transform3D = piece.global_transform.affine_inverse()
				clear = clear and GpuReadback.triangles(piece.mesh).intersect_segment(into * Vector3(0.0, sill + height, across), into * Vector3(face, sill + height, across)).is_empty()
			if clear:
				return false
	return true

func opening_stands_on_its_bridge() -> void:
	var map := MapCatalogue.new()
	room(map, "1", Vector3i(0, 0, 0), "CITY", {"south": "2"})
	room(map, "2", Vector3i(0, -1, 0), "CITY", {"north": "1", "south": "3"}, "1529262")
	room(map, "3", Vector3i(0, -2, 0), "CITY", {"north": "2"})
	room(map, "4", Vector3i(0, -1, -1), "WATER", {"east": "5"})
	room(map, "5", Vector3i(1, -1, -1), "WATER", {"west": "4"})
	room(map, "6", Vector3i(6, 0, 0), "FIELD", {"east": "7"})
	room(map, "7", Vector3i(7, 0, 0), "FIELD", {"west": "6"})
	LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"space:town": {"rooms": ["1", "2", "3", "4", "5"], "origin": "hand", "display": "instance"}}))
	bake_made_up(map, MapOverlay.new())
	check(BridgeFace.deck_room_over(map, "4") == "2" and BridgeFace.deck_room_over(map, "5").is_empty(),
		"The bridge a storey over the river is found from under it, and nowhere beside: '%s', '%s'" % [BridgeFace.deck_room_over(map, "4"), BridgeFace.deck_room_over(map, "5")])
	check(absf(BridgeFace.over(map, "4", CaveMouth.ABUT_OPENING) - 2.0) < 0.05, "The high span's pier stands 2 units in from its bank: %.2f" % BridgeFace.over(map, "4", CaveMouth.ABUT_OPENING))
	check(is_equal_approx(BridgeFace.over(map, "5", CaveMouth.ABUT_OPENING), BridgeAbutment.DEPTH), "Under no bridge the opening keeps the abutment's depth")

func a_way_in_without_a_model_is_drawn_as_its_word_says() -> void:
	for word: String in ["abutment_opening", "none"]:
		var map := MapCatalogue.new()
		room(map, "1", Vector3i.ZERO, "FIELD", {"north": "10"})
		room(map, "10", Vector3i(0, 1, 0), "CAVE", {"south": "1"})
		LayoutSpaces.apply_spaces(map.layout, SpaceFixture.section({"cave:bare": {"rooms": ["10"], "front": "1 north", "origin": "hand",
			"display": "instance", "icon": "cave", "portals": {"1 north": {"look": "none"}}}}))
		var overlay := MapOverlay.new()
		bake_made_up(map, overlay)
		var seats_path: String = map.bake_folder.path_join(BakeFolder.MOUTH_SEATS)
		var seats_file := FileAccess.open(seats_path, FileAccess.WRITE)
		seats_file.store_string(JSON.stringify({"drawn": {"1:north": {"drawn": word}}}))
		seats_file.close()
		BakedFixture.twin(seats_path)
		WorldPack.forget()
		check(str(map.layout.space(&"cave:bare").get("outside", "")) == "none", "The test's way has no entrance model")
		var holder := Node3D.new()
		root.add_child(holder)
		var way_in := LocalSpaceRoot.new()
		holder.add_child(way_in)
		way_in.configure(map, overlay, &"cave:bare", null, Vector3i.ZERO)
		if word == "none":
			check(way_in.icon == null, "A way in that is worded none draws nothing outside")
		else:
			check(way_in.icon != null and labelled(way_in.icon, "Opening").size() == 1,
				"A way in without a model is drawn as its word says: %s on %s" % [word, way_in.record])
		holder.free()

func hill_is_hump() -> void:
	var seats: Dictionary = {"hill": ["1:north"]}
	for got: Array in [[CaveMouth.laid_value("outcrop", seats, "1:north"), "hump"], [CaveMouth.laid_value("rock_face", seats, "1:north"), "hump"],
			[CaveMouth.laid_value("outcrop", seats, "1:east"), "outcrop"], [CaveMouth.laid_value("hole", seats, "1:north"), "hole"],
			[CaveMouth.laid_value("outcrop", null, "1:north"), "outcrop"]]:
		if str(got[0]) != str(got[1]):
			print("FAIL cave mouths: a hill mouth's value %s, %s wanted" % [got[0], got[1]])
			failed = true

func tones_muted() -> void:
	var models: Array[String] = [""]
	var doc: Variant = JsonFile.cached(MouthFrame.MOUTH_FRAMES)
	for row: Variant in ((doc as Dictionary).get("frames", []) as Array) if doc is Dictionary else []:
		models.append(str((row as Dictionary).get("id", "")))
	var loud: Array[String] = []
	for family: String in ["", "rock", "clay", "sandstone", "bank", "chalk", "ice", "unknown"]:
		for model: String in models:
			for rocky: bool in [true, false]:
				var tone: Color = MouthFrame.tone_of({"family": family, "model": model}, rocky, null, null)
				if tone.s > MouthFrame.MUTED_MOST + 0.005:
					loud.append("%s/%s/%s %s" % [family, model, rocky, tone.to_html(false)])
	check(loud.is_empty(), "every cave mouth's tone is muted rock, never a face's ochre: %s" % [loud.slice(0, 6)])
	var rocks: Array[String] = ["#b5652e", "#a0522d"]
	var regions: Variant = JsonFile.cached("res://data/overlays/regions.json")
	for kind: String in ["regions", "areas"]:
		var entries: Dictionary = (regions as Dictionary).get(kind, {}) if regions is Dictionary else {}
		for entry: Variant in entries.values():
			if entry is Dictionary and ((entry as Dictionary).get("land", {}) as Dictionary).has("rock"):
				rocks.append(str((entry as Dictionary)["land"]["rock"]))
	for rock: String in rocks:
		var made: Color = MouthFrame.muted(Color.html(rock))
		check(made.s <= MouthFrame.MUTED_MOST + 0.005 and absf(made.get_luminance() - Color.html(rock).get_luminance()) < 0.05,
			"a region's rock %s is drawn muted at its own brightness: %s" % [rock, made.to_html(false)])

const ALONG_SIDE_MOST: float = 0.5

func mouths_keep_their_side() -> void:
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	if not laid.error.is_empty():
		return
	var layout: MapLayout = laid.catalogue.layout
	var holder := Node3D.new()
	root.add_child(holder)
	var sided: int = 0
	var moved: int = 0
	var aside: Array[String] = []
	for id: StringName in SpaceRead.space_ids(layout):
		if str(layout.space(id).get("display", "")) != "portal":
			continue
		var front := LocalSpaceRoot.new()
		holder.add_child(front)
		front.configure(laid.catalogue, laid.overlay, id, null, Vector3i.ZERO)
		var icon: PortalIcon = front.icon
		if icon != null and icon.kind in ModelFooting.MOUTHS and icon.has_meta(ModelFooting.AT_SIDE):
			sided += 1
			if icon.has_meta("off_water"):
				moved += 1
				var off: float = off_the_way(layout, laid.catalogue, front)
				if absf(off) > ALONG_SIDE_MOST:
					var way: Dictionary = EntranceModels.way_of(laid.catalogue, front.record, icon.way_in())
					aside.append("%s:%s %.1f" % [way.get("room"), way.get("dir"), off])
		front.free()
	holder.free()
	print("Mouths at their side: %d, moved off water: %d, along the side: %d" % [sided, moved, aside.size()])
	check(sided > 0 and aside.is_empty(), "A cave's mouth moved off water stays in line with its way: %s" % [aside])

func off_the_way(layout: MapLayout, catalogue: MapCatalogue, front: LocalSpaceRoot) -> float:
	var icon: PortalIcon = front.icon
	var way: Dictionary = EntranceModels.way_of(catalogue, front.record, icon.way_in())
	var room: String = str(way.get("room", ""))
	var side: int = CaveMouth.SIDES.find(str(way.get("dir", "")))
	var in_room: Transform3D = RectIndex.room_transform(layout, room, layout.frame_of(room), Vector3i.ZERO)
	var line: Vector3 = front.transform.affine_inverse() * (in_room * RectIndex.door_local(layout, room, side))
	var middle: float = (icon.transform * ModelFooting.bounds(icon)).get_center().x
	if icon.has_meta("mouth_front"):
		middle = (icon.transform * Vector3(float(icon.get_meta(CaveMouth.MIDDLE, 0.0)), 0.0, float(icon.get_meta("mouth_front")))).x
	return middle - line.x

func real_map() -> void:
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(MapSource.require())
	check(laid.error.is_empty(), "The map is laid out: " + laid.error)
	if not laid.error.is_empty():
		return
	var map: MapCatalogue = laid.catalogue
	var layout: MapLayout = map.layout
	var holder := Node3D.new()
	root.add_child(holder)
	var counts: Dictionary = {}
	var bad: Array[String] = []
	var raising: int = 0
	var knobs: int = 0
	var closed: bool = CaveMouth.FREE_FRAMES.any(func(f: String) -> bool:
		return not MouthFrame.row_of(f).is_empty() and ResourceLoader.exists(str(MouthFrame.row_of(f)["path"])))
	for id: StringName in SpaceRead.space_ids(layout):
		var record: Dictionary = layout.space(id)
		if str(record.get("display", "")) != "portal" or str(record.get("icon", "")) != "cave" or str(record.get("kind", "")) != "cave":
			continue
		var mouth: String = CaveMouth.mouth_of(map, record, {})
		counts[mouth] = int(counts.get(mouth, 0)) + 1
		var front := LocalSpaceRoot.new()
		holder.add_child(front)
		front.configure(map, laid.overlay, id, null, Vector3i.ZERO)
		var icon: PortalIcon = front.icon
		if icon != null and str(icon.get_meta(CaveMouth.LOOK, "")) in [CaveMouth.KNOB_LOOK, CaveMouth.BANK] and icon.has_meta(CaveMouth.KNOB):
			knobs += 1
			var why: String = free_standing(layout, front, icon, closed, layout.frame_of(str(EntranceModels.way_of(map, record, {}).get("room", ""))) != MapLayout.WORLD)
			if not why.is_empty():
				bad.append("%s knob: %s" % [id, why])
			continue
		if icon == null or str(icon.get_meta(CaveMouth.LOOK, "")) in [CaveMouth.FALLS, CaveMouth.NONE]:
			continue
		if str(icon.get_meta(CaveMouth.LOOK, "")) == CaveMouth.ABUTMENT:
			if labelled(icon, "Opening").is_empty():
				bad.append("%s under a bridge: no opening in the abutment" % id)
			continue
		var pits: int = labelled(icon, "Pit").size()
		var model: bool = icon.has_meta("entrance_look") or not str(icon.get_meta("model", "")).is_empty()
		if mouth == "hole":
			if pits != 1:
				bad.append("%s hole without its funnel" % id)
		elif pits > 0:
			bad.append("%s mouth '%s' has a funnel" % [id, mouth])
		elif mouth in CaveMouth.SEATED:
			raising += 1
			if icon.has_meta("entrance_look") and str(record.get("icon_by", "")) != "hand":
				bad.append("%s mouth '%s' has an entrance model on the baked land (the opening only)" % [id, mouth])
			elif not model and not icon.has_meta("inset") and labelled(icon, "Mouth").is_empty():
				bad.append("%s mouth '%s' has no opening" % [id, mouth])
	var open := PortalIcon.new()
	holder.add_child(open)
	check(MouthFrame.build(open, {"bare": [5.0, 2.4], "open": true}, Color(0.5, 0.5, 0.5)), "A bare opening is drawn")
	var panels: Array[MeshInstance3D] = labelled(open, "Mouth")
	check(panels.size() == 1, "A bare opening has its dark: %d" % panels.size())
	if panels.size() == 1:
		var panel: AABB = panels[0].transform * panels[0].mesh.get_aabb()
		check(panel.position.y <= -MouthFrame.DARK_UNDER + 0.01 and panel.end.y <= 2.4 + 0.05,
			"A bare opening's dark stands from under its floor to its opening's top: %s" % [panel])
	open.free()
	var free: Dictionary = CaveMouth.knob_frame(0, true)
	if not MouthFrame.row_of(CaveMouth.FREE_FRAMES[0]).is_empty() and ResourceLoader.exists(str(MouthFrame.row_of(CaveMouth.FREE_FRAMES[0])["path"])):
		check(str(free.get("model", "")) in CaveMouth.FREE_FRAMES, "A room with no land round it takes the free-standing rock: %s" % [free])
		check(absf(float((free["scale"] as Array)[0]) - 1.0) < 0.05, "The free-standing rock stands at its own size: %s" % [free])
		var stood := PortalIcon.new()
		holder.add_child(stood)
		check(MouthFrame.build(stood, free, Color(0.5, 0.5, 0.5)), "The free-standing rock is drawn")
		check(labelled(stood, "Mouth").is_empty(), "The free-standing rock has no dark panel (its hollow is black)")
		stood.free()
	waterline(map, laid.overlay, holder)
	bank_ways_carry_their_arrow(map, laid.overlay, holder)
	every_cave_way_draws_a_mouth(map, laid.overlay, holder)
	secret_cave_ways_hide_until_found(map)
	ways_out_of_rooms_under_water(map, laid.overlay, holder)
	print("Cave fronts by baked mouth: %s; knobs standing free: %d" % [counts, knobs])
	check(raising > 0, "The map has cave fronts whose mouth the bake raised")
	check(bad.is_empty(), "Each cave front follows its baked mouth: %s" % [bad.slice(0, 12)])
	holder.free()

func free_standing(layout: MapLayout, front: LocalSpaceRoot, icon: PortalIcon, closed: bool, drawn_place: bool) -> String:
	var model: String = str(icon.get_meta("frame_model", ""))
	if closed and not model in CaveMouth.FREE_FRAMES:
		return "a frame made to be set into rock stands free (%s)" % (model if not model.is_empty() else "the heap of rocks")
	if not labelled(icon, "Mouth").is_empty():
		return "a dark panel in a free-standing rock"
	if icon.has_meta(CaveMouth.WATER) or not layout.has_land() or drawn_place or layout.terrain_of(front.outside_room()) == "UNDERWATER":
		return ""
	var box: AABB = ModelFooting.bounds(icon)
	var at: Vector3 = (front.transform * icon.transform) * Vector3(box.get_center().x, 0.0, box.position.z + 0.6)
	var ground: float = layout.ground.at(at.x, at.z)
	var sill: float = (front.transform * icon.transform).origin.y
	if sill > ground + 0.1 or sill < ground - ModelFooting.KNOB_SINK - ModelFooting.FOOT_LEAST - 0.1:
		return "its sill %.2f off the land %.2f at its front" % [sill, ground]
	return ""

static func buried(layout: MapLayout, front: LocalSpaceRoot, icon: PortalIcon) -> bool:
	var opening: Vector2 = icon.get_meta(MouthFrame.FRAME_OPENING)
	var placed: Transform3D = front.transform * icon.transform
	var face: float = ModelFooting.bounds(icon).position.z
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.name).begins_with("Opening"):
			face = (piece.transform * piece.mesh.get_aabb()).position.z
	var sill: float = TypedRead.num_of(icon.get_meta(BankMouth.SILL, 0.0))
	for across: float in [-0.35, 0.0, 0.35]:
		var at: Vector3 = placed * Vector3(across * opening.x, 0.0, face - 0.3)
		if layout.ground.at(at.x, at.z) > (placed * Vector3(0.0, sill + opening.y * 0.25, 0.0)).y:
			return true
	return false

const WATERLINE_NEAR: float = 0.35
const LEDGE_DRY: float = 0.1

static func cave_way(map: MapCatalogue, record: Dictionary, way: Dictionary) -> bool:
	if bool(way.get("front", false)):
		return str(CaveMouth.front_shown(map, record).get("icon", "")) == "cave"
	var layout: MapLayout = map.layout
	var room: String = str(way.get("room", ""))
	var space: String = str(way.get("space", record.get("id", "")))
	var portal: Dictionary = BakedEdges.portal_on(map, room, str(way.get("dir", "")), space)
	var piece: String = GemStand.way_piece(layout, portal, space, room)
	if piece == GemStand.FRONTED:
		return false
	var icon: String = "cave" if piece in CaveMouth.SET_IN_PIECES or way.has(BankMouth.SILL) else "hut"
	if piece == PortalIcon.WAYMARK:
		icon = PortalIcon.WAYMARK
	elif piece == "gate":
		icon = "gate"
	if str(way.get("by", "")) == "hand":
		icon = str(way.get("icon", ""))
	return icon == "cave"

func stair_border_on_slope() -> void:
	var map := MapCatalogue.new()
	room(map, "1", Vector3i.ZERO, "FIELD", {})
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	LandRead.take_land(map.layout, func(x: int, y: int) -> float: return 2.0 + 4.0 * float(x) - 3.0 * float(y))
	var holder := Node3D.new()
	root.add_child(holder)
	var made := LocalSpaceRoot.new()
	holder.add_child(made)
	made.catalogue = map
	made.record = {"icon": "stair", "id": "space:test", "stairwell": {"way": "down"}}
	made.entry = {}
	made.display = "portal"
	var icon := PortalIcon.new()
	made.add_child(icon)
	made.icon = icon
	var hole := Rect2(-1.0, -1.0, 2.0, 2.0)
	icon.build_stair_head({"way": "down", "size": Vector2(2.0, 2.0), "hole": hole}, {"tint": Color.WHITE}, "house")
	icon.position = Vector3(8.0, 0.0, -8.0)
	var borders: Array[MeshInstance3D] = []
	for piece: MeshInstance3D in icon.pieces:
		if str(piece.get_meta("label", "")) == "Border":
			borders.append(piece)
	check(borders.size() == 4, "The flat border has its four stone edges: %d" % borders.size())
	var before: Array[Rect2] = []
	for piece: MeshInstance3D in borders:
		before.append(border_xz(piece))
	ModelFooting.seat(made, Vector3i.ZERO, {})
	ModelFooting.knob_on_land(made, Vector3i.ZERO)
	check(float(icon.get_meta(Placement.DRAPED, 0.0)) > 0.5, "The sloping ground bends the border: %.2f" % float(icon.get_meta(Placement.DRAPED, 0.0)))
	var ground: GroundHeight = map.layout.ground
	var worst: float = 0.0
	var away: Array[String] = []
	for i: int in range(borders.size()):
		var piece: MeshInstance3D = borders[i]
		var after: Rect2 = border_xz(piece)
		if not after.is_equal_approx(before[i]):
			away.append("%s: %s -> %s" % [piece.name, before[i], after])
		if after.intersects(hole.grow(-0.001)) or not after.grow(0.001).intersects(hole):
			away.append("%s: %s off the opening %s" % [piece.name, after, hole])
		for surface: int in range(piece.mesh.get_surface_count()):
			for vertex: Vector3 in GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
				var at: Vector3 = icon.transform * piece.transform * vertex
				worst = maxf(worst, absf(at.y - ground.land_at_point(at.x, at.z)))
	check(away.is_empty(), "The border keeps its place around the opening: %s" % [away])
	check(worst <= 0.12, "Every border vertex follows the ground under it: %.3f" % worst)
	holder.free()

func border_xz(piece: MeshInstance3D) -> Rect2:
	var box := Rect2()
	var first: bool = true
	for surface: int in range(piece.mesh.get_surface_count()):
		for vertex: Vector3 in GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
			var at: Vector3 = piece.transform * vertex
			var flat := Vector2(at.x, at.z)
			if first:
				box = Rect2(flat, Vector2.ZERO)
				first = false
			else:
				box = box.expand(flat)
	return box

func waterline(map: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	var layout: MapLayout = map.layout
	var bad: Array[String] = []
	var seen: int = 0
	var falls: int = 0
	for id: String in map.room_table.ids():
		if not Vocab.has_terrain("open_water", layout.terrain_of(id)):
			continue
		for way: Dictionary in layout.portals_from(id):
			if str(way.get("look", "")) != "model":
				continue
			var record: Dictionary = layout.space(StringName(str(way["space"])))
			if not cave_way(map, record, way):
				continue
			var look: String = str(CaveMouth.look_of(map, record, way)["look"])
			if falls_side(overlay, id) == str(way["dir"]):
				falls += 1
				if look != CaveMouth.FALLS:
					bad.append("%s:%s: %s behind a waterfall" % [id, way["dir"], look])
				continue
			if look != CaveMouth.BANK or way.has(BankMouth.SILL):
				continue
			seen += 1
			var stood := LocalSpaceRoot.new()
			holder.add_child(stood)
			if bool(way["front"]):
				stood.configure(map, overlay, StringName(str(way["space"])), null, Vector3i.ZERO)
			else:
				stood.configure_portal(map, overlay, way, null, Vector3i.ZERO, layout.frame_of(id))
			var icon: PortalIcon = stood.icon
			var key: String = "%s:%s" % [id, way["dir"]]
			if icon == null or not icon.has_meta(CaveMouth.WATER) or not str(icon.get_meta("frame_model", "")) in CaveMouth.FREE_FRAMES:
				bad.append("%s: not the free rock (%s)" % [key, icon.get_meta("frame_model", "") if icon != null else "nothing drawn"])
			else:
				var water: float = ModelFooting.door_floor(stood, Vector3i.ZERO)
				var sill: float = (stood.transform * icon.transform).origin.y
				if not is_nan(water) and absf(sill - water) > WATERLINE_NEAR:
					bad.append("%s: the sill %.2f off the water %.2f" % [key, sill, water])
				if icon.pieces.any(func(piece: MeshInstance3D) -> bool: return Placement.is_foot(piece)):
					bad.append("%s: a foot of rock under the water" % key)
				var ledge_top: float = -INF
				for piece: MeshInstance3D in icon.pieces:
					if str(piece.get_meta("label", "")) == BankMouth.LEDGE and piece.mesh != null:
						ledge_top = maxf(ledge_top, (stood.transform * icon.transform * piece.transform * piece.mesh.get_aabb()).end.y)
				if not is_nan(water) and ledge_top < water + LEDGE_DRY:
					bad.append("%s: no ledge out of the water before the opening (top %.2f, water %.2f)" % [key, ledge_top, water])
			stood.free()
	print("Free rocks at the waterline: %d; ways behind a waterfall: %d" % [seen, falls])
	check(bad.is_empty(), "A way into a cave from open water is the free rock, its sill at the waterline: %s" % [bad.slice(0, 12)])

func bank_ways_carry_their_arrow(map: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	var layout: MapLayout = map.layout
	var bad: Array[String] = []
	var banks: int = 0
	for space: StringName in layout.frames.spaces.keys():
		var record: Dictionary = layout.space(space)
		var front: Dictionary = layout.front_way(space)
		if BankMouth.way_of(map, space, record, front).is_empty():
			continue
		banks += 1
		var stood := LocalSpaceRoot.new()
		holder.add_child(stood)
		stood.configure(map, overlay, space, null, Vector3i.ZERO)
		var marks: int = 0 if stood.icon == null else stood.icon.find_children(RoomExits.WAY_ARROW + "*", "Label3D", true, false).size()
		if marks != 1:
			bad.append("%s up %s: %d arrows on its bank mouth" % [front.get("room"), space, marks])
		stood.free()
	print("Ways up out of a river at their bank: %d" % banks)
	check(bad.is_empty(), "A way up out of a river carries its one arrow on its bank mouth, never in the stream (FIX.645): %s" % [bad])

func falls_side(overlay: MapOverlay, room: String) -> String:
	var entry: Variant = overlay.rooms().get(room)
	var fall: Variant = (entry as Dictionary).get("waterfall") if entry is Dictionary else null
	return str((fall as Dictionary).get("side", "")) if fall is Dictionary else ""

func every_cave_way_draws_a_mouth(map: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	var layout: MapLayout = map.layout
	var bad: Array[String] = []
	var looks: Dictionary = {}
	var under_land: Array[String] = []
	var knobs_seen: int = 0
	for id: String in map.room_table.ids():
		for way: Dictionary in layout.portals_from(id):
			if str(way.get("look", "")) != "model":
				continue
			var record: Dictionary = layout.space(StringName(str(way["space"])))
			if not cave_way(map, record, way):
				continue
			var key: String = "%s:%s" % [id, way["dir"]]
			var look: String = str(CaveMouth.look_of(map, record, way)["look"])
			looks[look] = int(looks.get(look, 0)) + 1
			if not look in CaveMouth.LOOKS:
				bad.append("%s: no look (%s)" % [key, look])
				continue
			if look == CaveMouth.NONE:
				if str(CaveMouth.look_of(map, record, way)["why"]).is_empty():
					bad.append("%s: none with no reason" % key)
				continue
			if look == CaveMouth.FALLS:
				var entry: Variant = overlay.rooms().get(id)
				var fall: Variant = (entry as Dictionary).get("waterfall") if entry is Dictionary else null
				if not fall is Dictionary or str((fall as Dictionary).get("behind", "")) != "opening":
					bad.append("%s: behind a waterfall with no opening behind it" % key)
				continue
			var stood := LocalSpaceRoot.new()
			holder.add_child(stood)
			if bool(way["front"]):
				stood.configure(map, overlay, StringName(str(way["space"])), null, Vector3i.ZERO)
			else:
				stood.configure_portal(map, overlay, way, null, Vector3i.ZERO, layout.frame_of(id))
			var icon: PortalIcon = stood.icon
			var hand: bool = str(record.get("outside", "")) == "none" or GemStand.fronts(layout, str(way["space"])) \
				or not str(record.get("model", "")).is_empty()
			if icon == null or icon.pieces.is_empty():
				if not hand and not (icon != null and icon.has_meta(PortalIcon.BARE_HEAD)):
					bad.append("%s: %s, nothing drawn" % [key, look])
			elif icon.kind == "cave" and icon.has_meta(CaveMouth.LOOK):
				var drawn: String = str(icon.get_meta(CaveMouth.LOOK))
				var marked: bool = (drawn == CaveMouth.HOLE and not labelled(icon, "Pit").is_empty()) \
					or (drawn == CaveMouth.KNOB_LOOK and icon.has_meta(CaveMouth.KNOB)) \
					or (drawn == CaveMouth.BANK and icon.has_meta(CaveMouth.WATER)) \
					or (drawn == CaveMouth.ABUTMENT and icon.has_meta(CaveMouth.WATER) and not labelled(icon, "Opening").is_empty()) \
					or (drawn == CaveMouth.INSET and (icon.has_meta("frame_model") or not labelled(icon, "Mouth").is_empty()))
				if drawn != look or not marked:
					bad.append("%s: %s decided, %s drawn (its mark %s)" % [key, look, drawn, marked])
				if icon.has_meta(CaveMouth.KNOB) and icon.has_meta(MouthFrame.FRAME_OPENING) and layout.has_land():
					knobs_seen += 1
					if buried(layout, stood, icon):
						under_land.append(key)
				if drawn == CaveMouth.ABUTMENT:
					var front: float = float(icon.get_meta("mouth_front", NAN))
					var face: float = BridgeFace.over(map, id, CaveMouth.abutment_size(map, id, str(way["dir"])))
					print("Way out in a bridge's end: %s, face %.2f in, drawn %.2f" % [key, face, front])
					if not absf(front - face) < 0.01:
						bad.append("%s: the opening stands %.2f in from the bank, its bridge's face %.2f" % [key, front, face])
			elif icon.has_meta(PortalIcon.ENTRANCE_META) and icon.get_meta("entrance_look", "") == "cave_door":
				var model: String = NatureKit.path_of(str(icon.get_meta(PortalIcon.ENTRANCE_META)))
				if look != CaveMouth.INSET or model.is_empty() or icon.model_path != model or labelled(icon, "Mouth").is_empty():
					bad.append("%s: the inset cave door needs its model and opening" % key)
			elif not hand:
				bad.append("%s: expected %s, got %s without a mouth decision" % [key, look, icon.kind])
			stood.free()
	print("Cave ways by mouth: %s" % [looks])
	print("Rock mouths with land over the lowest quarter of the opening: %d of %d: %s" % [under_land.size(), knobs_seen, under_land])
	check(not looks.is_empty() and bad.is_empty(), "Every cave way draws exactly the mouth look_of() gives it: %s" % [bad.slice(0, 12)])

const SUBMERGED_SEEN: float = 1.0
const SUBMERGED_BURIED: float = 0.2

func ways_out_of_rooms_under_water(map: MapCatalogue, overlay: MapOverlay, holder: Node3D) -> void:
	var layout: MapLayout = map.layout
	var bad: Array[String] = []
	var seen: int = 0
	for id: String in map.room_table.ids():
		if layout.terrain_of(id) != "UNDERWATER" or layout.frame_of(id) != MapLayout.WORLD:
			continue
		for way: Dictionary in layout.portals_from(id):
			if str(way.get("look", "")) != "model" or not str(way.get("dir", "")) in CaveMouth.SIDES:
				continue
			var stood := LocalSpaceRoot.new()
			holder.add_child(stood)
			if bool(way["front"]):
				stood.configure(map, overlay, StringName(str(way["space"])), null, Vector3i.ZERO)
			else:
				stood.configure_portal(map, overlay, way, null, Vector3i.ZERO, layout.frame_of(id))
			var icon: PortalIcon = stood.icon
			if ModelFooting.applies(stood) and LocalSpaceRoot.vertical_of(stood.entry).is_empty():
				seen += 1
				var key: String = "%s:%s" % [id, way["dir"]]
				var water: float = ModelFooting.door_floor(stood, Vector3i.ZERO)
				var placed: Transform3D = stood.transform * icon.transform
				var box: AABB = placed * ModelFooting.bounds(icon)
				var sill: float = placed.origin.y
				var surface: float = water if water - sill >= ModelFooting.SUBMERGED_DEPTH_LEAST else water + MapTerrain.WATER_OVER
				if box.end.y > surface:
					bad.append("%s: its top %.2f stands over the water %.2f" % [key, box.end.y, surface])
				var front: Vector3 = placed * Vector3(ModelFooting.bounds(icon).get_center().x, 0.0, ModelFooting.bounds(icon).position.z)
				var before: float = layout.ground.at(front.x, front.z)
				if water - sill >= ModelFooting.SUBMERGED_DEPTH_LEAST and before > sill + SUBMERGED_BURIED:
					bad.append("%s: the bank %.2f stands before its opening (sill %.2f)" % [key, before, sill])
				if box.end.y - sill < SUBMERGED_SEEN:
					bad.append("%s: only %.2f of it stands over its sill" % [key, box.end.y - sill])
			stood.free()
	print("Ways out of rooms under water: %d" % seen)
	check(seen > 0 and bad.is_empty(), "A way out of a room under water stands on its bed, under the surface: %s" % [bad.slice(0, 12)])

func secret_cave_ways_hide_until_found(map: MapCatalogue) -> void:
	var rows: Dictionary = WayRecords.sides(map)
	var layout: MapLayout = map.layout
	var seen: int = 0
	var bad: Array[String] = []
	for key: String in rows:
		var row: Dictionary = rows[key]
		if str(row.get("drawer", "")) != WayObject.DRAWER:
			continue
		for f: String in ["a", "b"]:
			var face: Dictionary = (row.get("faces", {}) as Dictionary).get(f, {})
			if not bool(face.get("secret", false)) or not face.get("cover") is Dictionary:
				continue
			var into: bool = false
			for way: Dictionary in layout.portals_from(str(face.get("room", ""))):
				if str(way.get("dir", "")) == str(face.get("dir", "")) and cave_way(map, layout.space(StringName(str(way["space"]))), way):
					into = true
			if not into:
				continue
			seen += 1
			var drawn: WayObject = WayObject.make(row, f)
			if bool(face.get("falls", false)):
				if WayObject.draws_face(row, f) or drawn != null:
					bad.append("%s %s: a way behind its waterfall is drawn" % [key, f])
				continue
			if drawn == null:
				bad.append("%s %s: no WayObject" % [key, f])
				continue
			root.add_child(drawn)
			drawn.draw_state(false, false)
			var covered: bool = drawn.find_child(WayObject.COVER_NODE, true, false) != null
			drawn.draw_state(false, true)
			var gone: bool = drawn.find_child(WayObject.COVER_NODE, true, false) == null
			drawn.draw_state(true, true)
			var empty: bool = WayFixture.swung_open(drawn)
			if not (covered and gone and empty):
				bad.append("%s %s: covered until found %s, gone once found %s, nothing open %s" % [key, f, covered, gone, empty])
			drawn.free()
	print("Secret cave ways: %d" % seen)
	check(bad.is_empty(), "A secret cave way shows its cover until found, then never: %s" % [bad.slice(0, 12)])
