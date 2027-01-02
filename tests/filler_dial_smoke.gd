# tier: fast
extends "res://tests/test_support.gd"

# The trees between and beyond the rooms on the distance dial (FEAT.295: MapFiller and FillerRanks, a wood's hung crowns,
# WoodCrowns), on a made-up wood: a 5 x 5 wood of Lorien (an ordinary wood, the shipped `filler` block of
# data/overlays/regions.json) and a 2 x 2 dark wood of Mirkwood (its `canopy`) beside it. Rules, not numbers: they hold for
# any numbers in data/render/distance_dial.json and data/render/forest_density.json.
# - One wood: a tree of the filler and a tree of the room beside it are of one class with one far size, so at the same
#   distance from the figure they are the same share of their size, at any t (the same kind of tree is the same size).
# - Near is as before: with the figure beside a cell at the play zoom the filler's own trees are those of the dial off (the
#   same places and sizes) at full size, and every extra rank at nothing.
# - Keep-outs at every t: no extra rank of the filler stands outside its cell's inset (so never on a room or a footprint) or
#   on a texel of water or road (a made-up class sampler), whatever its size.
# - Beyond the window: a filler tree on a room's cell is marked to stand in for the room's wood beyond the detail window
#   and is at nothing inside the window's square (DialFollow.window_square(), DistanceDial.hidden_by_window()).
# - A crown stays over its trunks: a hung crown (WoodCrowns) and the trees it hangs among share a class, and at every t its
#   middle stands over the ground at the trees' share of its height (DistanceDial.drop_at()).
#
#   ./run.sh --headless --script tests/filler_dial_smoke.gd

const MapFillerScript = preload("res://src/runtime/world/map_filler.gd")
const POLLS_MOST: int = 10000

class HeldReader:
	extends KitLoad.Reader

	var done: bool = false

	func ask(_resolved: String) -> bool:
		return true

	func status(_resolved: String) -> ResourceLoader.ThreadLoadStatus:
		return ResourceLoader.THREAD_LOAD_LOADED if done else ResourceLoader.THREAD_LOAD_IN_PROGRESS

	func take(resolved: String) -> Resource:
		return ResourceLoader.load(resolved)

var failed: bool = false
var dial: Dictionary = {}

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String) -> void:
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": {}})

func wood() -> Array:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/overlays/regions.json"))
	overlay.data["regions"] = (layer as Dictionary).get("regions", {})
	var rooms: Dictionary[Vector2i, String] = {}
	for y: int in range(5):
		for x: int in range(5):
			var id: String = str(1 + x + y * 5)
			add_room(map, id, Vector3i(x, y, 0), "FOREST")
			overlay.set_room_entry(id, {"region": "lorien"})
			rooms[Vector2i(x, y)] = id
	for y: int in range(2):
		for x: int in range(2):
			var id: String = str(50 + x + y * 2)
			add_room(map, id, Vector3i(x, y - 5, 0), "FOREST")
			overlay.set_room_entry(id, {"region": "mirkwood"})
			rooms[Vector2i(x, y - 5)] = id
	return [map, overlay]

func run() -> void:
	await late_model_equals_early()
	dial = DistanceDial.numbers()
	var made: Array = wood()
	var map: MapCatalogue = made[0]
	var overlay: MapOverlay = made[1]
	var window := MapWindow.new()
	root.add_child(window)
	check_eq(BakedFixture.layout(map, overlay), "", "the made-up map's layout is baked")
	window.configure(map, overlay, "13")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	var filler: Node = window.map_filler
	filler.detail = "normal"
	filler.threaded = false
	filler.tree_shadows = "off"
	filler.set("_version", -1)
	filler.build_all(window)
	var drawn: Array = filler.drawn_pieces()
	check(not drawn.is_empty() and filler.extra_count() > 0, "The filler draws trees and extra ranks: %d pieces, %d extras" % [drawn.size(), filler.extra_count()])
	one_wood(window, drawn)
	one_owner(window, filler)
	near_as_before(window, filler, map)
	keep_outs(filler)
	beyond_the_window(window, drawn)
	crowns(window)
	levels_follow_size(window, filler)
	window.queue_free()
	await process_frame
	print("Filler dial smoke: %s" % ("FAILED" if failed else "OK"))
	end_test(1 if failed else 0)

