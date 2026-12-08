# tier: fast
extends "res://tests/test_support.gd"

# The distance dial's rules (FEAT.294, DistanceDial, DialRanks, DialFollow), on made-up rooms of every outdoor terrain; no map
# is read. Rules, not numbers: they hold for any numbers in data/render/distance_dial.json.
# - Near is today: with the figure in the room at the play zoom, the room's own pieces are the same pieces at the same places
#   and sizes as with the dial off, and every extra rank is at size nothing.
# - Monotone: a room's own piece is never bigger farther off or zoomed out; an extra rank, once grown in, neither; a room
#   never shows fewer pieces as t rises, and far off it shows more than near.
# - Keep-outs at every t: no piece of an extra rank, at the largest size it ever has, stands on the active area (all but its core for a far rank), a way, a road or a
#   stairwell (TerrainDressing.fits(), RoomExits.in_stairwell(), the rules the room's own pieces are placed by).
# - The budget only lowers (FEAT.300): a tier's row never raises a class's count_far or most_extra, and a room built in a tier
#   carries no more extra ranks of a class than with no budget at all.
# - Off means off: the dial off, a miniature's room or an indoor one carries no class; a batch without one is untouched.
# - The saving is invisible: every piece DialFollow leaves undrawn is at size nothing wherever the figure goes before the
#   next count (within SLACK) and at any zoom up to the counted one.
# The shader's own sizes against DistanceDial.size_at(): tests/distance_dial_twin_smoke.gd (a renderer is needed).
#
#   ./run.sh --headless --script tests/distance_dial_smoke.gd

const LayoutOrder = preload("res://tests/layout_order_smoke.gd")

var failed: bool = false
var shipped: Dictionary = {}

func _initialize() -> void:
	call_deferred("run")

## A row of rooms of each outdoor terrain, joined east-west, with a road through the middle row.
func made_up_map() -> MapCatalogue:
	var map := MapCatalogue.new()
	var terrains: Array[String] = ["FOREST", "FOREST", "FIELD", "BRUSH", "HILLS", "MOUNTAINS", "SHALLOW", "FOREST", "ROAD", "ROAD"]
	for i: int in range(terrains.size()):
		var exits: Dictionary = {}
		if i > 0: exits["west"] = str(100 + i - 1)
		if i < terrains.size() - 1: exits["east"] = str(100 + i + 1)
		LayoutOrder.add_room(map, str(100 + i), Vector3i(i, 0, 0), terrains[i], exits)
	LayoutSpaces.apply_spaces(map.layout, {}, null, {})
	LayoutLand.set_land(map.layout, func(x: int, y: int) -> float: return 3.0 + 0.2 * x + 0.1 * y)
	return map

func build(map: MapCatalogue, overlay: MapOverlay, id: String, numbers: Dictionary) -> MapRoomView:
	DistanceDial.use(map, numbers)
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(map, overlay, id)
	view.position = Vector3(float(int(id) - 100) * Grid.SIZE, 0.0, 0.0)
	return view

## The room's dressing batches by name.
func batches(view: MapRoomView) -> Dictionary:
	var found: Dictionary = {}
	for child: Node in view.get_children():
		var batch := child as MultiMeshInstance3D
		if batch != null and batch.multimesh != null and (str(batch.name).begins_with("Terrain_") or str(batch.name).begins_with(FeatureDressing.BATCH_PREFIX)) \
				and batch.has_meta(DialRanks.BASE):
			found[str(batch.name)] = batch
	return found

