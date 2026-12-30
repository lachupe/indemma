# tier: fast
extends "res://tests/test_support.gd"

# The arched deck of a bridge whose banks cannot rise, and a natural bridge of rock (BridgeArch, BridgeAbutment; the user,
# 2026-10-07 and MAPEDIT.26). Their geometry only: the profile is 0 and level at both ends and 1 and level at the middle,
# with no step; a plank bridge and a stone one bent by it keep their pieces and materials, stand at their own height at
# both ends and the rise higher at the middle, with every long piece curved; the record a view carries gives the walk
# the same height; the natural bridge is turf over rock with legs that wander off the cell's line.
#
# This was the second half of deck_level_smoke.gd, whose first half checked the layout's own settle_surface() on made-up
# land (the deck at its banks, the river's trough, the bridge cleared of it): since the height field's step 2b the bake
# does that (tools/world_bake.py settle_surface(), tests/test_bake_rules.py's check_settle), and the layout reads its floors from
# GroundHeight. Where a bridge arches is the bake's `fixed` floor against its river's (heights.json `fixed` arch, GroundHeight.deck_arch()).
#
#   ./run.sh --headless --script tests/bridge_arch_smoke.gd

class LateReader extends KitLoad.Reader:
	var done := false

	func ask(_resolved: String) -> bool:
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func run() -> void:
	late_leaves()
	arch_checks()
	imported_profile()
	white_bridge()
	garden_span()
	high_span()
	open_marble_span()
	side_ways()
	natural_checks()
	print("Bridge arch smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func natural_checks() -> void:
	var deck := RoomObjectView.new()
	root.add_child(deck)
	deck.build("bridge", "natural")
	var boxes: int = 0
	var rock: int = 0
	var points := PackedVector3Array()
	for found: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		if piece.mesh is BoxMesh:
			boxes += 1
		var material := piece.material_override as ShaderMaterial
		if material != null and material.shader == Palette.ROCK_SHADER:
			rock += 1
		if piece.mesh is ArrayMesh:
			for surface: int in range(piece.mesh.get_surface_count()):
				points.append_array(piece.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX])
	check(boxes == 0 and rock == 2 and not points.is_empty(),
		"A natural bridge is one mass of the land's rock, no paving or parapet: %d boxes, %d rock pieces" % [boxes, rock])
	turfed_checks()
	var top: float = -INF
	var crown: float = INF
	var haunch: float = INF
	var waist := Vector2(INF, -INF)
	for point: Vector3 in points:
		top = maxf(top, point.y)
		if absf(point.x) < 1.0:
			crown = minf(crown, point.y)
			waist = Vector2(minf(waist.x, absf(point.z)), maxf(waist.y, absf(point.z)))
		if absf(point.x) > ObjectBridges.DECK_LENGTH / 2.0 - 1.0 and absf(point.x) < ObjectBridges.DECK_LENGTH / 2.0:
			haunch = minf(haunch, point.y)
	check(top < 0.1 and top > -0.1, "Its turf is the floor's level: top %.2f" % top)
	check(crown < -1.4 and crown > -3.4 and haunch < crown - 0.8, "A slab: %.2f deep at the crown, %.2f at its ends" % [crown, haunch])
	var widths := PackedFloat32Array()
	for x: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		var reach: float = 0.0
		for point: Vector3 in points:
			if absf(point.x - x) < 0.3 and point.y > -0.3:
				reach = maxf(reach, point.z)
		widths.append(reach)
	var narrowest: float = INF
	var widest: float = 0.0
	for width: float in widths:
		narrowest = minf(narrowest, width)
		widest = maxf(widest, width)
	check(narrowest >= WayShape.deck_width() / 2.0 and widest - narrowest > 0.3,
		"Its top is as wide as the deck at least, and its sides wander: %s" % widths)
	var edges: Dictionary = {}
	for k: int in range(0, points.size() - 2, 3):
		for e: int in range(3):
			var a: Vector3 = points[k + e].snappedf(0.001)
			var b: Vector3 = points[k + (e + 1) % 3].snappedf(0.001)
			if a == b:
				continue
			var key: String = str([a, b]) if str(a) < str(b) else str([b, a])
			edges[key] = int(edges.get(key, 0)) + 1
	var open: int = 0
	for key: String in edges:
		if int(edges[key]) != 2:
			open += 1
	check(not edges.is_empty() and open == 0, "and it is closed all round, nothing to see through: %d of %d edges open" % [open, edges.size()])
	var end_x: float = 0.0
	var end_top: float = -INF
	for point: Vector3 in points:
		end_x = maxf(end_x, absf(point.x))
	for point: Vector3 in points:
		if absf(point.x) > end_x - 0.01:
			end_top = maxf(end_top, point.y)
	var step: float = TypedRead.num(TypedRead.dict(TypedRead.dict_of(JsonFile.read("res://data/world/bake.json")), "heights"), "step_max")
	check(step > 0.0 and end_x > ObjectBridges.DECK_LENGTH / 2.0 + 1.0 and end_top < -step,
		"Its ends run %.2f past the deck's into the banks, their top %.2f under its level: lower than a bank may lie (%.2f)" % [end_x - ObjectBridges.DECK_LENGTH / 2.0, end_top, step])
	deck.free()
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tops := PackedFloat32Array()
	for k: int in range(29):
		tops.append(-BridgeAbutment.UNDER_DECK)
	BridgeAbutment.add_leg(tool, 1, tops, -6.0)
	var legs: PackedVector3Array = tool.commit().surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var edge: float = -Grid.SIZE * 0.5
	var foot := Vector2(INF, -INF)
	var high := Vector2(INF, -INF)
	var on_line: int = 0
	var middle: int = 0
	for point: Vector3 in legs:
		var inward: float = point.z - edge
		if absf(point.x) < BridgeAbutment.reach() * 0.6:
			middle += 1
			if inward < 0.3:
				on_line += 1
			if point.y < -5.9:
				foot = Vector2(minf(foot.x, inward), maxf(foot.y, inward))
			elif point.y > -1.0 and inward > 0.01:
				high = Vector2(minf(high.x, inward), maxf(high.y, inward))
	check(on_line * 5 < middle, "The legs stand off the cell's line: %d of %d points within 0.3 of it" % [on_line, middle])
	check(foot.y - foot.x > 0.5 and foot.x > 0.3, "Their foot wanders over the floor, off the line: %.2f to %.2f in" % [foot.x, foot.y])
	check(high.y > foot.y, "and they lean in as they rise, under the haunch: %.2f in at the top, %.2f at the foot" % [high.y, foot.y])

