# tier: fast
extends "res://tests/test_support.gd"


const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const CoverClutterScript = preload("res://src/runtime/world/cover_clutter.gd")

var failed: bool = false
var shipped: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var terrains: Array[String] = ["FOREST", "FOREST", "FIELD", "BRUSH", "HILLS", "MOUNTAINS", "SHALLOW", "FOREST", "ROAD", "ROAD"]
	for i: int in range(terrains.size()):
		var exits: Dictionary = {}
		if i > 0: exits["west"] = str(100 + i - 1)
		if i < terrains.size() - 1: exits["east"] = str(100 + i + 1)
		LayoutOrder.add_room(map, str(100 + i), Vector3i(i, 0, 0), terrains[i], exits)
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	BakedFixture.land(map.layout, func(x: int, y: int) -> float: return 3.0 + 0.2 * x + 0.1 * y)
	return map

func build(map: MapCatalogue, overlay: MapOverlay, id: String, numbers: Dictionary) -> MapRoomView:
	DistanceDial.use(map, numbers)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	view.position = Vector3(float(int(id) - 100) * Grid.SIZE, 0.0, 0.0)
	return view

func batches(view: MapRoomView) -> Dictionary:
	var found: Dictionary = {}
	for child: Node in view.get_children():
		var batch := child as MultiMeshInstance3D
		if batch != null and batch.multimesh != null and (str(batch.name).begins_with("Terrain_") or str(batch.name).begins_with(FeatureDressing.BATCH_PREFIX)) \
				and batch.has_meta(DialRanks.BASE):
			found[str(batch.name)] = batch
	return found

func custom(batch: MultiMeshInstance3D, i: int) -> Color:
	return DialRanks.custom_at(batch, i)