## The trees of the rooms' batches in the window's space: [position, custom data].
func room_trees(window: MapWindow) -> Array:
	var found: Array = []
	for view: Variant in window.views.values():
		for child: Node in (view as Node).get_children():
			var batch := child as MultiMeshInstance3D
			if batch == null or not batch.has_meta(DialRanks.CUSTOM) or not NatureKit.is_tree(str(batch.name).trim_prefix("Terrain_")):
				continue
			var poses: Array = BatchPoses.of(batch)
			for i: int in range(poses.size()):
				found.append([batch.global_transform * (poses[i] as Transform3D).origin, DialRanks.custom_at(batch, i)])
	return found

func one_wood(window: MapWindow, drawn: Array) -> void:
	var trees: Array = room_trees(window)
	var pairs: int = 0
	var apart: Array[String] = []
	for piece: Array in drawn:
		var at: Vector3 = (piece[1] as Transform3D).origin
		var data: Color = piece[3]
		if data.r > 0.0:
			continue
		for tree: Array in trees:
			var other: Vector3 = tree[0]
			if Vector2(at.x - other.x, at.z - other.z).length() > Grid.SIZE or (tree[1] as Color).r > 0.0:
				continue
			pairs += 1
			# The figure on the line through both's middle, square to the line between them: as far from each.
			var middle: Vector3 = (at + other) * 0.5
			var square := Vector3(-(other.z - at.z), 0.0, other.x - at.x).normalized()
			for away: float in [0.0, 20.0, 50.0, 90.0, 150.0]:
				var focus: Vector3 = middle + square * away
				for zoom: float in [0.0, 0.5]:
					var here: float = DistanceDial.size_at(dial, DistanceDial.t_at(dial, at, focus, zoom), data)
					var there: float = DistanceDial.size_at(dial, DistanceDial.t_at(dial, other, focus, zoom), tree[1])
					if absf(here - there) > 0.01:
						apart.append("%s and %s at %.0f: %.3f and %.3f" % [at, other, away, here, there])
			break
	check(pairs > 20 and apart.is_empty(), "A filler tree and the room's tree beside it are one size at one distance (%d pairs): %s" % [pairs, apart.slice(0, 6)])

func one_owner(window: MapWindow, filler: Node) -> void:
	var twice: Array[String] = []
	var batches: Array[MultiMeshInstance3D] = []
	for node: Node in window.find_children("*", "MultiMeshInstance3D", true, false):
		var batch := node as MultiMeshInstance3D
		var of_filler: bool = batch.get_parent() != null and batch.get_parent().get_parent() == filler
		if not batch.has_meta(DialRanks.CUSTOM) and not of_filler:
			continue
		batches.append(batch)
		var reach_owned: bool = batch.is_in_group(DrawReach.GROUP) \
			and is_equal_approx(batch.visibility_range_end, DrawReach.range_of(batch))
		if batch.visibility_range_begin > 0.0 or (batch.visibility_range_end > 0.0 and not reach_owned) \
				or batch.visibility_range_fade_mode != GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED:
			twice.append("%s (%.0f..%.0f)" % [batch.name, batch.visibility_range_begin, batch.visibility_range_end])
	for kind: String in SideDraw.TREES:
		if SideDraw.ranged(kind):
			twice.append("side %s (ranged)" % kind)
	var all_drawn: bool = true
	for chunk: Vector2i in filler.chunks:
		for child: Node in filler.chunks[chunk].get_children():
			all_drawn = all_drawn and (child as MultiMeshInstance3D).multimesh.visible_instance_count < 0
	check(batches.size() > 10 and twice.is_empty(), "No piece on the dial (%d batches) has a second distance rule: %s" % [batches.size(), twice.slice(0, 6)])
	check(all_drawn, "The filler's batches draw every rank")

## The filler's own trees as with the dial off at t 0, the extras at nothing.
func near_as_before(window: MapWindow, filler: Node, map: MapCatalogue) -> void:
	var on: Array = filler.drawn_pieces()
	DistanceDial.use(map, DistanceDial.with("on", false))
	filler.build_all(window)
	filler.process_frame_work()
	filler.build_all(window)
	var off: Array = filler.drawn_pieces()
	DistanceDial.use(map, dial)
	filler.build_all(window)
	var own: Array = on.filter(func(p: Array) -> bool: return (p[3] as Color).r <= 0.0 and (p[3] as Color).a >= 0.0)
	var same: bool = own.size() == off.size()
	for i: int in range(mini(own.size(), off.size())):
		same = same and own[i][0] == off[i][0] and (own[i][1] as Transform3D).is_equal_approx(off[i][1]) \
			and is_equal_approx(DistanceDial.size_at(dial, 0.0, own[i][3]), 1.0) and (off[i][3] as Color).g < 0.5
	var shows: int = 0
	for piece: Array in on:
		if (piece[3] as Color).r > 0.0 and DistanceDial.size_at(dial, 0.0, piece[3]) > 0.0:
			shows += 1
	check(same, "Near is as before: the own trees as with the dial off, at full size (%d and %d)" % [own.size(), off.size()])
	check(shows == 0, "No extra rank shows near: %d" % shows)