func turfed_checks() -> void:
	var deck := RoomObjectView.new()
	root.add_child(deck)
	deck.build("bridge", "natural_turf")
	var shaders: Array[Shader] = []
	for found: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var material := (found as MeshInstance3D).material_override as ShaderMaterial
		if material != null:
			shaders.append(material.shader)
	check(shaders.count(Palette.SHADER) == 1 and shaders.count(Palette.ROCK_SHADER) == 1,
		"A turfed natural bridge is turf over the land's rock: %s" % [shaders])
	deck.free()

## The arched deck (BridgeArch): the profile, the bent prop and the walked record.
func arch_checks() -> void:
	check(is_zero_approx(DrawnGround.deck_profile(0.0)) and is_zero_approx(DrawnGround.deck_profile(1.0)) and is_equal_approx(DrawnGround.deck_profile(0.5), 1.0)
		and is_zero_approx(DrawnGround.deck_profile(-0.2)) and is_zero_approx(DrawnGround.deck_profile(1.3)),
		"The arch is 0 at its ends and past them and 1 at its middle")
	check(absf(BridgeArch.slope(0.0)) < 0.001 and absf(BridgeArch.slope(1.0)) < 0.001 and absf(BridgeArch.slope(0.5)) < 0.001,
		"level at both ends (no kink where the road meets it) and at the crown")
	var steepest: float = 0.0
	var previous: float = 0.0
	var rising: bool = true
	for n: int in range(1, 201):
		var t: float = float(n) / 200.0
		var here: float = DrawnGround.deck_profile(t)
		steepest = maxf(steepest, absf(here - previous) * 200.0)
		rising = rising and ((here >= previous - 0.000001) if t <= 0.5 else (here <= previous + 0.000001))
		check(absf((here - previous) * 200.0 - BridgeArch.slope(t - 0.0025)) < 0.01 or n % 20 != 0, "slope() is the profile's slope at %.2f" % t)
		previous = here
	check(rising and steepest <= PI + 0.01, "It rises to the middle and falls from it with no step: steepest %.3f of the rise per length" % steepest)
	const RISE: float = 3.5
	var length: float = ObjectBridges.DECK_LENGTH
	for look: String in ["", "stone", "rope", "covered"]:
		var level := RoomObjectView.new()
		root.add_child(level)
		level.build("bridge", look)
		var bent := RoomObjectView.new()
		root.add_child(bent)
		bent.build("bridge", look)
		BridgeArch.bend(bent, RISE)
		var before: Array[Node] = level.find_children("*", "MeshInstance3D", true, false)
		var after: Array[Node] = bent.find_children("*", "MeshInstance3D", true, false)
		check(before.size() == after.size() and not after.is_empty(), "A bent '%s' bridge keeps its %d pieces: %d" % [look, before.size(), after.size()])
		var worst: float = 0.0
		var straight: float = 0.0
		var materials: bool = true
		var ends := Vector2(-INF, -INF)
		var crown: float = -INF
		var flat_top: float = -INF
		for k: int in range(mini(before.size(), after.size())):
			var was := before[k] as MeshInstance3D
			var now := after[k] as MeshInstance3D
			materials = materials and now.material_override == was.material_override and now.transform.is_equal_approx(was.transform)
			var frame: Transform3D = BridgeArch.within(now, bent)
			var roofed: bool = now.get_parent().name == ObjectBridges.COVER_NODE
			var reach: AABB = BridgeArch.within(was, level) * was.mesh.get_aabb()
			var floor_piece: bool = not roofed and reach.size.z >= WayShape.deck_width() * 0.8 and reach.end.y <= 0.01
			for surface: int in range(now.mesh.get_surface_count()):
				var vertices: PackedVector3Array = now.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				var low_x: float = INF
				var high_x: float = -INF
				for vertex: Vector3 in vertices:
					var at: Vector3 = frame * vertex
					low_x = minf(low_x, at.x)
					high_x = maxf(high_x, at.x)
					if floor_piece and absf(at.x) > length * 0.5 - 0.3:
						if at.x < 0.0: ends.x = maxf(ends.x, at.y)
						else: ends.y = maxf(ends.y, at.y)
					if floor_piece and absf(at.x) < 0.3:
						crown = maxf(crown, at.y)
				var box: AABB = (BridgeArch.within(was, level) * was.mesh.get_aabb())
				for vertex: Vector3 in vertices:
					var at: Vector3 = frame * vertex
					var lifted: float = at.y - RISE * DrawnGround.deck_profile(at.x / length + 0.5)
					worst = maxf(worst, maxf(box.position.y - lifted, lifted - box.end.y))
				if high_x - low_x > 1.0:
					var xs: Array[float] = []
					for vertex: Vector3 in vertices:
						xs.append(snappedf((frame * vertex).x, 0.001))
					xs.sort()
					for i: int in range(1, xs.size()):
						straight = maxf(straight, xs[i] - xs[i - 1])
			if floor_piece:
				flat_top = maxf(flat_top, reach.end.y)
		check(materials, "its pieces keep their places and materials ('%s')" % look)
		check(worst < 0.002, "every vertex is its level piece's, lifted by the arch there ('%s'): %.4f off" % [look, worst])
		check(straight <= BridgeArch.SEGMENT + 0.001, "its long pieces are cut to curve ('%s'): %.2f straight at the most" % [look, straight])
		check(absf(crown - flat_top - RISE) < 0.02, "the middle stands the rise higher ('%s'): %.2f over the level deck's %.2f" % [look, crown, flat_top])
		check(absf(ends.x - flat_top) < 0.05 and absf(ends.y - flat_top) < 0.05, "and the ends where they were ('%s'): %s against %.2f" % [look, ends, flat_top])
		level.free()
		bent.free()
	var record: Dictionary = {"rise": RISE, "origin": Vector3.ZERO, "along": Vector3.RIGHT, "length": length}
	var deck := Node3D.new()
	root.add_child(deck)
	deck.set_meta(DrawnGround.DECK_ARCH, record)
	check(is_equal_approx(DrawnGround.deck_lift(deck, Vector3.ZERO), RISE) and is_zero_approx(DrawnGround.deck_lift(deck, Vector3(8.0, 0.0, 0.0)))
		and is_zero_approx(DrawnGround.deck_lift(deck, Vector3(-9.0, 0.0, 3.0))) and is_equal_approx(DrawnGround.deck_lift(deck, Vector3(0.0, 2.0, 5.0)), RISE)
		and is_equal_approx(DrawnGround.deck_lift(deck, Vector3(4.0, 0.0, 0.0)), RISE * 0.5),
		"The walked height is the arch's: %.2f at the middle, %.2f a quarter along" % [DrawnGround.deck_lift(deck, Vector3.ZERO), DrawnGround.deck_lift(deck, Vector3(4.0, 0.0, 0.0))])
	record["along"] = Vector3.BACK
	check(is_equal_approx(DrawnGround.deck_lift(deck, Vector3(4.0, 0.0, 0.0)), RISE) and is_equal_approx(DrawnGround.deck_lift(deck, Vector3(0.0, 0.0, -4.0)), RISE * 0.5),
		"and along a deck that runs the other way")
	deck.free()
	var view := MapRoomView.new()
	root.add_child(view)
	view.position = Vector3(100.0, 7.0, -40.0)
	view.set_meta(DrawnGround.DECK_ARCH, {"rise": RISE, "origin": Vector3.ZERO, "along": Vector3.RIGHT, "length": length})
	check(is_equal_approx(DrawnGround.deck_lift(view, Vector3(100.0, 9.0, -38.0)), RISE) and is_zero_approx(DrawnGround.deck_lift(view, Vector3(108.5, 7.0, -40.0)))
		and is_zero_approx(DrawnGround.deck_lift(root.get_child(0) as Node3D, Vector3.ZERO) if root.get_child(0) is Node3D else 0.0),
		"A view with the record lifts the deck over it; one without lifts nothing")
	view.free()