func run() -> void:
	shipped = DistanceDial.numbers()
	check(DistanceDial.on(shipped) and DistanceDial.reach(shipped).y > DistanceDial.reach(shipped).x and DistanceDial.grow(shipped) > 0.0,
		"The dial's numbers read from %s: %s" % [DistanceDial.FILE, shipped.keys()])
	var off: Dictionary = shipped.duplicate(true)
	off["on"] = false
	var map: MapCatalogue = made_up_map()
	var overlay: MapOverlay = LayoutOrder.empty_overlay()
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	var ts: Array[float] = []
	for k: int in range(101):
		ts.append(k / 100.0)
	var same: Array[String] = []
	var grown: Array[String] = []
	var shrinking: Array[String] = []
	var fewer: Array[String] = []
	var kept_out: Array[String] = []
	var unseen: Array[String] = []
	var levels: Dictionary = {"coarse": [], "near": [], "jumps": [], "sized": 0, "far": []}
	var extras: int = 0
	var own: int = 0
	var more_far: int = 0
	var classes: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 294
	for id: String in map.room_table.ids():
		var before: MapRoomView = build(map, overlay, id, off)
		var after: MapRoomView = build(map, overlay, id, shipped)
		var was: Dictionary = batches(before)
		var now: Dictionary = batches(after)
		for name: String in was:
			if (was[name] as MultiMeshInstance3D).multimesh.use_custom_data or (was[name] as Node).has_meta(DialRanks.CUSTOM):
				same.append("%s %s carries a class with the dial off" % [id, name])
		var near_count: int = 0
		var far_count: int = 0
		var counts: Array[int] = []
		counts.resize(ts.size())
		counts.fill(0)
		for name: String in now:
			var batch: MultiMeshInstance3D = now[name]
			var base: int = int(batch.get_meta(DialRanks.BASE))
			own += base
			extras += batch.multimesh.instance_count - base
			var old: MultiMeshInstance3D = was.get(name)
			if old == null and base > 0 or old != null and old.multimesh.instance_count != base:
				same.append("%s %s: %d own pieces, %d with the dial off" % [id, name, base, old.multimesh.instance_count if old != null else 0])
				continue
			for i: int in range(batch.multimesh.instance_count):
				var data: Color = custom(batch, i)
				classes[int(data.g)] = int(classes.get(int(data.g), 0)) + 1
				if i < base:
					if not (BatchPoses.of(batch)[i] as Transform3D).is_equal_approx(BatchPoses.of(old)[i]) \
							or not is_equal_approx(DistanceDial.size_at(shipped, 0.0, data), 1.0):
						same.append("%s %s #%d" % [id, name, i])
				elif DistanceDial.size_at(shipped, 0.0, data) > 0.0:
					same.append("%s %s extra #%d shows near" % [id, name, i])
				var last: float = INF
				for t: float in ts:
					var size: float = DistanceDial.size_at(shipped, t, data)
					if size > 0.0:
						counts[ts.find(t)] += 1
					if (i < base or t >= data.r + DistanceDial.grow(shipped)) and size > last + 0.00001:
						shrinking.append("%s %s #%d at t %.2f: %.3f after %.3f" % [id, name, i, t, size, last])
						break
					if i < base or t >= data.r + DistanceDial.grow(shipped):
						last = size
				if i >= base:
					var most: float = 0.0
					for t: float in ts:
						most = maxf(most, DistanceDial.size_at(shipped, t, data))
					var pose: Transform3D = BatchPoses.of(batch)[i]
					var kind: String = str(name).trim_prefix("Terrain_")
					var foot: float = PiecePlacer.footprint(kind, pose.basis.get_scale().x) * most
					var tree: bool = NatureKit.is_tree(kind)
					var area: ActiveArea = RoomArea.of(after)
					var tall: float = NatureKit.height_of(kind) * pose.basis.get_scale().y * most if NatureKit.has(kind) else INF
					if not TerrainPlacing.fits(area, pose.origin, foot, foot * TerrainPlacing.TRUNK_SHARE if tree else -1.0, after.ground_facts.road_lines, tall) \
							or RoomExits.in_stairwell(after, pose.origin, 0.3):
						kept_out.append("%s %s #%d at (%.1f, %.1f) reaching %.2f" % [id, name, i, pose.origin.x, pose.origin.z, foot])
		for k: int in range(1, counts.size()):
			if counts[k] < counts[k - 1]:
				fewer.append("%s: %d pieces at t %.2f, %d at %.2f" % [id, counts[k], ts[k], counts[k - 1], ts[k - 1]])
				break
		if counts[-1] > counts[0]:
			more_far += 1
		for trial: int in range(12):
			var focus := after.global_position + Vector3(rng.randf_range(-80.0, 80.0), 0.0, rng.randf_range(-80.0, 80.0))
			var zoom: float = [0.0, 0.0, 0.3, 0.75][trial % 4]
			count_room(after, focus, zoom)
			for batch: MultiMeshInstance3D in ranked(after):
				var shown: int = batch.multimesh.visible_instance_count
				if shown < 0:
					continue
				for i: int in range(shown, batch.multimesh.instance_count):
					var moved: Vector3 = focus + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * DialLevels.SLACK * 0.99
					var at: Vector3 = batch.global_transform * (BatchPoses.of(batch)[i] as Transform3D).origin
					if DistanceDial.size_at(shipped, DistanceDial.t_at(shipped, at, moved, zoom), custom(batch, i)) > 0.0:
						unseen.append("%s %s #%d of %d drawn" % [id, batch.name, i, shown])
						break
		levels_of_room(after, rng, levels)
		before.free()
		after.free()
	check(same.is_empty(), "Near is today: the rooms' own pieces as with the dial off (places, colours, full size), the extras at nothing: %s" % [same.slice(0, 8)])
	check(shrinking.is_empty(), "No piece is bigger farther off (an extra once grown in): %s" % [shrinking.slice(0, 8)])
	check(fewer.is_empty() and more_far > 0, "No room shows fewer pieces farther off, and %d of %d show more far than near: %s" % [more_far, map.room_table.size(), fewer.slice(0, 8)])
	check(kept_out.is_empty() and extras > 0, "No extra of %d stands on the walkable cross, a road or a stairwell at any size it has: %s" % [extras, kept_out.slice(0, 8)])
	check(unseen.is_empty(), "What the counts leave undrawn is at nothing before the next count: %s" % [unseen.slice(0, 8)])
	check((levels["coarse"] as Array).is_empty() and int(levels["sized"]) > 0, "A batch's level is picked for no less than the largest size a piece of it has before the next count (%d sized): %s"
		% [levels["sized"], (levels["coarse"] as Array).slice(0, 6)])
	check((levels["near"] as Array).is_empty(), "Beside the figure, and with the dial's levels off, a batch has its own level bias: %s" % [(levels["near"] as Array).slice(0, 6)])
	check((levels["far"] as Array).is_empty(), "Far off a batch's level is picked for the size it is drawn at: %s" % [(levels["far"] as Array).slice(0, 6)])
	check((levels["jumps"] as Array).is_empty(), "Back and forth over one count's border, of the zoom or of the figure, a level stays as it is: %s" % [(levels["jumps"] as Array).slice(0, 6)])
	for kind_class: int in [DistanceDial.TREE, DistanceDial.UNDERGROWTH, DistanceDial.STONE]:
		check(int(classes.get(kind_class, 0)) > 0, "Some pieces are of class %s: %s" % [DistanceDial.NAMES[kind_class], classes])
	print("Distance dial smoke: %d rooms, %d own pieces, %d extras; by class %s" % [map.room_table.size(), own, extras, classes])
	off_means_off(map, overlay)
	budget_only_lowers(map, overlay)
	extras_are_a_prefix(map, overlay)
	places_on_any_dial()
	classes_and_walks()
	cover_levels()
	finish()

