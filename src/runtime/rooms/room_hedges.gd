class_name RoomHedges
extends RefCounted
const LapSpy_room_hedges = preload("res://tools/lap_spy.gd")

const HEDGE_REACH: float = 2.6
const HEDGE_WANDER: float = 1.2
const HEDGE_STRAIGHT_ENDS: float = 2.0
const HEDGE_LINE: float = 0.8
const HEDGE_SHRUBS: int = 12
const HEDGE_FEET: int = 3
const HEDGE_OVERLAP: float = 0.8
const HEDGE_ACROSS_STEP: float = 0.3
const HEDGE_TALLEST: float = 2.6
const HEDGE_WET: Array[String] = ["WATER", "SHALLOW", "RAPIDS", "UNDERWATER"]

static func hedge_run(view: MapRoomView, batch: BarrierBatch, side: int, plane: Vector3, side_lift: float) -> void:
	LapSpy_room_hedges.lap("room_hedges:16")
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	LapSpy_room_hedges.lap("room_hedges:17")
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	LapSpy_room_hedges.lap("room_hedges:18")
	var key: String = view.edge_key(side) + ":hedge"
	LapSpy_room_hedges.lap("room_hedges:19")
	if view.segment != Transform3D.IDENTITY:
		LapSpy_room_hedges.lap("room_hedges:20")
		key += ":%d:%d" % [roundi(view.segment.origin.x * 8.0), roundi(view.segment.origin.z * 8.0)]
	LapSpy_room_hedges.lap("room_hedges:21")
	var lean: float = hedge_lean(view, side, across_axis)
	LapSpy_room_hedges.lap("room_hedges:22")
	var body: Array[String] = NatureKit.HEDGE_WOOD if hedge_wooded(view, side) else NatureKit.HEDGE_BODY
	LapSpy_room_hedges.lap("room_hedges:23")
	var places: Array[float] = hedge_places(key)
	LapSpy_room_hedges.lap("room_hedges:24")
	var plans: Array[Dictionary] = []
	LapSpy_room_hedges.lap("room_hedges:25")
	var last: String = ""
	LapSpy_room_hedges.lap("room_hedges:26")
	for step: int in range(places.size()):
		LapSpy_room_hedges.lap("room_hedges:27")
		var along: float = places[step]
		LapSpy_room_hedges.lap("room_hedges:28")
		var gap: float = 0.0
		LapSpy_room_hedges.lap("room_hedges:29")
		if step > 0:
			LapSpy_room_hedges.lap("room_hedges:30")
			gap = along - places[step - 1]
		LapSpy_room_hedges.lap("room_hedges:31")
		if step + 1 < places.size():
			LapSpy_room_hedges.lap("room_hedges:32")
			gap = maxf(gap, places[step + 1] - along)
		LapSpy_room_hedges.lap("room_hedges:33")
		var rng := RandomNumberGenerator.new()
		LapSpy_room_hedges.lap("room_hedges:34")
		rng.seed = (key + ":" + str(step)).hash()
		LapSpy_room_hedges.lap("room_hedges:35")
		var spot: Vector2 = RoomBands.map_point(view, plane + axis * along)
		LapSpy_room_hedges.lap("room_hedges:36")
		var height: float = hedge_height(hedge_noise(spot * 0.1 + Vector2(-41.7, 23.9)), rng)
		LapSpy_room_hedges.lap("room_hedges:37")
		var roll: float = rng.randf()
		LapSpy_room_hedges.lap("room_hedges:38")
		if roll < 0.15:
			LapSpy_room_hedges.lap("room_hedges:39")
			height = minf(height * rng.randf_range(1.25, 1.4), HEDGE_TALLEST)
		elif roll < 0.3:
			LapSpy_room_hedges.lap("room_hedges:41")
			height = maxf(height * rng.randf_range(0.68, 0.8), 0.5)
		LapSpy_room_hedges.lap("room_hedges:42")
		var pool: Array[String] = NatureKit.HEDGE_SCRUB if height < 1.0 else NatureKit.HEDGE_TALL if height > 1.9 else body
		LapSpy_room_hedges.lap("room_hedges:43")
		var piece: String = MapRoomView.pick_varied(rng, pool, last)
		LapSpy_room_hedges.lap("room_hedges:44")
		last = piece
		LapSpy_room_hedges.lap("room_hedges:45")
		var mesh: Mesh = NatureMeshes.hedge_mesh(piece)
		LapSpy_room_hedges.lap("room_hedges:46")
		var native: Vector3 = mesh.get_aabb().size if mesh != null else Vector3.ONE
		LapSpy_room_hedges.lap("room_hedges:47")
		var width: float = clampf(maxf(height * native.x / maxf(native.y, 0.01) * rng.randf_range(0.9, 1.12),
			gap + HEDGE_OVERLAP), 1.5, 3.4)
		LapSpy_room_hedges.lap("room_hedges:49")
		var depth: float = width * clampf(native.z / maxf(native.x, 0.01) * rng.randf_range(0.9, 1.1), 0.45, 0.8)
		LapSpy_room_hedges.lap("room_hedges:50")
		var taper: float = smoothstep(HEDGE_STRAIGHT_ENDS, HEDGE_STRAIGHT_ENDS + 2.0, Grid.SIZE * 0.5 - absf(along))
		LapSpy_room_hedges.lap("room_hedges:51")
		var wander: float = clampf((hedge_noise(spot * 0.11) * 0.75 + hedge_noise(spot * 0.29 + Vector2(17.3, 5.1)) * 0.25) * 2.2,
			-1.0, 1.0)
		LapSpy_room_hedges.lap("room_hedges:53")
		var line: float = (RoomBands.line_wander(spot) * 2.0 - 1.0) * HEDGE_LINE
		LapSpy_room_hedges.lap("room_hedges:54")
		var across: float = line + wander * HEDGE_WANDER * taper + rng.randf_range(-0.08, 0.08)
		LapSpy_room_hedges.lap("room_hedges:55")
		if lean != 0.0:
			LapSpy_room_hedges.lap("room_hedges:56")
			across = lean * (0.3 + absf(across))
		LapSpy_room_hedges.lap("room_hedges:57")
		var shade: int = hedge_shade(spot, rng)
		LapSpy_room_hedges.lap("room_hedges:58")
		var turn: Vector3 = hedge_turn(side, rng, 0.03 if height < 1.0 else 0.06)
		LapSpy_room_hedges.lap("room_hedges:59")
		var turned: AABB = Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3(width, height, depth) / native), Vector3.ZERO) \
			* (mesh.get_aabb() if mesh != null else AABB())
		LapSpy_room_hedges.lap("room_hedges:61")
		var room: float = maxf(HEDGE_REACH - maxf(turned.end.dot(across_axis), -turned.position.dot(across_axis)), 0.0)
		LapSpy_room_hedges.lap("room_hedges:62")
		plans.append({"piece": piece, "along": along, "across": clampf(across, -room, room), "room": room,
			"size": Vector3(width, height, depth), "turn": turn, "shade": shade})
	LapSpy_room_hedges.lap("room_hedges:64")
	for step: int in range(1, plans.size()):
		LapSpy_room_hedges.lap("room_hedges:65")
		var before: Dictionary = plans[step - 1]
		LapSpy_room_hedges.lap("room_hedges:66")
		var plan: Dictionary = plans[step]
		LapSpy_room_hedges.lap("room_hedges:67")
		var limit: float = HEDGE_ACROSS_STEP * minf((plan["size"] as Vector3).z, (before["size"] as Vector3).z)
		LapSpy_room_hedges.lap("room_hedges:68")
		plan["across"] = clampf(clampf(float(plan["across"]), float(before["across"]) - limit, float(before["across"]) + limit),
			-float(plan["room"]), float(plan["room"]))
	LapSpy_room_hedges.lap("room_hedges:70")
	var drawn: Array[Dictionary] = []
	LapSpy_room_hedges.lap("room_hedges:71")
	var feet: int = 0
	LapSpy_room_hedges.lap("room_hedges:72")
	for step: int in range(plans.size()):
		LapSpy_room_hedges.lap("room_hedges:73")
		var plan: Dictionary = plans[step]
		LapSpy_room_hedges.lap("room_hedges:74")
		var along: float = plan["along"]
		LapSpy_room_hedges.lap("room_hedges:75")
		var shrub: Dictionary = place_hedge_piece(view, batch, side, plan["piece"], plan["size"], plan["turn"], along,
			plan["across"], plan["shade"], side_lift)
		LapSpy_room_hedges.lap("room_hedges:77")
		if shrub.is_empty():
			LapSpy_room_hedges.lap("room_hedges:78")
			continue
		LapSpy_room_hedges.lap("room_hedges:79")
		drawn.append(shrub)
		LapSpy_room_hedges.lap("room_hedges:80")
		var foot_rng := RandomNumberGenerator.new()
		LapSpy_room_hedges.lap("room_hedges:81")
		foot_rng.seed = (key + ":" + str(step) + ":foot").hash()
		LapSpy_room_hedges.lap("room_hedges:82")
		if foot_rng.randf() < 0.3 and feet < HEDGE_FEET:
			LapSpy_room_hedges.lap("room_hedges:83")
			var towards: float = lean if lean != 0.0 else (1.0 if foot_rng.randf() < 0.5 else -1.0)
			LapSpy_room_hedges.lap("room_hedges:84")
			if dress_hedge_foot(view, batch, side, foot_rng, along + foot_rng.randf_range(-0.8, 0.8),
					float(shrub["across"]) + towards * (float(shrub["depth"]) * 0.5 + foot_rng.randf_range(0.2, 0.6)), side_lift):
				LapSpy_room_hedges.lap("room_hedges:86")
				feet += 1
	LapSpy_room_hedges.lap("room_hedges:87")
	build_hedge_tree(view, batch, side, key, drawn, side_lift)