func imported_profile() -> void:
	# Two long slopes, no vertices on the centreline. A vertex search
	# cannot distinguish the walking surface from the parapet.
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var a := Vector3(8 * side, 1, -2)
		var b := Vector3(8 * side, 1, 2)
		var c := Vector3(0, 3, 2)
		var d := Vector3(0, 3, -2)
		for point: Vector3 in [a, b, c, a, c, d]:
			tool.add_vertex(point)
	var profile := BridgeModel.road_profile(GpuReadback.made(tool))
	check(profile.size() == BridgeModel.INTERVALS + 1, "The roadway is sampled through faces between vertices")
	if profile.is_empty():
		return
	check(is_equal_approx(profile[0], profile[-1]) and is_equal_approx(profile[BridgeModel.INTERVALS >> 1], 3.0),
			"Both banks and the crown are measured")
	var deck := Node3D.new()
	root.add_child(deck)
	deck.set_meta(DrawnGround.DECK_ARCH, {"origin":Vector3.ZERO, "along":Vector3.FORWARD, "length":16.0,
			"profile":PackedFloat32Array([0.0, 1.5, 0.0])})
	check(is_equal_approx(DrawnGround.deck_lift(deck, Vector3(0, 0, -4)), 0.75), "Walk follows the sampled road")
	check(is_zero_approx(DrawnGround.deck_lift(deck, Vector3(0, 0, 8))), "The measured deck meets the bank")
	deck.free()