func count_room(view: MapRoomView, focus: Vector3, zoom: float, levels: bool = true) -> void:
	if view.dial == null:
		return
	var table := DialTable.new()
	table.add(view.dial)
	table.count_all(shipped, focus, DialLevels.band_of(zoom), levels)
	table.clear()

func ranked(view: MapRoomView) -> Array[MultiMeshInstance3D]:
	var found: Array[MultiMeshInstance3D] = []
	if view.dial != null:
		for batch: DialRoom.Batch in view.dial.batches:
			if not batch.starts.is_empty():
				found.append(batch.node)
	return found

func dialled(view: Node3D) -> Array[MultiMeshInstance3D]:
	var found: Array[MultiMeshInstance3D] = []
	for child: Node in view.get_children():
		var batch := child as MultiMeshInstance3D
		if batch != null and batch.has_meta(DialRanks.CUSTOM):
			found.append(batch)
	return found

func own_bias(batch: MultiMeshInstance3D) -> float:
	return float(batch.get_meta(DrawReach.META_OWN_BIAS, 1.0))

func largest_drawn(batch: MultiMeshInstance3D, focus: Vector3, zooms: Array[float]) -> float:
	var most: float = 0.0
	var poses: Array = BatchPoses.of(batch)
	for i: int in range(poses.size()):
		var data: Color = custom(batch, i)
		var foot: Vector3 = batch.global_transform * ((poses[i] as Transform3D) * DistanceDial.pivot_of(data))
		for zoom: float in zooms:
			most = maxf(most, DistanceDial.size_at(shipped, DistanceDial.t_at(shipped, foot, focus, zoom), data))
	return most