static func place_hedge_piece(view: MapRoomView, batch: BarrierBatch, side: int, piece: String, size: Vector3, turn: Vector3, along: float, across: float,
		shade: int, side_lift: float) -> Dictionary:
	LapSpy_room_hedges.lap("room_hedges:91")
	var mesh: Mesh = NatureMeshes.hedge_mesh(piece)
	LapSpy_room_hedges.lap("room_hedges:92")
	if mesh == null:
		LapSpy_room_hedges.lap("room_hedges:93")
		return {}
	LapSpy_room_hedges.lap("room_hedges:94")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_hedges.lap("room_hedges:95")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_hedges.lap("room_hedges:96")
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	LapSpy_room_hedges.lap("room_hedges:97")
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	LapSpy_room_hedges.lap("room_hedges:98")
	var on_line: Vector3 = normal * Grid.SIZE * 0.5 + axis * along
	LapSpy_room_hedges.lap("room_hedges:99")
	var slope: Vector3 = RoomGroundFrame.ground_slope(view, on_line, tangent, normal)
	LapSpy_room_hedges.lap("room_hedges:100")
	if slope.length() > RoomBands.STEEP_BANK:
		LapSpy_room_hedges.lap("room_hedges:101")
		return {}
	LapSpy_room_hedges.lap("room_hedges:102")
	var sloped: bool = slope.length() > RoomBands.SLOPED_BANK
	LapSpy_room_hedges.lap("room_hedges:103")
	var tipped: float = (absf(turn.z) * size.x + absf(turn.x) * size.z) * 0.5
	LapSpy_room_hedges.lap("room_hedges:104")
	var tall: float = size.y / 0.8 if sloped else (size.y + tipped) / 0.9
	LapSpy_room_hedges.lap("room_hedges:105")
	var bounds: AABB = mesh.get_aabb()
	LapSpy_room_hedges.lap("room_hedges:106")
	var shape := Basis.from_euler(turn) * Basis.from_scale(Vector3(size.x / maxf(bounds.size.x, 0.01),
		tall / maxf(bounds.size.y, 0.01), size.z / maxf(bounds.size.z, 0.01)))
	LapSpy_room_hedges.lap("room_hedges:108")
	var leaned: Basis = Basis(Quaternion(Vector3.UP, RoomBands.slope_up(slope, RoomBands.MAX_HEDGE_LEAN))) * shape if sloped else shape
	LapSpy_room_hedges.lap("room_hedges:109")
	var turned: AABB = Transform3D(leaned, Vector3.ZERO) * bounds
	LapSpy_room_hedges.lap("room_hedges:110")
	across = clampf(across, -HEDGE_REACH - turned.position.dot(across_axis), HEDGE_REACH - turned.end.dot(across_axis))
	LapSpy_room_hedges.lap("room_hedges:111")
	var at: Vector3 = on_line + across_axis * across
	LapSpy_room_hedges.lap("room_hedges:112")
	if not clear_for_hedge(view, Transform3D(leaned, at) * bounds):
		LapSpy_room_hedges.lap("room_hedges:113")
		return {}
	LapSpy_room_hedges.lap("room_hedges:114")
	var node := Node3D.new()
	LapSpy_room_hedges.lap("room_hedges:115")
	node.transform = Transform3D(shape, at)
	LapSpy_room_hedges.lap("room_hedges:116")
	if sloped:
		LapSpy_room_hedges.lap("room_hedges:117")
		Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, slope, size.x * 0.5, tangent, normal, RoomBands.MAX_HEDGE_LEAN, true),
			-tall * 0.2 - side_lift, view, batch.holder)
	else:
		LapSpy_room_hedges.lap("room_hedges:120")
		Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, size.x * 0.5, tangent, normal, true), -tall * 0.1 - tipped - side_lift, view, batch.holder)
	LapSpy_room_hedges.lap("room_hedges:121")
	lay(batch, node, mesh, hedge_material(view, mesh, BATCH_SHADE), hedge_colour(shade), HEDGEROW)
	LapSpy_room_hedges.lap("room_hedges:122")
	return {"along": along, "across": across, "height": size.y, "depth": size.z}