func white_bridge() -> void:
	var key := "mume:5066816"
	check(bool(PropLooks.bridge_fit(key).get(BridgeModel.FIT_ARCH, false)), "The Graceful Bridge rises between its banks")

	var piece: String = PropLooks.bridge_model(key)
	check(piece == "lorien_stone_bridge", "The Graceful Bridge is the city's white bridge: %s" % piece)
	if NatureMeshes.mesh(piece) == null:
		return
	var deck: Node3D = BridgeModel.make(piece, 1.0, 0.0, true)
	check(deck.has_meta(BridgeModel.PROFILE), "Its roadway is measured")
	if deck.has_meta(BridgeModel.PROFILE):
		var profile: PackedFloat32Array = deck.get_meta(BridgeModel.PROFILE)
		check(absf(profile[0]) < 0.03 and absf(profile[-1]) < 0.03 and profile[BridgeModel.INTERVALS >> 1] > 0.8, "Both ends rest on the banks, the crown stands over them: %s" % str(profile))
	deck.free()

func late_leaves() -> void:
	var was: KitLoad.Reader = KitLoad.reader
	var reader := LateReader.new()
	KitLoad.reader = reader
	KitLoad.mode = KitLoad.Mode.PLAY
	var deck := BridgeModel.make(BridgeModel.GARDEN)
	var gone := BridgeModel.make(BridgeModel.GARDEN)
	check(deck.get_node_or_null("Leaves") == null, "The leaf model is still on its way when the bridge is built")
	gone.free()
	reader.done = true
	KitLoad.settle()
	check(deck.find_children("Leaves*", "MeshInstance3D", true, false).size() == 1, "The hedges get their leaves once the late model is in")
	hedges_joined(deck)
	deck.free()
	KitLoad.close()
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was

func garden_span() -> void:
	var deck := BridgeModel.make(BridgeModel.GARDEN)
	var pieces := drawn_pieces(deck)
	for i: int in 33:
		var t := (i + 0.25) / 33.0
		var point := Vector3(lerpf(-16.0 / 3.0, 4.0, t), 0.0, 0.0)
		check(is_zero_approx(drawn_top(pieces, point)), "The turn to the stair carries the full walk at %s" % point)
		point = Vector3(-16.0 / 3.0, 0.0, lerpf(-4.0, 0.0, t))
		check(is_zero_approx(drawn_top(pieces, point)), "West entry joins the bend at %s" % point)
	for side: float in [-1.0, 1.0]:
		check(drawn_top(pieces, Vector3(0, 0, 1.8 * side)) > 1.0, "Both hedges follow the deck")
		check(drawn_top(pieces, Vector3(3.9, 0, 2.6 * side)) > 1.0, "The hedges widen around the landing")
	hedges_joined(deck)
	check(drawn_triangles(deck) <= 11400, "The planting stays within the bridge's triangles: %d" % drawn_triangles(deck))
	deck.free()
	var key := "mume:1211593"
	var arch := bool(PropLooks.bridge_fit(key).get(BridgeModel.FIT_ARCH, false))
	check(arch, "The High, White Bridge rests on both stair thresholds")
	var piece := PropLooks.bridge_model(key)
	if NatureMeshes.mesh(piece) == null:
		return
	var props := Node3D.new()
	var model := BridgeModel.make(piece, 1.0, 0.0, arch)
	props.add_child(model)
	check(model.has_meta(BridgeModel.PROFILE), "The carved road supplies a walking profile")
	if model.has_meta(BridgeModel.PROFILE):
		model.scale = Vector3.ONE * 0.43
		var profile := BridgeArch.drawn_profile(model, 0.43)
		var full: PackedFloat32Array = model.get_meta(BridgeModel.PROFILE)
		check(absf(profile[0]) < 0.03 and absf(profile[-1]) < 0.03, "Both stair thresholds meet the tips")
		var crest := BridgeModel.INTERVALS >> 1
		check(profile[crest] > 0.8 and is_equal_approx(profile[crest], full[crest] * 0.43), "Feet follow the scaled crown")
		var harp := Node3D.new()
		harp.set_meta(MapProps.ANCHOR_META, "floor")
		props.add_child(harp)
		BridgeArch.seat_floor_items(props, model, profile)
		check(is_equal_approx(harp.position.y, profile[crest] - 0.43 * BridgeModel.SINK), "Floor ornaments rest on the measured deck")
	props.free()