func levels_of_room(view: MapRoomView, rng: RandomNumberGenerator, found: Dictionary) -> void:
	var step: float = 1.0 / DialLevels.BANDS
	for trial: int in range(16):
		var focus := view.global_position + Vector3(rng.randf_range(-130.0, 130.0), 0.0, rng.randf_range(-130.0, 130.0))
		var zoom: float = [0.0, 0.0, 0.35, 0.8][trial % 4]
		count_room(view, focus, zoom)
		var moved: Vector3 = focus + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * DialLevels.SLACK * 0.5
		for batch: MultiMeshInstance3D in dialled(view):
			var most: float = largest_drawn(batch, moved, [zoom, maxf(zoom - step * 0.99, 0.0)])
			if batch.lod_bias < own_bias(batch) * most - 0.0005:
				found["coarse"].append("%s: %.3f for a size of %.3f" % [batch.name, batch.lod_bias / own_bias(batch), most])
			if batch.lod_bias < own_bias(batch) * 0.999:
				found["sized"] = int(found["sized"]) + 1
	var away: Vector3 = view.global_position + Vector3(1000.0, 0.0, 0.0)
	count_room(view, away, 1.0)
	for batch: MultiMeshInstance3D in dialled(view):
		var far: float = 0.0
		for i: int in range(batch.multimesh.instance_count):
			var data: Color = custom(batch, i)
			far = maxf(far, 1.0 if DistanceDial.upright(data) else DistanceDial.size_at(shipped, 1.0, data))
		if batch.lod_bias > own_bias(batch) * lerpf(1.0, far, maxf(1.0 - DialLevels.border(shipped) - DialLevels.STEP, 0.0)) + 0.0005:
			found["far"].append("%s: %.3f for a size of %.3f" % [batch.name, batch.lod_bias / own_bias(batch), far])
	count_room(view, away, 1.0, false)
	near_bias(view, "levels off", found)
	count_room(view, away, 1.0)
	count_room(view, view.global_position, 0.0)
	near_bias(view, "beside", found)
	for band: int in range(1, int(DialLevels.BANDS)):
		to_and_fro(view, [[view.global_position, band * step], [view.global_position, (band + 1) * step]], "band %d" % band, found)
	for away_units: int in range(0, 120, 4):
		var from: Vector3 = view.global_position + Vector3(float(away_units), 0.0, 0.0)
		to_and_fro(view, [[from, 0.0], [from + Vector3(DialLevels.SLACK * 0.6, 0.0, 0.0), 0.0]], "%d units off" % away_units, found)

func to_and_fro(view: MapRoomView, places: Array, where: String, found: Dictionary) -> void:
	var seen: Dictionary = {}
	for turn: int in range(8):
		count_room(view, places[turn % 2][0], places[turn % 2][1])
		if turn < 4:
			continue
		for batch: MultiMeshInstance3D in dialled(view):
			var held: float = seen.get_or_add(batch.name, batch.lod_bias)
			if not is_equal_approx(held, batch.lod_bias):
				found["jumps"].append("%s at %s: %.3f and %.3f" % [batch.name, where, held, batch.lod_bias])

func near_bias(view: Node3D, when: String, found: Dictionary) -> void:
	for batch: MultiMeshInstance3D in dialled(view):
		if not is_equal_approx(batch.lod_bias, own_bias(batch)):
			found["near"].append("%s %s: %.3f of %.3f" % [when, batch.name, batch.lod_bias, own_bias(batch)])

func places_on_any_dial() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 178
	var coarse: Array[String] = []
	var late: Array[String] = []
	var jumps: Array[String] = []
	var apart: Array[String] = []
	for ends: Array in [[16.0, 96.0], [0.0, 20.0], [16.0, 4000.0]]:
		var numbers: Dictionary = shipped.duplicate(true)
		numbers["distance"] = ends
		var border: float = DialLevels.border(numbers)
		var table := DialTable.new()
		table.use(numbers)
		for k: int in range(200):
			var away: float = rng.randf_range(-10.0, 4200.0)
			if table.t_of(away) != DistanceDial.t_of(numbers, away):
				apart.append("%s at %.3f" % [ends, away])
		var held := DialLevel.new()
		var t: float = rng.randf()
		for k: int in range(600):
			t = clampf(t + rng.randf_range(-0.2, 0.2), 0.0, 1.0)
			held.moves(t, border)
			var now: float = held.now
			for far: float in [0.05, 0.3, 0.9]:
				if DialLevels.largest(far, now) < DialLevels.largest(far, t) - 0.000001:
					coarse.append("%s at %.3f: %.3f" % [ends, t, now])
			if t - now > border + DialLevels.STEP + 0.000001:
				late.append("%s at %.3f: %.3f" % [ends, t, now])
		var change: float = maxf(1.0 / DialLevels.BANDS, DialLevels.SLACK / (float(ends[1]) - float(ends[0])))
		for k: int in range(200):
			var low: float = (1.0 - change) * k / 199.0
			for turn: int in range(4):
				held.moves(low + change * (turn % 2), border)
			for turn: int in range(4):
				if held.moves(low + change * (turn % 2), border):
					jumps.append("%s from %.3f" % [ends, low])
	check(coarse.is_empty(), "On any dial and for any far size the place a level is picked for is never past the drawn one: %s" % [coarse.slice(0, 6)])
	check(late.is_empty(), "nor behind it by more than a border and a step: %s" % [late.slice(0, 6)])
	check(apart.is_empty(), "The table's place on the dial for a distance is the dial's own: %s" % [apart.slice(0, 6)])
	check(jumps.is_empty(), "and one zoom band or the slack back and forth never moves it to and fro: %s" % [jumps.slice(0, 6)])