static func build_hedge_tree(view: MapRoomView, batch: BarrierBatch, side: int, key: String, drawn: Array[Dictionary], side_lift: float) -> void:
	LapSpy_room_hedges.lap("room_hedges:125")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_hedges.lap("room_hedges:126")
	rng.seed = (key + ":tree").hash()
	LapSpy_room_hedges.lap("room_hedges:127")
	var wooded: bool = hedge_wooded(view, side)
	LapSpy_room_hedges.lap("room_hedges:128")
	if rng.randf() >= (0.2 if wooded else 0.3):
		LapSpy_room_hedges.lap("room_hedges:129")
		return
	LapSpy_room_hedges.lap("room_hedges:130")
	var target: float = rng.randf_range(-5.0, 5.0)
	LapSpy_room_hedges.lap("room_hedges:131")
	var host: Dictionary = {}
	LapSpy_room_hedges.lap("room_hedges:132")
	for shrub: Dictionary in drawn:
		LapSpy_room_hedges.lap("room_hedges:133")
		var along: float = shrub["along"]
		LapSpy_room_hedges.lap("room_hedges:134")
		if absf(along) <= Grid.SIZE * 0.5 - 3.0 and (host.is_empty() or absf(along - target) < absf(float(host["along"]) - target)):
			LapSpy_room_hedges.lap("room_hedges:135")
			host = shrub
	LapSpy_room_hedges.lap("room_hedges:136")
	var looks: Dictionary = NatureKit.trial_looks()
	LapSpy_room_hedges.lap("room_hedges:137")
	var pool: Array[String] = NatureKit.HEDGE_FIRS if wooded and looks.is_empty() else NatureKit.trial_swap_pool(looks, NatureKit.HEDGE_TREES)
	LapSpy_room_hedges.lap("room_hedges:138")
	var piece: String = pool[rng.randi() % pool.size()]
	LapSpy_room_hedges.lap("room_hedges:139")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_room_hedges.lap("room_hedges:140")
	if host.is_empty() or mesh == null:
		LapSpy_room_hedges.lap("room_hedges:141")
		return
	LapSpy_room_hedges.lap("room_hedges:142")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_hedges.lap("room_hedges:143")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_hedges.lap("room_hedges:144")
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	LapSpy_room_hedges.lap("room_hedges:145")
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	LapSpy_room_hedges.lap("room_hedges:146")
	var bounds: AABB = mesh.get_aabb()
	LapSpy_room_hedges.lap("room_hedges:147")
	var shape := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis.from_scale(Vector3.ONE * TreeHeights.draw("hedge_tree", rng)
		/ maxf(bounds.size.y, 0.01))
	LapSpy_room_hedges.lap("room_hedges:149")
	var turned: AABB = Transform3D(shape, Vector3.ZERO) * bounds
	LapSpy_room_hedges.lap("room_hedges:150")
	var across: float = clampf(float(host["across"]), -HEDGE_REACH - turned.position.dot(across_axis),
		HEDGE_REACH - turned.end.dot(across_axis))
	LapSpy_room_hedges.lap("room_hedges:152")
	var at: Vector3 = normal * Grid.SIZE * 0.5 + axis * float(host["along"]) + across_axis * across
	LapSpy_room_hedges.lap("room_hedges:153")
	if not clear_for_hedge(view, Transform3D(shape, at) * bounds):
		LapSpy_room_hedges.lap("room_hedges:154")
		return
	LapSpy_room_hedges.lap("room_hedges:155")
	at.y += RoomGroundFrame.lowest_ground(view, at, 0.3, tangent, normal, true) - side_lift - 0.1
	LapSpy_room_hedges.lap("room_hedges:156")
	var shade: int = rng.randi_range(0, NatureKit.HEDGE_SHADES.size() - 1)
	LapSpy_room_hedges.lap("room_hedges:157")
	add_hedge_tree(view, batch, mesh, Transform3D(shape, at), NatureKit.is_kit_tree(piece), shade)