func high_span() -> void:
	var slot := {}
	var look := PropLooks.catalogue_look("mume:1529262", "stone", slot)
	check(look == BridgeModel.LOOK + BridgeModel.HIGH and BridgeModel.stands(look, slot), "Tharbad selects the built high span")
	var span := BridgeModel.make(BridgeModel.HIGH, 1.0, 0.0, true, 6.1)
	var road := span.get_node(BridgeModel.HighBridge.ROAD_NODE) as MeshInstance3D
	var feet := span.get_node(BridgeAbutment.NODE_NAME) as MeshInstance3D
	var profile: PackedFloat32Array = span.get_meta(BridgeModel.PROFILE)
	check(feet.mesh.get_aabb().position.y < -6.1, "The abutments reach below the river bed")
	check(profile[16] > 2.8 and is_zero_approx(profile[0]) and is_zero_approx(profile[-1]), "High crown with street-level ends")
	WallFade.fade_all(span, true)
	check(not feet.has_meta(PieceSurfaces.DECK) and road.has_meta(PieceSurfaces.DECK), "Only the span over the swimmer fades")
	WallFade.fade_all(span, false)
	var surface := GpuReadback.triangles(road.mesh)
	var landing := GpuReadback.triangles(feet.mesh)
	for i: int in range(-18, 19):
		for z: float in [-2.4, 0.0, 2.4]:
			var point := Vector3(i * 0.5, 0, z)
			var hit := (landing if absi(i) > 12 else surface).intersect_segment(point + Vector3.UP*4, point + Vector3.DOWN)
			check(not hit.is_empty(), "Road reaches into both streets at %s" % point)
			if not hit.is_empty():
				var at: Vector3 = hit["position"]
				check(absf(at.y - profile[clampi(i+16, 0, 32)]) < 0.02, "Road meets walk at %s" % point)
	var room := MapRoomView.new()
	var props := Node3D.new()
	props.name = "Props"
	var bridge := Node3D.new()
	bridge.name = "bridge"
	root.add_child(room)
	room.add_child(props)
	props.add_child(bridge)
	bridge.add_child(span)
	check(WindowRoofs.shells_of(room).is_empty(), "A high bridge with deep piers is never cut open as a building")
	room.free()

func open_marble_span() -> void:
	var slot := {}
	var look := PropLooks.catalogue_look("mume:3036400", "marble", slot)
	check(look == BridgeModel.LOOK + BridgeModel.OPEN_MARBLE and BridgeModel.stands(look, slot), "The bare, pale arch has a fitted span")
	var holder := Node3D.new()
	var span := BridgeModel.stand(look, holder, 0, {"bed_drop": 6.1})
	holder.add_child(span)
	var profile: PackedFloat32Array = span.get_meta(BridgeModel.PROFILE)
	var width := TypedRead.num_of(holder.get_meta(ObjectBridges.WIDTH_META))
	var road := span.get_node(BridgeModel.HighBridge.ROAD_NODE) as MeshInstance3D
	var feet := span.get_node(BridgeAbutment.NODE_NAME) as MeshInstance3D
	var tint := Color.BLACK
	if road.material_override is ShaderMaterial:
		var scanned: Color = (road.material_override as ShaderMaterial).get_shader_parameter("tint")
		tint = scanned
	elif road.material_override is StandardMaterial3D:
		tint = (road.material_override as StandardMaterial3D).albedo_color
	check(minf(tint.r, minf(tint.g, tint.b)) > 0.7, "The walk is pale stone")
	check(width > 0.0 and is_zero_approx(profile[0]) and is_zero_approx(profile[-1]), "The open span meets both banks")
	check(feet.mesh.get_aabb().position.y < -6.1, "The landings reach the river bed")
	for i: int in range(profile.size() >> 1):
		check(profile[i] < profile[i + 1] and is_equal_approx(profile[i], profile[-1 - i]), "A single symmetric crown")
	var raised := 0.0
	var bottom := INF
	for child: Node in span.get_children():
		var part := child as MeshInstance3D
		for point: Vector3 in GpuReadback.faces(part.mesh):
			var walk := DrawnGround.road_lift(profile, point.x / ObjectBridges.DECK_LENGTH + 0.5)
			raised = maxf(raised, point.y - walk)
			if absf(point.x) <= ObjectBridges.MIDDLE_HALF:
				bottom = minf(bottom, point.y)
	check(raised < 0.001, "Neither kerb nor rail stands above the walk")
	check(bottom >= -ObjectBridges.MIDDLE_DEPTH, "The vault clears the water passage")
	var pieces := drawn_pieces(span)
	for i: int in range(-1, 2 * BridgeModel.INTERVALS + 2):
		var t := float(i) / (2 * BridgeModel.INTERVALS)
		var x := ObjectBridges.DECK_LENGTH * (t - 0.5)
		for z: float in [-width * 0.49, 0.0, width * 0.49]:
			var at := Vector3(x, 0, z)
			check(absf(drawn_top(pieces, at) - DrawnGround.road_lift(profile, t)) < 0.001, "Feet follow the visible deck at %s" % at)
	holder.free()