func piece(room: MapRoomView, customs: Array[Color], hung: bool = true) -> MultiMeshInstance3D:
	var batch := MultiMeshInstance3D.new()
	batch.multimesh = MultiMesh.new()
	batch.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	batch.multimesh.mesh = BoxMesh.new()
	batch.multimesh.instance_count = customs.size()
	DrawReach.levels(batch, 2.0)
	DialRanks.keep(room, batch, PackedColorArray(customs), PackedFloat32Array(), AABB(Vector3.ZERO, Vector3.ONE))
	if hung:
		room.add_child(batch)
	return batch

func classes_and_walks() -> void:
	var spare := Color(-0.3, 2.0, 0.5, 0.0)
	check(is_equal_approx(DistanceDial.size_at(shipped, 0.0, spare), 1.0) and DistanceDial.size_at(shipped, 0.3 + DistanceDial.grow(shipped), spare) <= 0.001,
		"a thinned cover piece stands whole near and is gone past its end")
	check(DistanceDial.size_at(shipped, 1.0, Color(-0.3, 2.0, 0.5, 1.0)) > 0.0, "a hung piece's packed pivot is no end")
	var room := MapRoomView.new()
	root.add_child(room)
	var tree := Color(0.0, float(DistanceDial.TREE), 0.4, 0.0)
	var whole: Array[MultiMeshInstance3D] = []
	for kind: int in [DistanceDial.LINE, DistanceDial.LINE_THIN, DistanceDial.OFF]:
		var kept: Color = DistanceDial.custom(shipped, kind, 0.0)
		whole.append(piece(room, [kept]))
		whole.append(piece(room, [tree, kept]))
	var sized: MultiMeshInstance3D = piece(room, [tree])
	var away := Vector3(1000.0, 0.0, 0.0)
	count_room(room, away, 1.0)
	check(whole.all(func(batch: MultiMeshInstance3D) -> bool: return is_equal_approx(batch.lod_bias, 2.0)),
		"A batch with a line piece or one without a class keeps its own level bias far off")
	check(is_equal_approx(sized.lod_bias, 0.8), "beside one that is sized: %.3f" % sized.lod_bias)
	var late: MultiMeshInstance3D = piece(room, [tree], false)
	check(is_equal_approx(late.lod_bias, 2.0), "A batch laid after its room was counted has its own level bias")
	count_room(room, away, 1.0)
	check(is_equal_approx(late.lod_bias, 0.8), "until the next count, which sizes it though its room stands where it stood, in the tree or not: %.3f" % late.lod_bias)
	count_room(room, Vector3.ZERO, 0.0)
	check(is_equal_approx(sized.lod_bias, 2.0) and is_equal_approx(late.lod_bias, 2.0), "and beside the figure both have their own level bias again")
	late.free()
	count_room(room, away, 1.0)
	check(is_equal_approx(sized.lod_bias, 0.8), "A count passes over a batch that is gone and sizes the others: %.3f" % sized.lod_bias)
	room.free()