static func add_hedge_tree(view: MapRoomView, batch: BarrierBatch, mesh: Mesh, pose: Transform3D, kit: bool, shade: int) -> void:
	LapSpy_room_hedges.lap("room_hedges:160")
	if mesh.has_meta(Palette.CANOPY_CUTOUT):
		LapSpy_room_hedges.lap("room_hedges:161")
		var tree: Mesh = TerrainDressing.canopy_mesh(RoomTone.of_view(view), mesh, false)
		LapSpy_room_hedges.lap("room_hedges:162")
		batch.add(tree, pose, null, Color.WHITE, 0.0, HEDGEROW_TREE, false, false, BarrierBatch.SHADOW_TREE)
		LapSpy_room_hedges.lap("room_hedges:163")
		return
	LapSpy_room_hedges.lap("room_hedges:164")
	batch.add(mesh, pose, view.kit_material(mesh) if kit else hedge_material(view, mesh, BATCH_SHADE),
		Color.WHITE if kit else hedge_colour(shade), 0.0, HEDGEROW_TREE, false, false, BarrierBatch.SHADOW_TREE)

static func dress_hedge_foot(view: MapRoomView, batch: BarrierBatch, side: int, rng: RandomNumberGenerator, along: float, across: float,
		side_lift: float) -> bool:
	LapSpy_room_hedges.lap("room_hedges:169")
	var pebble: bool = rng.randf() < 0.3
	LapSpy_room_hedges.lap("room_hedges:170")
	var pool: Array[String] = NatureKit.present(NatureKit.FOOT_STONES) if pebble else NatureKit.FOOT_TUFTS
	LapSpy_room_hedges.lap("room_hedges:171")
	var piece: String = pool[rng.randi() % pool.size()]
	LapSpy_room_hedges.lap("room_hedges:172")
	var mesh: Mesh = NatureMeshes.mesh(piece)
	LapSpy_room_hedges.lap("room_hedges:173")
	if mesh == null or absf(along) < ActiveArea.WAY_HALF + 0.5:
		LapSpy_room_hedges.lap("room_hedges:174")
		return false
	LapSpy_room_hedges.lap("room_hedges:175")
	var normal: Vector3 = view.normals[side]
	LapSpy_room_hedges.lap("room_hedges:176")
	var tangent := Vector3(-normal.z, 0.0, normal.x)
	LapSpy_room_hedges.lap("room_hedges:177")
	var axis: Vector3 = Vector3.RIGHT if side % 2 == 1 else Vector3.BACK
	LapSpy_room_hedges.lap("room_hedges:178")
	var across_axis: Vector3 = Vector3.BACK if side % 2 == 1 else Vector3.RIGHT
	LapSpy_room_hedges.lap("room_hedges:179")
	var size: Vector3 = Vector3.ONE * (rng.randf_range(0.2, 0.4) / NatureKit.height_of(piece) if pebble
		else rng.randf_range(0.7, 1.1) / NatureKit.width_of(piece))
	LapSpy_room_hedges.lap("room_hedges:181")
	var reach: float = NatureKit.width_of(piece) * size.x * 0.5
	LapSpy_room_hedges.lap("room_hedges:182")
	var at: Vector3 = normal * Grid.SIZE * 0.5 + axis * along + across_axis * clampf(across, reach - HEDGE_REACH, HEDGE_REACH - reach)
	LapSpy_room_hedges.lap("room_hedges:183")
	var slope: Vector3 = RoomGroundFrame.ground_slope(view, at, tangent, normal)
	LapSpy_room_hedges.lap("room_hedges:184")
	if slope.length() > RoomBands.STEEP_BANK or not clear_for_hedge(view, AABB(at - Vector3(reach, 0.0, reach), Vector3(reach, 0.25, reach) * 2.0)):
		LapSpy_room_hedges.lap("room_hedges:185")
		return false
	LapSpy_room_hedges.lap("room_hedges:186")
	var node := Node3D.new()
	LapSpy_room_hedges.lap("room_hedges:187")
	node.scale = size
	LapSpy_room_hedges.lap("room_hedges:188")
	node.rotation = Vector3(0.0, rng.randf_range(0.0, TAU), 0.0)
	LapSpy_room_hedges.lap("room_hedges:189")
	node.position = at
	LapSpy_room_hedges.lap("room_hedges:190")
	var bedded: float = size.y * NatureKit.height_of(piece) * 0.3 if pebble else 0.0
	LapSpy_room_hedges.lap("room_hedges:191")
	if slope.length() > RoomBands.SLOPED_BANK:
		LapSpy_room_hedges.lap("room_hedges:192")
		Placement.settle(node, node.position.y + RoomGroundFrame.lie_on_slope(view, node, slope, reach, tangent, normal, RoomBands.MAX_BANK_LEAN if pebble else RoomBands.MAX_HEDGE_LEAN, true),
			-side_lift - bedded, view, batch.holder)
	else:
		LapSpy_room_hedges.lap("room_hedges:195")
		Placement.settle(node, node.position.y + RoomGroundFrame.lowest_ground(view, node.position, reach, tangent, normal, true), -side_lift - bedded, view, batch.holder)
	LapSpy_room_hedges.lap("room_hedges:196")
	if pebble:
		LapSpy_room_hedges.lap("room_hedges:197")
		lay(batch, node, mesh, view.shaded_material(mesh, RoomBorders.WHITE_SHADE), view.SHADES[rng.randi() % view.SHADES.size()], FOOT)
	else:
		LapSpy_room_hedges.lap("room_hedges:199")
		lay(batch, node, mesh, view.kit_material(mesh), Color.WHITE, FOOT)
	LapSpy_room_hedges.lap("room_hedges:200")
	return true