## The extras of every cell stay in the cell and off water and road texels.
func keep_outs(filler: Node) -> void:
	var band: ForestBand = filler.band
	var road: Callable = func(p: Vector2) -> Color:
		return Color(0, 0, 0.8, 0) if fposmod(p.x, 1.0) > 0.6 and fposmod(p.x, 1.0) < 0.75 else (Color(0, 0, 0, 0.9) if fposmod(p.y, 1.0) < 0.2 else Color(1, 0, 0, 0))
	var open: Callable = func(p: Vector2) -> bool:
		var kind: Color = road.call(p)
		return ForestBand.open_class(kind)
	var flat: Callable = func(_p: Vector2) -> float: return 4.0
	var foot: Callable = func(kind: String, tall: float) -> float: return PiecePlacer.footprint(kind, MapFillerScript.rise_of(kind, tall))
	var bad: Array[String] = []
	var count: int = 0
	for cell: Vector2i in band.cells:
		var region: String = band.cells[cell][1]
		var tier: Dictionary = MapFillerScript.DETAIL["normal"].duplicate()
		tier["trees"] = FillerRanks.trees_of(ForestStand.numbers(), region, "")
		var own: Array = ForestBand.cell_pieces(cell, band.cells[cell], band.specs[region], tier, flat, open)
		for piece: Array in FillerRanks.extras(cell, own, dial, open, flat, foot):
			count += 1
			var at: Vector3 = piece[1]
			var kind: Color = road.call(Vector2(at.x, at.z))
			if absf(at.x - cell.x) > ForestBand.INSET or absf(at.z - cell.y) > ForestBand.INSET or kind.b > ForestBand.WATER_CLASS \
					or kind.a > ForestBand.ROAD_CLASS or float(piece[5]) <= 0.0:
				bad.append("%s in %s" % [at, cell])
	check(count > 100 and bad.is_empty(), "No extra of %d stands off its cell or on water or road: %s" % [count, bad.slice(0, 6)])

## Every filler tree on a room's cell stands in for its wood beyond the window: at nothing inside the window's square.
func beyond_the_window(window: MapWindow, drawn: Array) -> void:
	var square: Rect2 = DialFollow.window_square(window)
	var wrong: int = 0
	var beyond: int = 0
	for piece: Array in drawn:
		var at: Vector3 = (piece[1] as Transform3D).origin
		var cell := Vector2i(roundi(at.x / Grid.SIZE + window.origin.x), roundi(-at.z / Grid.SIZE + window.origin.y))
		var on_room: bool = not window.catalogue.layout.cell_free(MapLayout.WORLD, Vector3i(cell.x, cell.y, 0))
		var data: Color = piece[3]
		if data.a < 0.0:
			beyond += 1
		if on_room and (data.a >= 0.0 or not DistanceDial.hidden_by_window(square, window.global_transform * at, data)):
			wrong += 1
	check(beyond > 0 and wrong == 0, "The filler's trees on rooms' cells (%d) stand in for them beyond the window only: %d shown inside it" % [beyond, wrong])
	# The saving is invisible: a chunk's layer of them left undrawn holds only trees the window's square hides.
	var filler: Node = window.map_filler
	var pieces: Dictionary = filler.get("_pieces")
	var undrawn: int = 0
	var seen: int = 0
	for chunk: Vector2i in filler.chunks:
		var node: Node3D = filler.chunks[chunk]
		var hidden: bool = false
		for child: Node in node.get_children():
			hidden = hidden or (child.has_meta(MapFillerScript.BEYOND) and not (child as Node3D).visible)
		if not hidden:
			continue
		undrawn += 1
		for piece: Array in pieces.get(chunk, []):
			var data: Color = piece[3]
			if data.a < 0.0 and not DistanceDial.hidden_by_window(square, window.global_transform * (node.transform * (piece[1] as Transform3D).origin), data):
				seen += 1
	check(undrawn > 0 and seen == 0, "The %d chunks' wood beyond the window left undrawn would not show: %d would" % [undrawn, seen])