func cover_levels() -> void:
	var clutter: Node3D = CoverClutterScript.new()
	var window := MapWindow.new()
	root.add_child(window)
	(clutter.get("_meshes") as Dictionary)["clump|one"] = BoxMesh.new()
	var data := Color(0.0, 2.0, 0.5, 0.0)
	var small: MultiMeshInstance3D = clutter.batch_of("clump|one", [[Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3.ZERO), data]])
	var large: MultiMeshInstance3D = clutter.batch_of("clump|one", [[Transform3D(Basis.from_scale(Vector3.ONE * 1.5), Vector3.ZERO), data]])
	var chunk := Node3D.new()
	chunk.add_child(small)
	chunk.add_child(large)
	root.add_child(chunk)
	var levels := ChunkLevels.new()
	levels.take(chunk)
	window.dial_table.levels = true
	window.dial_table.zoom = 0.0
	window.dial_table.focus = Vector3.ZERO
	levels.follow(window, shipped)
	check(is_equal_approx(small.lod_bias, 1.0) and is_equal_approx(large.lod_bias, 1.5), "Ground cover beside the figure keeps its own scale as its level bias")
	window.dial_table.focus = Vector3(1000.0, 0.0, 0.0)
	levels.follow(window, shipped)
	check(is_equal_approx(small.lod_bias, 0.5) and is_equal_approx(large.lod_bias, 0.75),
		"far off its level is picked for the size it is drawn at, a clump stood larger than its mesh for its own: %.3f and %.3f" % [small.lod_bias, large.lod_bias])
	var data_at: Callable = func(focus: Vector3) -> float: return DistanceDial.size_at(shipped, DistanceDial.t_at(shipped, Vector3.ZERO, focus, 0.0), data)
	var ends: Vector2 = DistanceDial.reach(shipped)
	var coarse: Array[String] = []
	var counted: Array[String] = []
	for part: int in range(1, 8):
		var spot := Vector3(lerpf(ends.x, ends.y, part / 8.0), 0.0, 0.0)
		window.dial_table.focus = spot
		levels.follow(window, shipped)
		var before: float = small.lod_bias
		var near: Vector3 = spot - Vector3(DialLevels.SLACK * 0.49, 0.0, 0.0)
		window.dial_table.focus = near
		levels.follow(window, shipped)
		if small.lod_bias != before:
			counted.append("%.1f" % spot.x)
		if small.lod_bias < float(data_at.call(near)) - 0.0005:
			coarse.append("%.1f: %.3f" % [spot.x, small.lod_bias])
		for turn: int in range(8):
			window.dial_table.focus = spot - Vector3(DialLevels.SLACK * 0.6 * (turn % 2), 0.0, 0.0)
			levels.follow(window, shipped)
			if turn == 3:
				before = small.lod_bias
			elif turn > 3 and small.lod_bias != before:
				counted.append("%.1f to and fro" % spot.x)
	check(counted.is_empty(), "The figure moved by less than a count's step, or to and fro over one, changes no level of the cover: %s" % [counted.slice(0, 6)])
	check(coarse.is_empty(), "and none is picked for less than the size drawn there: %s" % [coarse.slice(0, 6)])
	window.dial_table.focus = Vector3(ends.y + 100.0, 0.0, 0.0)
	levels.follow(window, shipped)
	var second := Node3D.new()
	var newer: MultiMeshInstance3D = clutter.batch_of("clump|one", [[Transform3D.IDENTITY, data]])
	second.add_child(newer)
	root.add_child(second)
	levels.take(second)
	levels.follow(window, shipped)
	check(is_equal_approx(newer.lod_bias, 0.5), "A chunk built where the figure stands still is sized: %.3f" % newer.lod_bias)
	var wider: Dictionary = shipped.duplicate(true)
	wider["distance"] = [ends.y + 200.0, ends.y + 300.0]
	levels.follow(window, wider)
	check(is_equal_approx(small.lod_bias, 1.0) and is_equal_approx(newer.lod_bias, 1.0), "Other numbers alone count the cover again")
	levels.follow(window, shipped)
	check(is_equal_approx(small.lod_bias, 0.5), "and back: %.3f" % small.lod_bias)
	second.free()
	window.dial_table.levels = false
	levels.follow(window, shipped)
	check(is_equal_approx(small.lod_bias, 1.0) and is_equal_approx(large.lod_bias, 1.5), "and in first person or with the dial's levels off it has its own again")
	chunk.free()
	window.free()
	clutter.free()

func off_means_off(map: MapCatalogue, overlay: MapOverlay) -> void:
	DistanceDial.use(map, shipped)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, "100")
	check(DialRanks.on_dial(view, map), "A forest room of the world is on the dial")
	view.miniature = true
	check(not DialRanks.on_dial(view, map), "A miniature's room is not")
	view.miniature = false
	view.terrain = "INDOORS"
	check(not DialRanks.on_dial(view, map), "An indoor room is not")
	view.free()
	var untouched: bool = true
	for k: int in range(11):
		untouched = untouched and is_equal_approx(DistanceDial.size_at(shipped, k / 10.0, Color(0, 0, 0, 0)), 1.0)
	check(untouched, "A piece without a class keeps its size at every t")