static func clear_for_hedge(view: MapRoomView, box: AABB) -> bool:
	LapSpy_room_hedges.lap("room_hedges:203")
	var placed: AABB = view.segment * box
	LapSpy_room_hedges.lap("room_hedges:204")
	var flat := Rect2(placed.position.x, placed.position.z, placed.size.x, placed.size.z)
	LapSpy_room_hedges.lap("room_hedges:205")
	for direction: String in view.vertical_exits:
		LapSpy_room_hedges.lap("room_hedges:206")
		var anchor: Dictionary = view.anchors.get("exit:" + direction, {})
		LapSpy_room_hedges.lap("room_hedges:207")
		if not anchor.is_empty() and WayShape.stairwell_rect(direction, anchor).grow(0.1).intersects(flat):
			LapSpy_room_hedges.lap("room_hedges:208")
			return false
	LapSpy_room_hedges.lap("room_hedges:209")
	for rect: Rect2 in view.kept_clear:
		LapSpy_room_hedges.lap("room_hedges:210")
		if rect.grow(0.1).intersects(flat):
			LapSpy_room_hedges.lap("room_hedges:211")
			return false
	LapSpy_room_hedges.lap("room_hedges:212")
	return true

static func hedge_lean(view: MapRoomView, side: int, across_axis: Vector3) -> float:
	LapSpy_room_hedges.lap("room_hedges:215")
	var into: float = -view.normals[side].dot(across_axis)
	LapSpy_room_hedges.lap("room_hedges:216")
	if view.terrain in HEDGE_WET:
		LapSpy_room_hedges.lap("room_hedges:217")
		return -into
	LapSpy_room_hedges.lap("room_hedges:218")
	var water: Variant = view.floor_inputs.get("water_edges")
	LapSpy_room_hedges.lap("room_hedges:219")
	if water is Vector4 and (water as Vector4)[side] > 0.5:
		LapSpy_room_hedges.lap("room_hedges:220")
		return into
	LapSpy_room_hedges.lap("room_hedges:221")
	if view.segment == Transform3D.IDENTITY and view.shell_facts != null and bool(view.shell_facts.sides[side][ShellFacts.NOBODY]):
		LapSpy_room_hedges.lap("room_hedges:222")
		return into
	LapSpy_room_hedges.lap("room_hedges:223")
	return 0.0