func side_ways() -> void:
	const PIECE: String = "br1219_stone_arch"
	var half: float = TypedRead.num(BridgeModel.walk_of(PIECE), "width") / 2.0
	var edge: float = ObjectBridges.DECK_LENGTH / 2.0
	for middles: PackedVector2Array in [PackedVector2Array([Vector2(0.0, 1.0)]),
			PackedVector2Array([Vector2(0.0, 1.0), Vector2(0.0, -1.0)]), PackedVector2Array([Vector2(3.5, -1.0)])] as Array[PackedVector2Array]:
		var openings: Array[Vector3] = []
		for middle: Vector2 in middles:
			openings.append(Vector3(middle.x - half, middle.x + half, middle.y * edge))
		var name: String = "An arched deck with ways aside at %s" % [middles]
		var map: MapCatalogue = made_up_catalogue({"1": {"terrain": "ROAD"}})
		map.layout = MapLayout.new(map)
		var room := MapRoomView.new()
		room.id = "1"
		root.add_child(room)
		room.position = Vector3(100.0, 7.0, -40.0)
		var props := Node3D.new()
		props.name = "Props"
		room.add_child(props)
		var holder := Node3D.new()
		holder.name = "bridge"
		holder.rotation.y = PI / 2.0
		props.add_child(holder)
		var deck: Node3D = BridgeModel.make(PIECE, 1.0, 0.0, true, 0.0, openings)
		carved_once(PIECE, openings, deck, name)
		holder.add_child(deck)
		BridgeArch.settle(room, map)
		var river := MapRoomView.new()
		root.add_child(river)
		river.position = Vector3(103.0, 1.0, -44.0)
		river.scale = Vector3(1.25, 1.0, 0.8)
		BridgeArch.link(room, river)
		var profile: PackedFloat32Array = deck.get_meta(BridgeModel.PROFILE, PackedFloat32Array())
		check(deck.get_child_count() == 1 + middles.size() and profile.size() == BridgeModel.INTERVALS + 1 and profile[16] > 1.0,
			"%s: has its arms and its arched road" % name)
		if profile.is_empty():
			room.free()
			river.free()
			continue
		var pieces: Array[Array] = drawn_pieces(deck)
		for middle: Vector2 in middles:
			var at_crown: bool = middle.x == 0.0
			built_like_the_deck(deck, middle, at_crown, name)
			var worst: float = -INF
			var where: String = ""
			var apart: float = 0.0
			var step: float = 0.0
			for across: float in ([-1.3, -0.75, -0.4, 0.02, 0.4, 0.75, 1.3] if at_crown else [-0.75, -0.4, 0.02, 0.4, 0.75]) as Array[float]:
				var x: float = middle.x + across
				var previous: float = DrawnGround.road_lift(profile, x / ObjectBridges.DECK_LENGTH + 0.5)
				for n: int in range(33):
					var out: float = lerpf(half - 0.4, edge - 0.05, n / 32.0)
					if not at_crown and absf(out - half + 0.03) < 0.05:
						continue
					var at := Vector3(x, 0.0, out * middle.y)
					var world: Vector3 = deck.global_transform * at
					var walked: float = DrawnGround.deck_lift(room, world)
					var allowed: float = 0.05
					if at_crown and out > edge * 0.8:
						var same := Vector3((out - half) / (edge - half) * edge, 0.0, -across * middle.y)
						allowed = maxf(allowed, absf(drawn_top(pieces, same) - DrawnGround.road_lift(profile, same.x / ObjectBridges.DECK_LENGTH + 0.5)) + 0.01)
					var off: float = drawn_top(pieces, at) - walked
					if absf(off) - allowed > worst:
						worst = absf(off) - allowed
						where = "%.3f at %.2f across, %.2f out" % [off, across, out]
					apart = maxf(apart, absf(DrawnGround.deck_lift(river, world) - walked))
					step = maxf(step, absf(walked - previous))
					previous = walked
				check(absf(previous) < (0.03 if at_crown else 0.01), "%s: the arm ends at the room's own level: %.3f" % [name, previous])
				if at_crown and absf(across) < 1.0:
					seam_is_level(pieces, Vector3(x, 0.0, half * middle.y), name)
			if at_crown:
				for corner: float in [-half, half] as Array[float]:
					corner_is_closed(pieces, Vector3(middle.x + corner, profile[16] - BridgeModel.SINK, half * middle.y), Vector3(signf(corner), 0.0, middle.y), name)
				var halfway := Vector3(middle.x, 0.0, (half + edge) * 0.5 * middle.y)
				check(absf(DrawnGround.deck_lift(room, deck.global_transform * halfway) - DrawnGround.road_lift(profile, 0.75)) < 0.001, "%s: the arm is walked on the model's own road" % name)
			check(worst <= 0.0, "%s: a figure stands on the road and the arm drawn, no parapet in the mouth: %s" % [name, where])
			check(step < 0.15, "%s: from the road out to the side there is no step: %.3f in a fifth of a metre" % [name, step])
			check(apart < 0.001, "%s: seen from the river's room it is as high: %.3f apart" % [name, apart])
		for x: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
			var walked: float = DrawnGround.deck_lift(room, deck.global_transform * Vector3(x, 0.0, half - 0.6))
			check(absf(walked - DrawnGround.road_lift(profile, x / ObjectBridges.DECK_LENGTH + 0.5)) < 0.001, "%s: the span keeps its road at %.0f" % [name, x])
		room.free()
		river.free()