## A dark wood's hung crowns follow its trees down.
func crowns(window: MapWindow) -> void:
	var hung: int = 0
	var wrong: Array[String] = []
	for view: Variant in window.views.values():
		var trunk_class: Color = Color(0, 0, 0, 0)
		for child: Node in (view as Node).get_children():
			var batch := child as MultiMeshInstance3D
			if batch == null or not batch.has_meta(DialRanks.CUSTOM):
				continue
			if str(batch.name).begins_with(WoodCrowns.NAME):
				continue
			elif NatureKit.is_tree(str(batch.name).trim_prefix("Terrain_")):
				trunk_class = DialRanks.custom_at(batch, 0)
		var ground: Callable = Placement.view_ground(view)
		for crown_batch: MultiMeshInstance3D in WoodCrowns.batches(view as Node):
			if not crown_batch.has_meta(DialRanks.CUSTOM):
				continue
			var poses: Array = BatchPoses.of(crown_batch)
			for i: int in range(poses.size()):
				hung += 1
				var pose: Transform3D = poses[i]
				var data: Color = DialRanks.custom_at(crown_batch, i)
				var over: float = pose.origin.y - float(ground.call(Vector3(pose.origin.x, 0.0, pose.origin.z)))
				if data.g != trunk_class.g or data.b != trunk_class.b:
					wrong.append("%s #%d class %s, its trees' %s" % [view.name, i, data, trunk_class])
					continue
				for k: int in range(11):
					var t: float = k / 10.0
					var middle: float = over - DistanceDial.drop_at(dial, t, data) * pose.basis.get_scale().y
					if absf(middle - over * DistanceDial.size_at(dial, t, trunk_class)) > 0.01:
						wrong.append("%s #%d at t %.1f: %.2f over the ground, the trees' share %.2f" % [view.name, i, t, middle, over * DistanceDial.size_at(dial, t, trunk_class)])
						break
			check(crown_batch.custom_aabb.position.y <= over_ground_min(crown_batch, ground) + 0.01, "%s: the crowns' bounds reach the ground" % view.name)
	check(hung > 0 and wrong.is_empty(), "A dark wood's %d crowns stay over its trees at every t: %s" % [hung, wrong.slice(0, 6)])