static func hedge_wooded(view: MapRoomView, side: int) -> bool:
	LapSpy_room_hedges.lap("room_hedges:226")
	if not view.terrain in ["FOREST", "BRUSH"]:
		LapSpy_room_hedges.lap("room_hedges:227")
		return false
	LapSpy_room_hedges.lap("room_hedges:228")
	if view.ground_across.size() < 9:
		LapSpy_room_hedges.lap("room_hedges:229")
		return true
	LapSpy_room_hedges.lap("room_hedges:230")
	var cell: Color = view.ground_across[[3, 1, 5, 7][side]]
	LapSpy_room_hedges.lap("room_hedges:231")
	return cell.a < 0.5 or int(cell.a + 0.5) - 1 == int(GroundKinds.TYPES["FOREST"])

static func hedge_places(key: String) -> Array[float]:
	LapSpy_room_hedges.lap("room_hedges:234")
	var rng := RandomNumberGenerator.new()
	LapSpy_room_hedges.lap("room_hedges:235")
	rng.seed = (key + ":pitch").hash()
	LapSpy_room_hedges.lap("room_hedges:236")
	var gaps: Array[float] = []
	LapSpy_room_hedges.lap("room_hedges:237")
	var total: float = 0.0
	LapSpy_room_hedges.lap("room_hedges:238")
	while total < Grid.SIZE:
		LapSpy_room_hedges.lap("room_hedges:239")
		var gap: float = rng.randf_range(1.4, 2.4)
		LapSpy_room_hedges.lap("room_hedges:240")
		gaps.append(gap)
		LapSpy_room_hedges.lap("room_hedges:241")
		total += gap
	LapSpy_room_hedges.lap("room_hedges:242")
	if gaps.size() > 1 and Grid.SIZE / (total - gaps[gaps.size() - 1]) - 1.0 < 1.0 - Grid.SIZE / total:
		LapSpy_room_hedges.lap("room_hedges:243")
		total -= gaps[gaps.size() - 1]
		LapSpy_room_hedges.lap("room_hedges:244")
		gaps.resize(gaps.size() - 1)
	LapSpy_room_hedges.lap("room_hedges:245")
	while gaps.size() > HEDGE_SHRUBS - 1:
		LapSpy_room_hedges.lap("room_hedges:246")
		var shortest: int = 0
		LapSpy_room_hedges.lap("room_hedges:247")
		for i: int in range(1, gaps.size() - 1):
			LapSpy_room_hedges.lap("room_hedges:248")
			if gaps[i] + gaps[i + 1] < gaps[shortest] + gaps[shortest + 1]:
				LapSpy_room_hedges.lap("room_hedges:249")
				shortest = i
		LapSpy_room_hedges.lap("room_hedges:250")
		gaps[shortest] += gaps[shortest + 1]
		LapSpy_room_hedges.lap("room_hedges:251")
		gaps.remove_at(shortest + 1)
	LapSpy_room_hedges.lap("room_hedges:252")
	var places: Array[float] = [-Grid.SIZE * 0.5]
	LapSpy_room_hedges.lap("room_hedges:253")
	var at: float = 0.0
	LapSpy_room_hedges.lap("room_hedges:254")
	for gap: float in gaps:
		LapSpy_room_hedges.lap("room_hedges:255")
		at += gap
		LapSpy_room_hedges.lap("room_hedges:256")
		places.append(-Grid.SIZE * 0.5 + at * Grid.SIZE / total)
	LapSpy_room_hedges.lap("room_hedges:257")
	places[places.size() - 1] = Grid.SIZE * 0.5
	LapSpy_room_hedges.lap("room_hedges:258")
	return places