func reads_of_a_build(source: Mesh, build: Callable) -> int:
	var arrays: Variant = TypedRead.meta(source, GpuReadback.KEPT)
	source.remove_meta(GpuReadback.KEPT)
	build.call()
	var read: Array = source.get_meta(GpuReadback.KEPT, [])
	source.set_meta(GpuReadback.KEPT, arrays)
	return read.filter(func(surface: Variant) -> bool: return surface is Array).size()

func new_meshes(deck: Node3D, known: Array[Mesh]) -> int:
	var drawn: Array[Mesh] = [(deck.get_child(0) as MeshInstance3D).mesh]
	for node: Node in deck.get_children():
		if node is MeshInstance3D and (node as MeshInstance3D).mesh not in drawn:
			drawn.append((node as MeshInstance3D).mesh)
	return drawn.filter(func(mesh: Mesh) -> bool: return mesh not in known).size()

func carved_once(piece: String, openings: Array[Vector3], first: Node3D, name: String) -> void:
	var source: Mesh = NatureMeshes.mesh(piece)
	var known: Array[Mesh] = []
	for node: Node in first.get_children():
		if node is MeshInstance3D:
			known.append((node as MeshInstance3D).mesh)
	var built: Array[Node3D] = []
	var build: Callable = func() -> void: built.append(BridgeModel.make(piece, 1.0, 0.0, true, 0.0, openings))
	var reads: int = reads_of_a_build(source, build)
	check(reads == 0, "%s: a second build does not read the model to carve it again (%d surfaces read)" % [name, reads])
	check(new_meshes(built[0], known) == 0, "%s: a second build draws the first one's meshes (%d new)" % [name, new_meshes(built[0], known)])
	var kept: Variant = source.get_meta(DeckJob.KEPT)
	source.remove_meta(DeckJob.KEPT)
	var job := DeckJob.of(source, BridgeModel.walk_of(piece), 1.0, 0.0, true, openings)
	job.prepare({})
	job.compute(true)
	check(job.usable() and job.made[0] not in known, "%s: the worker's job carves the deck" % name)
	job.lay(null, 0)
	reads = reads_of_a_build(source, build)
	check(reads == 0, "%s: a deck the worker carved is only put up (%d surfaces read)" % [name, reads])
	check(new_meshes(built[1], job.made) == 0, "%s: it draws the worker's meshes (%d new)" % [name, new_meshes(built[1], job.made)])
	for deck: Node3D in built:
		deck.free()
	source.set_meta(DeckJob.KEPT, kept)

func built_like_the_deck(deck: Node3D, middle: Vector2, at_crown: bool, name: String) -> void:
	var span := deck.get_node("BridgeModel") as MeshInstance3D
	var arms: Array[Node] = deck.get_children().filter(func(child: Node) -> bool: return child != span)
	for arm: Node in arms:
		if not at_crown:
			check(arm is RoomObjectView, "%s: away from the crown at %.1f the arm is the bent one" % [name, middle.x])
			continue
		var drawn := arm as MeshInstance3D
		check(drawn != null, "%s: the arm is a piece of the bridge's own model" % name)
		if drawn == null:
			continue
		for surface: int in range(drawn.mesh.get_surface_count()):
			check(drawn.mesh.surface_get_material(surface) != null and drawn.mesh.surface_get_material(surface) == span.mesh.surface_get_material(surface),
				"%s: the arm carries the deck's own material" % name)

func seam_is_level(pieces: Array[Array], seam: Vector3, name: String) -> void:
	var before: float = NAN
	var jump: float = 0.0
	for n: int in range(-15, 16):
		var top: float = drawn_top(pieces, seam + Vector3.BACK * signf(seam.z) * (n * 0.02 + 0.005))
		jump = jump if is_nan(before) else maxf(jump, absf(top - before))
		before = top
	check(jump < 0.04, "%s: at %.2f the arm's road goes on from the deck's: %.3f in two centimetres" % [name, seam.x, jump])