func levels_follow_size(window: MapWindow, filler: Node) -> void:
	var follow := DialFollow.new()
	var middle: Vector3 = window.global_transform * window.center(window.current)
	var spots: Dictionary[Vector3i, Color] = {}
	for piece: Array in filler.drawn_pieces():
		spots[spot_of(window.global_transform * (piece[1] as Transform3D).origin)] = piece[3]
	var word_own: String = GraphicsSettings.live_prop_detail()
	var coarse: Array[String] = []
	var product: Array[String] = []
	var ringed: int = 0
	var sized: int = 0
	var layers: Array[MultiMeshInstance3D] = []
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY], "near")
	for seen: Array in [[0.0, 36.0], [50.0, 36.0], [-90.0, 36.0], [0.0, 120.0], [30.0, 300.0]]:
		var focus: Vector3 = middle + Vector3(float(seen[0]), 0.0, 0.0)
		follow.follow(window, focus, seen[1], false)
		filler.build_all(window)
		layers = layers_of(filler)
		var zoom: float = DistanceDial.zoom_of(dial, seen[1], false)
		for layer: MultiMeshInstance3D in layers:
			var most: float = 0.0
			for pose: Transform3D in BatchPoses.of(layer):
				var at: Vector3 = layer.global_transform * pose.origin
				var data: Color = spots.get(spot_of(at), Color(0, 0, 1, 0))
				most = maxf(most, DistanceDial.size_at(dial, DistanceDial.t_at(dial, at, focus, zoom), data))
			var share: float = layer.get_meta(DrawReach.META_DIAL_SHARE, 1.0)
			var ring: float = layer.get_meta(DrawReach.META_RING_SHARE, 1.0)
			if share < most - 0.0005:
				coarse.append("%s at %s: %.3f for a size of %.3f" % [layer.name, seen, share, most])
			if not is_equal_approx(layer.lod_bias, float(layer.get_meta(DrawReach.META_OWN_BIAS)) * share * ring):
				product.append("%s at %s: %.3f" % [layer.name, seen, layer.lod_bias])
			sized += 1 if share < 0.999 else 0
			ringed += 1 if share < 0.999 and ring < 0.999 else 0
	check(not layers.is_empty() and sized > 0 and coarse.is_empty(), "The band's layers pick their level for no less than the size their trees are drawn at (%d of them sized): %s" \
		% [sized, coarse.slice(0, 6)])
	check(ringed > 0 and product.is_empty(), "A layer's level bias is its own scale x the dial's size x the far ring's factor (%d with both): %s" % [ringed, product.slice(0, 6)])
	var crowned: int = 0
	for view: Variant in window.views.values():
		for hung: MultiMeshInstance3D in WoodCrowns.batches(view as Node):
			if hung.has_meta(DialRanks.CUSTOM):
				crowned += 1 if is_equal_approx(hung.lod_bias, float(hung.get_meta(DrawReach.META_OWN_BIAS)) * float(hung.get_meta(DrawReach.META_DIAL_SHARE, 1.0))) \
					and float(hung.get_meta(DrawReach.META_DIAL_SHARE, 1.0)) < 1.0 else -1000
	check(crowned > 0, "The hung crowns follow with their trees: %d rooms" % crowned)
	follow.follow(window, middle, 300.0, true)
	filler.build_all(window)
	check(unsized(window, layers), "Through the eyes every batch has its own level again")
	follow.follow(window, middle, 300.0, false)
	filler.build_all(window)
	check(not unsized(window, layers), "and out of them the size's")
	var builds: int = filler.chunk_builds
	var digest: String = RoomTileKeys.dial_digest(window.catalogue)
	follow.levels_wanted = false
	follow.follow(window, middle, 300.0, false)
	filler.build_all(window)
	check(unsized(window, layers), "With the dial's levels off every batch has its own level")
	check(filler.chunk_builds == builds and RoomTileKeys.dial_digest(window.catalogue) == digest, "and neither the band nor the stored dressing is made anew for it")
	follow.levels_wanted = true
	follow.follow(window, middle, 300.0, false)
	check(not unsized(window, []), "and on again the size's")
	DistanceDial.use(window.catalogue, DistanceDial.with("saving", false))
	follow.follow(window, middle, 300.0, false)
	check(unsized(window, []) and every_rank_drawn(window), "With the dial's saving switched off every room's batch has its own level and draws every rank")
	DistanceDial.use(window.catalogue, dial)
	woken_rooms(window, follow, middle)
	ProjectSettings.set_setting("%s/%s" % [GraphicsSettings.SECTION, GraphicsSettings.PROPS_KEY], word_own)

func woken_rooms(window: MapWindow, follow: DialFollow, middle: Vector3) -> void:
	follow.follow(window, middle + Vector3(1000.0, 0.0, 0.0), 300.0, false)
	var rested: Array[String] = []
	for id: String in window.views.keys():
		if id != window.current:
			window.resting_pool.rest(window.views[id])
			window.erase_view(id)
			rested.append(id)
	follow.follow(window, middle, 36.0, false)
	var zoom: float = DistanceDial.zoom_of(dial, 36.0, false)
	var stale: int = 0
	var coarse: Array[String] = []
	for id: String in rested:
		var view: MapRoomView = window.resting_pool.resting[id]
		var before: Dictionary = {}
		for batch: MultiMeshInstance3D in dialled(view):
			before[batch] = float(batch.get_meta(DrawReach.META_DIAL_SHARE, 1.0))
		window.resting_pool.wake(id)
		for batch: MultiMeshInstance3D in before:
			var most: float = 0.0
			var poses: Array = BatchPoses.of(batch)
			for i: int in range(poses.size()):
				var data: Color = DialRanks.custom_at(batch, i)
				var foot: Vector3 = batch.global_transform * ((poses[i] as Transform3D) * DistanceDial.pivot_of(data))
				most = maxf(most, DistanceDial.size_at(dial, DistanceDial.t_at(dial, foot, middle, zoom), data))
			stale += 1 if float(before[batch]) < most - 0.0005 else 0
			if float(batch.get_meta(DrawReach.META_DIAL_SHARE, 1.0)) < most - 0.0005:
				coarse.append("%s of %s: for a size of %.3f" % [batch.name, id, most])
	check(stale > 0 and coarse.is_empty(), "A room woken from rest has the level of the size it is drawn at before the next count (%d batches rested coarser): %s" \
		% [stale, coarse.slice(0, 6)])

func dialled(view: Node) -> Array[MultiMeshInstance3D]:
	var batches: Array[MultiMeshInstance3D] = []
	for child: Node in view.get_children():
		if child is MultiMeshInstance3D and child.has_meta(DialRanks.CUSTOM):
			batches.append(child as MultiMeshInstance3D)
	return batches