static func hedge_height(n: float, rng: RandomNumberGenerator) -> float:
	LapSpy_room_hedges.lap("room_hedges:261")
	var own: float = rng.randf()
	LapSpy_room_hedges.lap("room_hedges:262")
	if n < -0.44:
		LapSpy_room_hedges.lap("room_hedges:263")
		return lerpf(0.5, 0.9, clampf(inverse_lerp(-0.85, -0.44, n) * 0.6 + own * 0.4, 0.0, 1.0))
	LapSpy_room_hedges.lap("room_hedges:264")
	if n < -0.36:
		LapSpy_room_hedges.lap("room_hedges:265")
		return lerpf(0.9, 1.3, inverse_lerp(-0.44, -0.36, n))
	LapSpy_room_hedges.lap("room_hedges:266")
	if n <= 0.36:
		LapSpy_room_hedges.lap("room_hedges:267")
		return lerpf(1.3, 1.8, inverse_lerp(-0.36, 0.36, n) * 0.5 + own * 0.5)
	LapSpy_room_hedges.lap("room_hedges:268")
	if n <= 0.44:
		LapSpy_room_hedges.lap("room_hedges:269")
		return lerpf(1.8, 2.0, inverse_lerp(0.36, 0.44, n))
	LapSpy_room_hedges.lap("room_hedges:270")
	return lerpf(2.0, 2.6, clampf(inverse_lerp(0.44, 0.85, n) * 0.6 + own * 0.4, 0.0, 1.0))

static func hedge_shade(spot: Vector2, rng: RandomNumberGenerator) -> int:
	LapSpy_room_hedges.lap("room_hedges:273")
	var stretch: float = (clampf(hedge_noise(spot * 0.17 + Vector2(9.1, -63.2)) * 1.6, -1.0, 1.0) + 1.0) * 0.5
	LapSpy_room_hedges.lap("room_hedges:274")
	var count: int = NatureKit.HEDGE_SHADES.size()
	LapSpy_room_hedges.lap("room_hedges:275")
	return clampi(floori(stretch * count + rng.randf_range(-0.8, 0.8)), 0, count - 1)