## (Headless, the renderer keeps no instance data: the batch's own record of it, DialRanks.custom_at().)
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
	var extras: int = 0
	var own: int = 0
	var more_far: int = 0
	var classes: Dictionary = {}
	var rng := RandomNumberGenerator.new()
	rng.seed = 294
	for id: String in map.rooms:
		var before: MapRoomView = build(map, overlay, id, off)
		var after: MapRoomView = build(map, overlay, id, shipped)
		var was: Dictionary = batches(before)
		var now: Dictionary = batches(after)
		# Off means off: nothing of the room built with the dial off carries a class.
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
			# Near is today: the room's own pieces as with the dial off, at full size; the extras at nothing.
			var old: MultiMeshInstance3D = was.get(name)
			if old == null and base > 0 or old != null and old.multimesh.instance_count != base:
				same.append("%s %s: %d own pieces, %d with the dial off" % [id, name, base, old.multimesh.instance_count if old != null else 0])
				continue
			for i: int in range(batch.multimesh.instance_count):
				var data: Color = custom(batch, i)
				classes[int(data.g)] = int(classes.get(int(data.g), 0)) + 1
				# (Headless the colours cannot be read back: they are drawn for the room's own pieces from the room's
				# draw, the extras' from one of their own, lay_groups().)
				if i < base:
					if not (BatchPoses.of(batch)[i] as Transform3D).is_equal_approx(BatchPoses.of(old)[i]) \
							or not is_equal_approx(DistanceDial.size_at(shipped, 0.0, data), 1.0):
						same.append("%s %s #%d" % [id, name, i])
				elif DistanceDial.size_at(shipped, 0.0, data) > 0.0:
					same.append("%s %s extra #%d shows near" % [id, name, i])
				# Monotone: never bigger farther off, an extra once grown in.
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
				# Keep-outs at every t: an extra at the largest size it ever has.
				if i >= base:
					var most: float = 0.0
					for t: float in ts:
						most = maxf(most, DistanceDial.size_at(shipped, t, data))
					var pose: Transform3D = BatchPoses.of(batch)[i]
					var kind: String = str(name).trim_prefix("Terrain_")
					var foot: float = PiecePlacer.footprint(kind, pose.basis.get_scale().x) * most
					var tree: bool = NatureKit.is_tree(kind)
					# A far rank (start past area_start) may stand on the active area and its ways but their core (FEAT.303).
					var area: ActiveArea = RoomArea.of(after).core() if DialRanks.custom_at(batch, i).r >= DistanceDial.area_start(shipped) else RoomArea.of(after)
					var tall: float = NatureKit.height_of(kind) * pose.basis.get_scale().y * most if NatureKit.has(kind) else INF
					if not TerrainDressing.fits(area, pose.origin, foot, foot * TerrainDressing.TRUNK_SHARE if tree else -1.0, after.ground_facts.road_lines, tall) \
							or RoomExits.in_stairwell(after, pose.origin, 0.3):
						kept_out.append("%s %s #%d at (%.1f, %.1f) reaching %.2f" % [id, name, i, pose.origin.x, pose.origin.z, foot])
		for k: int in range(1, counts.size()):
			if counts[k] < counts[k - 1]:
				fewer.append("%s: %d pieces at t %.2f, %d at %.2f" % [id, counts[k], ts[k], counts[k - 1], ts[k - 1]])
				break
		if counts[-1] > counts[0]:
			more_far += 1
		# The saving: what a count leaves undrawn is at nothing for the figure anywhere within SLACK and any zoom under it.
		for trial: int in range(12):
			var focus := after.global_position + Vector3(rng.randf_range(-80.0, 80.0), 0.0, rng.randf_range(-80.0, 80.0))
			var zoom: float = [0.0, 0.0, 0.3, 0.75][trial % 4]
			for name: String in now:
				var batch: MultiMeshInstance3D = now[name]
				if not batch.has_meta(DialRanks.STARTS):
					continue
				var shown: int = DialFollow.shown(shipped, batch, focus, zoom)
				for i: int in range(shown, batch.multimesh.instance_count):
					var moved: Vector3 = focus + Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-1.0, 1.0)).normalized() * DialFollow.SLACK * 0.99
					var at: Vector3 = batch.global_transform * (BatchPoses.of(batch)[i] as Transform3D).origin
					if DistanceDial.size_at(shipped, DistanceDial.t_at(shipped, at, moved, zoom), custom(batch, i)) > 0.0:
						unseen.append("%s %s #%d of %d drawn" % [id, name, i, shown])
						break
		before.free()
		after.free()
	check(same.is_empty(), "Near is today: the rooms' own pieces as with the dial off (places, colours, full size), the extras at nothing: %s" % [same.slice(0, 8)])
	check(shrinking.is_empty(), "No piece is bigger farther off (an extra once grown in): %s" % [shrinking.slice(0, 8)])
	check(fewer.is_empty() and more_far > 0, "No room shows fewer pieces farther off, and %d of %d show more far than near: %s" % [more_far, map.rooms.size(), fewer.slice(0, 8)])
	check(kept_out.is_empty() and extras > 0, "No extra of %d stands on the walkable cross, a road or a stairwell at any size it has: %s" % [extras, kept_out.slice(0, 8)])
	check(unseen.is_empty(), "What the counts leave undrawn is at nothing before the next count: %s" % [unseen.slice(0, 8)])
	for kind_class: int in [DistanceDial.TREE, DistanceDial.UNDERGROWTH, DistanceDial.STONE]:
		check(int(classes.get(kind_class, 0)) > 0, "Some pieces are of class %s: %s" % [DistanceDial.NAMES[kind_class], classes])
	print("Distance dial smoke: %d rooms, %d own pieces, %d extras; by class %s" % [map.rooms.size(), own, extras, classes])
	off_means_off(map, overlay)
	budget_only_lowers(map, overlay)
	finish()

## A miniature's room and an indoor one are off the dial, and a piece without a class keeps its size at every t.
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

## Every tier's budget row lowers or keeps each class's counts, and a forest room built in a tier has no more extras of a class
## than built without the budget.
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

## How many extra ranks of each class room `id` carries built with `numbers`.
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