func every_rank_drawn(window: MapWindow) -> bool:
	for view: Variant in window.views.values():
		for batch: MultiMeshInstance3D in dialled(view as Node):
			if batch.multimesh.visible_instance_count >= 0:
				return false
	return true

func layers_of(filler: Node) -> Array[MultiMeshInstance3D]:
	var layers: Array[MultiMeshInstance3D] = []
	for chunk: Vector2i in filler.chunks:
		for child: Node in filler.chunks[chunk].get_children():
			layers.append(child as MultiMeshInstance3D)
	return layers

func spot_of(at: Vector3) -> Vector3i:
	return Vector3i((at * 100.0).round())

func unsized(window: MapWindow, layers: Array) -> bool:
	var batches: Array = layers.duplicate()
	for view: Variant in window.views.values():
		batches.append_array(dialled(view as Node))
	return batches.all(func(batch: Node) -> bool: return is_equal_approx(float(batch.get_meta(DrawReach.META_DIAL_SHARE, 1.0)), 1.0))

func over_ground_min(batch: MultiMeshInstance3D, ground: Callable) -> float:
	var low: float = INF
	for pose: Transform3D in BatchPoses.of(batch):
		low = minf(low, float(ground.call(Vector3(pose.origin.x, 0.0, pose.origin.z))))
	return low

func layer_lines(filler: Node) -> PackedStringArray:
	var found: PackedStringArray = []
	for chunk: Vector2i in filler.chunks:
		for child: Node in filler.chunks[chunk].get_children():
			var layer := child as MultiMeshInstance3D
			if layer != null:
				found.append("%s %s %d %d %s" % [chunk, str(layer.get_meta("key", "")), layer.multimesh.instance_count,
					int(layer.get_meta(DialRanks.BASE, -1)), var_to_str(BatchPoses.of(layer))])
	found.sort()
	return found

func late_model_equals_early() -> void:
	var held := HeldReader.new()
	var was: KitLoad.Reader = KitLoad.reader
	KitLoad.reader = held
	KitLoad.mode = KitLoad.Mode.PLAY
	var made: Array = wood()
	var window := MapWindow.new()
	root.add_child(window)
	check_eq(BakedFixture.layout(made[0], made[1]), "", "the late model's made-up layout is baked")
	window.configure(made[0], made[1], "13")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	var filler: Node = window.map_filler
	filler.detail = "normal"
	filler.threaded = false
	filler.tree_shadows = "off"
	filler.set("_version", -1)
	filler.build_all(window)
	var standing: int = ModelMeshes.waiting()
	check(standing > 0, "the chunk was first drawn with stand-ins: %d meshes wait for their model" % standing)
	var all: Array = filler.chunks.keys()
	all.sort()
	for at: int in range(1, all.size(), 2):
		filler.free_chunk(all[at])
	filler.forget_asked()
	filler.threaded = true
	filler.set_process(false)
	filler.build_near(window, 1 << 20, false)
	check(filler.building(), "chunks without their model were asked on a worker before it came")
	held.done = true
	var polls: int = 0
	while (ModelMeshes.waiting() > 0 or KitLoad.pending() > 0 or KitLoad.in_flight() > 0) and polls < POLLS_MOST:
		KitLoad.poll()
		await process_frame
		polls += 1
	check_eq(ModelMeshes.waiting(), 0, "every model came")
	filler.set_process(true)
	var drawn_all: bool = await await_frames_until(func() -> bool: return not filler.building() and filler.chunks.size() == all.size())
	check(drawn_all, "every chunk was drawn again after its model came: %d of %d" % [filler.chunks.size(), all.size()])
	filler.threaded = false
	KitLoad.mode = KitLoad.Mode.OFFLINE
	KitLoad.reader = was
	var late: PackedStringArray = layer_lines(filler)
	var late_extras: int = filler.extra_count()
	filler.forget_meshes()
	ModelMeshes.forget("")
	filler.clear_chunks()
	filler.build_all(window)
	var early: PackedStringArray = layer_lines(filler)
	check(late_extras > 0 and late_extras == filler.extra_count(),
		"a chunk first drawn with stand-ins has the extra trees of one built with the models in: %d and %d" % [late_extras, filler.extra_count()])
	check(not early.is_empty() and late == early,
		"a chunk first drawn with stand-ins and renewed equals one built with the models in (%d and %d layers)" % [late.size(), early.size()])
	window.queue_free()
	await process_frame