static func hedge_turn(side: int, rng: RandomNumberGenerator, tip: float) -> Vector3:
	LapSpy_room_hedges.lap("room_hedges:278")
	var yaw: float = (0.0 if side % 2 == 1 else PI * 0.5) + (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.15, 0.15)
	LapSpy_room_hedges.lap("room_hedges:279")
	return Vector3(rng.randf_range(-tip, tip), yaw, rng.randf_range(-tip, tip))

static func hedge_noise(p: Vector2) -> float:
	LapSpy_room_hedges.lap("room_hedges:282")
	var x: int = floori(p.x)
	LapSpy_room_hedges.lap("room_hedges:283")
	var y: int = floori(p.y)
	LapSpy_room_hedges.lap("room_hedges:284")
	var f := Vector2(p.x - x, p.y - y)
	LapSpy_room_hedges.lap("room_hedges:285")
	f = f * f * (Vector2(3.0, 3.0) - 2.0 * f)
	LapSpy_room_hedges.lap("room_hedges:286")
	var near: float = lerpf(ValueHash.lattice24(x, y), ValueHash.lattice24(x + 1, y), f.x)
	LapSpy_room_hedges.lap("room_hedges:287")
	var far: float = lerpf(ValueHash.lattice24(x, y + 1), ValueHash.lattice24(x + 1, y + 1), f.x)
	LapSpy_room_hedges.lap("room_hedges:288")
	return lerpf(near, far, f.y) * 2.0 - 1.0


static func hedge_material(view: MapRoomView, mesh: Mesh, shade: int) -> ShaderMaterial:
	LapSpy_room_hedges.lap("room_hedges:292")
	var step: int = clampi(shade, 0, NatureKit.HEDGE_SHADES.size() - 1)
	LapSpy_room_hedges.lap("room_hedges:293")
	if not _hedge_shaded.has(mesh):
		LapSpy_room_hedges.lap("room_hedges:294")
		_hedge_shaded[mesh] = {}
	LapSpy_room_hedges.lap("room_hedges:295")
	var known: Dictionary = _hedge_shaded[mesh]
	LapSpy_room_hedges.lap("room_hedges:296")
	var tint: Color = RegionTint.of(view.region)
	LapSpy_room_hedges.lap("room_hedges:297")
	var key := Vector4i(view.kit_tint.to_rgba32(), roundi(view.kit_saturation * 1000.0), step, tint.to_rgba32())
	LapSpy_room_hedges.lap("room_hedges:298")
	if not known.has(key):
		LapSpy_room_hedges.lap("room_hedges:299")
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		LapSpy_room_hedges.lap("room_hedges:300")
		for surface: int in range(mesh.get_surface_count()):
			LapSpy_room_hedges.lap("room_hedges:301")
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			LapSpy_room_hedges.lap("room_hedges:302")
			if candidate != null and candidate.resource_name.begins_with("leafs"):
				LapSpy_room_hedges.lap("room_hedges:303")
				source = candidate
				LapSpy_room_hedges.lap("room_hedges:304")
				break
		LapSpy_room_hedges.lap("room_hedges:305")
		known[key] = Palette.shade(source, PlantColours.lean(source, view.kit_tint, tint) * NatureKit.HEDGE_SHADES[step], view.kit_saturation)
	LapSpy_room_hedges.lap("room_hedges:306")
	return known[key]

static var _hedge_shaded: Dictionary[Mesh, Dictionary] = {}

const BATCH_SHADE: int = RoomBorders.GROWTH_SHADE
const HEDGEROW: String = "hedgerow"
const HEDGEROW_TREE: String = "hedgerow_tree"
const FOOT: String = "foot"

static func hedge_colour(shade: int) -> Color:
	LapSpy_room_hedges.lap("room_hedges:316")
	var own: Color = NatureKit.HEDGE_SHADES[clampi(shade, 0, NatureKit.HEDGE_SHADES.size() - 1)]
	LapSpy_room_hedges.lap("room_hedges:317")
	var mid: Color = NatureKit.HEDGE_SHADES[BATCH_SHADE]
	LapSpy_room_hedges.lap("room_hedges:318")
	return Color(own.r / mid.r, own.g / mid.g, own.b / mid.b)

static func lay(batch: BarrierBatch, node: Node3D, mesh: Mesh, material: ShaderMaterial, colour: Color, accent: String) -> void:
	LapSpy_room_hedges.lap("room_hedges:321")
	var placed: Dictionary = node.get_meta(Placement.META, {})
	LapSpy_room_hedges.lap("room_hedges:322")
	batch.add(mesh, node.transform, material, colour, float(placed.get("lift", 0.0)), accent)
	LapSpy_room_hedges.lap("room_hedges:323")
	node.free()