func budget_only_lowers(map: MapCatalogue, overlay: MapOverlay) -> void:
	var raised: Array[String] = []
	var unbudgeted: Dictionary = shipped.duplicate(true)
	unbudgeted.erase("budget")
	var tiers: Array = (shipped.get("budget", {}) as Dictionary).keys().filter(func(k: Variant) -> bool: return str(k) != "about")
	for tier: String in tiers:
		for kind_class: int in DistanceDial.NAMES:
			if DistanceDial.count_far(shipped, kind_class, tier) > DistanceDial.count_far(unbudgeted, kind_class) \
					or DistanceDial.most_extra(shipped, kind_class, tier) > DistanceDial.most_extra(unbudgeted, kind_class):
				raised.append("%s %s" % [tier, DistanceDial.NAMES[kind_class]])
		var tiered: Dictionary = shipped.duplicate(true)
		tiered["tier"] = tier
		for id: String in ["100", "107"]:
			var capped: Dictionary = extras_by_class(map, overlay, id, tiered)
			var free: Dictionary = extras_by_class(map, overlay, id, unbudgeted)
			for kind_class: int in capped:
				if int(capped[kind_class]) > int(free.get(kind_class, 0)):
					raised.append("%s room %s %s: %d extras, %d without the budget" % [tier, id, DistanceDial.NAMES[kind_class], capped[kind_class], free.get(kind_class, 0)])
	check(not tiers.is_empty() and raised.is_empty(), "The budget of tiers %s never raises a count: %s" % [tiers, raised.slice(0, 8)])

func extras_are_a_prefix(map: MapCatalogue, overlay: MapOverlay) -> void:
	var richest: Dictionary = shipped.duplicate(true)
	richest["tier"] = DistanceDial.RICHEST
	var strays: Array[String] = []
	var compared: int = 0
	for tier: String in ["near", "normal"]:
		var tiered: Dictionary = shipped.duplicate(true)
		tiered["tier"] = tier
		for id: String in ["100", "102", "107"]:
			var whole: Dictionary = extra_spots(map, overlay, id, richest)
			var part: Dictionary = extra_spots(map, overlay, id, tiered)
			for spot: Vector2i in part:
				compared += 1
				if not whole.has(spot):
					strays.append("%s room %s: an extra at %s is not in the richest list" % [tier, id, spot])
	check(compared > 0 and strays.is_empty(), "Each preset's extras are a prefix of the richest list (%d compared): %s" % [compared, strays.slice(0, 8)])

func extra_spots(map: MapCatalogue, overlay: MapOverlay, id: String, numbers: Dictionary) -> Dictionary:
	var view: MapRoomView = build(map, overlay, id, numbers)
	var found: Dictionary = {}
	for batch: MultiMeshInstance3D in batches(view).values():
		var base: int = int(batch.get_meta(DialRanks.BASE, batch.multimesh.instance_count))
		for i: int in range(base, batch.multimesh.instance_count):
			var at: Vector3 = (BatchPoses.of(batch)[i] as Transform3D).origin
			found[Vector2i(roundi(at.x * 100.0), roundi(at.z * 100.0))] = true
	view.free()
	return found

func extras_by_class(map: MapCatalogue, overlay: MapOverlay, id: String, numbers: Dictionary) -> Dictionary:
	var view: MapRoomView = build(map, overlay, id, numbers)
	var found: Dictionary = {}
	for batch: MultiMeshInstance3D in batches(view).values():
		var base: int = int(batch.get_meta(DialRanks.BASE, batch.multimesh.instance_count))
		for i: int in range(base, batch.multimesh.instance_count):
			var kind_class: int = int(round(custom(batch, i).g))
			found[kind_class] = int(found.get(kind_class, 0)) + 1
	view.free()
	return found

func finish() -> void:
	print("Distance dial smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)