func corner_is_closed(pieces: Array[Array], foot: Vector3, outward: Vector3, name: String) -> void:
	var open: int = 0
	var met: int = 0
	for level: int in range(1, 17):
		for beside: int in range(20):
			var point: Vector3 = foot + Vector3.UP * (level * 0.02) + outward * (0.01 + beside * 0.03)
			for turn: int in range(8):
				for up: float in [0.25, 1.0] as Array[float]:
					var look: Vector3 = Vector3(cos(turn * PI / 4.0 + 0.2), up, sin(turn * PI / 4.0 + 0.2)).normalized() * 3.0
					var facing: float = first_facing(pieces, point + look, point - look)
					met += 1 if facing != 0.0 else 0
					open += 1 if facing < 0.0 else 0
	check(met > 4000 and open <= 10, "%s: the walls of arm and deck close their corner at %.2f: %d of %d looks go in between them" % [name, foot.x, open, met])

func first_facing(pieces: Array[Array], from: Vector3, to: Vector3) -> float:
	var nearest: float = INF
	var facing: float = 0.0
	for piece: Array in pieces:
		var surface: TriangleMesh = piece[0]
		var frame: Transform3D = piece[1]
		var back: Transform3D = frame.affine_inverse()
		var hit: Dictionary = surface.intersect_segment(back * from, back * to)
		if hit.is_empty():
			continue
		var point: Vector3 = hit["position"]
		var normal: Vector3 = hit["normal"]
		var away: float = from.distance_to(frame * point)
		if away < nearest:
			nearest = away
			facing = signf(normal.dot(back.basis * (from - to)))
	return facing

func drawn_pieces(deck: Node3D) -> Array[Array]:
	var pieces: Array[Array] = []
	for found: Node in deck.find_children("*", "MeshInstance3D", true, false):
		var piece := found as MeshInstance3D
		pieces.append([GpuReadback.triangles(piece.mesh), BridgeArch.within(piece, deck)])
	return pieces

func hedges_joined(deck: Node3D) -> void:
	var body := deck.get_node_or_null("Hedges") as MeshInstance3D
	var leaves := deck.get_node_or_null("Leaves") as MeshInstance3D
	check(body != null and leaves != null, "The hedges are a body with leaves over it, not balls")
	if body == null or leaves == null:
		return
	var skin := GpuReadback.faces(body.mesh)
	var sprays := GpuReadback.faces(leaves.mesh)
	var strays := far_from(sprays, skin, 0.3, -INF)
	check(strays == 0, "Every leaf lies on the hedge's body: %d stand off it" % strays)
	var bare := far_from(skin, sprays, 0.35, 0.4)
	check(bare == 0, "The leaves cover the hedge without a gap: %d bare spots" % bare)

func far_from(faces: PackedVector3Array, others: PackedVector3Array, reach: float, above: float) -> int:
	var cells: Dictionary[Vector3i, PackedVector3Array] = {}
	var marks := others.duplicate()
	for i: int in range(0, others.size(), 3):
		marks.append((others[i] + others[i + 1] + others[i + 2]) / 3.0)
	for corner: Vector3 in marks:
		var cell := Vector3i((corner / reach).floor())
		var held: PackedVector3Array = cells.get(cell, PackedVector3Array())
		held.append(corner)
		cells[cell] = held
	var count := 0
	for i: int in range(0, faces.size(), 3):
		var middle := (faces[i] + faces[i + 1] + faces[i + 2]) / 3.0
		if middle.y >= above and not touched(cells, middle, reach):
			count += 1
	return count

func touched(cells: Dictionary[Vector3i, PackedVector3Array], at: Vector3, reach: float) -> bool:
	var home := Vector3i((at / reach).floor())
	for x: int in range(-1, 2):
		for y: int in range(-1, 2):
			for z: int in range(-1, 2):
				for corner: Vector3 in cells.get(home + Vector3i(x, y, z), PackedVector3Array()):
					if corner.distance_squared_to(at) <= reach * reach:
						return true
	return false

func drawn_triangles(deck: Node3D) -> int:
	var count := 0
	for found: Node in deck.find_children("*", "MeshInstance3D", true, false):
		count += GpuReadback.faces((found as MeshInstance3D).mesh).size() / 3
	return count

func drawn_top(pieces: Array[Array], at: Vector3) -> float:
	var top: float = -INF
	for piece: Array in pieces:
		var surface: TriangleMesh = piece[0]
		var frame: Transform3D = piece[1]
		var back: Transform3D = frame.affine_inverse()
		var hit: Dictionary = surface.intersect_segment(back * (at + Vector3.UP * 5.0), back * (at + Vector3.DOWN * 3.0))
		if not hit.is_empty():
			var point: Vector3 = hit["position"]
			top = maxf(top, (frame * point).y)
	return top
