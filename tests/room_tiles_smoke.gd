# tier: fast
extends "res://tests/test_support.gd"

const PropPlan = preload("res://src/shared/rooms/prop_plan.gd")
const LayoutOrder = preload("res://tests/layout_order_smoke.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")
const NORMAL_NEAR: float = 0.03
const SHADE_NEAR: float = 1.0 / TileStore.UV2_STEPS
const POINT_NEAR: float = 0.5 / TileStore.QUANTUM + 1e-4
const ROOMS: Dictionary = {"1": "FIELD", "2": "ROAD", "3": "WATER", "4": "INDOORS", "5": "SHALLOW", "6": "CAVERN", "7": "FOREST", "8": "HILLS"}

const STOOD: Dictionary = {"5": {"lift": -0.75, "hidden": false}, "8": {"lift": 0.0, "hidden": true}}

var failed: bool = false
var catalogue: MapCatalogue
var overlay: MapOverlay

func _initialize() -> void: call_deferred("run")

func run() -> void:
	tile_priority_and_families()
	nearby_preparation()
	sparse_ground_batches()
	catalogue = MapCatalogue.new()
	var x: int = 0
	for id: String in ROOMS:
		LayoutOrder.add_room(catalogue, id, Vector3i(x, 0, 0), ROOMS[id])
		x += 2
	overlay = LayoutOrder.empty_overlay()
	LayoutSpaces.apply_spaces(catalogue.layout, {}, null, {})
	check_eq(BakedFixture.layout(catalogue, overlay), "", "the made-up map's layout is baked")
	check_eq(BakedFixture.ways(catalogue, overlay), "", "the fixture has baked edges and ways")
	var chosen: Dictionary = {}
	for id: String in ROOMS:
		chosen[id] = kind_of(ground_of(id))
	check(chosen.values().any(func(k: String) -> bool: return k.begins_with(GroundProducer.LAND))
		and chosen.values().any(func(k: String) -> bool: return k.begins_with(GroundProducer.WATER)), "land and water grounds are made: %s" % [chosen])
	var looks: Dictionary = {}
	for id: String in chosen:
		looks[id] = overlay.resolve(catalogue, id)
	looks["2"]["props"] = ["lamp", {"prop": "lamp", "at": [2.0, 3.0, 0.5]}]
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, id: String) -> Dictionary:
		return (looks.get(id, {}) as Dictionary).duplicate(true)
	columns_hold_changed_rooms()
	finds_change_the_facts()
	looks["4"]["props"] = ["house:shire@north", "bridge:stone", "torch"]
	looks["4"]["remove"] = ["list:torch#0"]
	looks["4"]["add"] = ["bridge_cross:rope"]
	looks["4"]["hand"] = ["cauldron:fire@west", "cauldron:fire@east"]
	round_trip(chosen, "room_tiles")
	own_data_moves_its_room_only(chosen.keys())
	local_dressing_keeps_its_stamp_between_storeys("7")
	land_bump_between_samples_moves_kept_tree("7", "8")
	land_reach_and_edge_cases("7", "8")
	appearance_edit("7")
	print("room_tiles_smoke: %s" % [chosen])
	print("room_tiles_smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func nearby_preparation() -> void:
	var offsets := PackedInt32Array([0, 0, 2, 4, 4, 5, 7])
	var rows := PackedInt32Array([10, 11, 12, 13, 20, 21, 22])
	check_eq(RoomFill.nearest_groups(offsets, rows, 3, 0.4), 2, "retain a populated neighbour after an empty tile")
	check_eq(offsets, PackedInt32Array([0, 0, 2, 2, 2, 3, 3]), "both tile ranges exclude the distant rows")
	check_eq(rows, PackedInt32Array([10, 11, 20]), "floor and dressing stay together")
	var record: Dictionary[String, Dictionary] = {"models": {DressingStore.OWN: {}, DressingStore.FEATURES: {}}}
	var bare := ReadyDressing.of(record, [], [], "light", {}, false, false)
	var restored := ReadyDressing.of(record, [], [], "light", {}, false, true)
	check(bare != null and bare.features == null and restored != null and restored.features != null, "features can return from the same record")

func tile_priority_and_families() -> void:
	var fill := RoomFill.new()
	var store := TileStore.new()
	fill.store = store
	var count: int = 41
	store.tile_rows.resize(count * TileStore.TILE_ROW)
	for tile: int in count:
		var at: int = TileStore.TILE_ROW * tile
		store.tile_rows.encode_u16(at, 65535 if tile % 7 == 0 else 0)
		store.tile_rows.encode_s16(at + 2, tile % 3 - 1)
		store.tile_rows.encode_s32(at + 4, tile % 5 - 2)
		store.tile_rows.encode_s32(at + 8, 2 - tile % 5)
	store.tile_rows.encode_s32(4, -2147483648)
	store.tile_rows.encode_s32(8, -2147483648)
	store.tile_rows.encode_s32(TileStore.TILE_ROW + 4, 2147483647)
	store.tile_rows.encode_s32(TileStore.TILE_ROW + 8, 2147483647)
	var ground: int = RoomTileKeys.GROUND
	var full: int = RoomTileKeys.TREES["full"]
	var light: int = RoomTileKeys.TREES["light"]
	var tiles: Array[int] = [3, 0, count, 3, 0xffffffff, 7, 40, 0, 3]
	var masks: Array[int] = [ground | full, 0, ground, ground | light, full | light, light, ground, full, ground | full | light]
	store.room_rows.resize(tiles.size() * TileStore.ROOM_ROW)
	for row: int in tiles.size():
		var at: int = TileStore.ROOM_ROW * row
		store.room_rows.encode_u32(at + 4, tiles[row])
		store.room_rows.encode_u16(at + 10, masks[row])
	var body: Object = BandBodies.native_if_wanted()
	if body != null:
		check(body.has_method(&"tile_order") and body.has_method(&"tile_groups"), "native tile preparation is present")
		if not body.has_method(&"tile_order") or not body.has_method(&"tile_groups"):
			return
	for home: int in [-1, count, 0, 1, 7, 3, 3]:
		var expected: Array[int] = []
		expected.assign(range(count))
		if home >= 0 and home < count:
			var place: Vector4i = fill.tile_place(home)
			expected.sort_custom(func(a: int, b: int) -> bool: return fill.tile_distance(a, place) < fill.tile_distance(b, place))
		var order := PackedInt32Array(expected)
		check_eq(fill.tile_order(home, null), order, "cached distances retain ties and signed extremes")
		if body != null:
			check_eq(Callable(body, &"tile_order").call(store.tile_rows, home), order, "native priority matches the engine including ties")
		for trees: int in [0, full, light]:
			var offsets := PackedInt32Array([0])
			var rows := PackedInt32Array()
			for family: int in [ground, trees]:
				for tile: int in order:
					for row: int in tiles.size():
						if tiles[row] == tile and masks[row] & family:
							rows.append(row)
					offsets.append(rows.size())
			check_eq(fill.tile_groups(order, trees, null), [offsets, rows], "script groups preserve room order and kit")
			if body != null:
				check_eq(Callable(body, &"tile_groups").call(store.room_rows, order, ground, trees), [offsets, rows], "native groups preserve every span and row")
		if home == 3:
			store.tile_rows.encode_s16(3 * TileStore.TILE_ROW + 2, -32768)
			tiles[0] = 9
			store.room_rows.encode_u32(4, tiles[0])
	if body != null:
		var group := Callable(body, &"tile_groups")
		var one := PackedInt32Array([0])
		check_eq(Callable(body, &"tile_order").call(store.tile_rows.slice(1), 0), PackedInt32Array(), "partial tile rejected")
		check_eq(group.call(store.room_rows.slice(1), one, ground, full), [], "partial room rejected")
		check_eq(group.call(store.room_rows, PackedInt32Array([0, 0]), ground, full), [], "repeated tile rejected")
		check_eq(group.call(store.room_rows, PackedInt32Array([-1]), ground, full), [], "invalid tile rejected")
		check_eq(group.call(PackedByteArray(), one, ground, full), [PackedInt32Array([0, 0, 0]), PackedInt32Array()], "tile with no rooms")

func sparse_ground_batches() -> void:
	var store := TileStore.new()
	var first: Dictionary[String, Variant] = {"part": "ground", "record": {"n": 1}}
	var second: Dictionary[String, Variant] = {"part": "ground", "record": {"n": 2}}
	var records: Dictionary[int, Array] = {60000: [var_to_bytes({"batches": [first, second]})], 1: [var_to_bytes({"batches": [first]})]}
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	var batches: Array[Array] = [[60000, 0, arrays], [60000, 1, arrays], [1, 0, arrays]]
	var whole: Dictionary[int, Variant] = {TileStore.KEYS: [["land", "water"], []], TileStore.GEOMETRY: {"records": records, "batches": batches}}
	var ranges: Dictionary[int, Vector2i] = RoomSink.batch_ranges(whole)
	check_eq(ranges.get(60000), Vector2i(0, 2), "a sparse slot spans both materials")
	for slot: int in [1, 60000, 2]:
		var indexed := RoomSink.from_tile(whole, slot, store, "", ranges)
		check_eq(indexed.batches, RoomSink.from_tile(whole, slot, store, "").batches, "indexed batches match full scan including missing slot")
	var other: Array = batches.pop_back()
	batches.insert(1, other)
	ranges = RoomSink.batch_ranges(whole)
	check(ranges.is_empty(), "separate runs require a full scan")
	var split := RoomSink.from_tile(whole, 60000, store, "", ranges)
	check_eq(split.batches.size(), 2, "both separate runs retained")
	if split.batches.size() == 2:
		check_eq(split.batches[0]["key"], "land", "first split material stays first")
		check_eq(split.batches[1]["record"], {"n": 2}, "second split record follows the first")
	batches.clear()
	check(RoomSink.from_tile(whole, 1, store, "", RoomSink.batch_ranges(whole)).batches.is_empty(), "room without any geometry")
	check_eq(store.faults, 0, "valid sparse records")

func local_dressing_keeps_its_stamp_between_storeys(id: String) -> void:
	var layout: MapLayout = catalogue.layout
	var previous: Dictionary = layout.places.local.duplicate()
	var at: Vector3i = layout.cell_of(id)
	var before: Dictionary = stamps_of([id])
	layout.places.local[id] = at + Vector3i(0, 0, 1)
	var after: Dictionary = stamps_of([id])
	check(layout.cell_of(id) != at, "the test room moved")
	layout.places.local.clear()
	layout.places.local.merge(previous)
	for kit: String in DressingStore.TREE_KITS:
		var key: String = id + "|trees." + kit
		check(before.has(key) and after.get(key) == before.get(key), "local dressing keeps its inputs when the room moves: " + kit)

func land_bump_between_samples_moves_kept_tree(edited: String, sibling: String) -> void:
	var layout: MapLayout = catalogue.layout
	var old_land: GroundLand = layout.ground.land
	var old_rows: WorldRows = layout.ground_rows
	var old_grounds: Dictionary = layout.grounds
	var copy_grounds: Dictionary = {}
	for rid: String in ROOMS:
		var rec: Dictionary = layout.ground_record(rid).duplicate(true)
		if rid == edited or rid == sibling:
			rec["S"] = true
		copy_grounds[rid] = rec
	var surf := WorldSurfaceScript.new()
	surf.west = -2
	surf.east = 18
	surf.south = -2
	surf.north = 2
	surf.width = surf.east - surf.west + 1
	surf.height = surf.north - surf.south + 1
	surf.owned = PackedByteArray()
	surf.owned.resize(surf.width * surf.height)
	surf.owned.fill(1)
	surf.owned_cells = surf.width * surf.height
	surf.loaded = true
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	surf.fine = Image.create(surf.width * per, surf.height * per, false, Image.FORMAT_RF)
	surf.cuts = Image.create(surf.width * per, surf.height * per, false, Image.FORMAT_R8)
	layout.ground_rows = null
	layout.grounds = copy_grounds
	layout.ground.hold(GroundLand.of_surface(surf))
	var knowledge := RecordingKnowledge.new()
	var first_e: Dictionary = RoomEmit.entry(catalogue, overlay, edited, knowledge, {}, {})
	var first_s: Dictionary = RoomEmit.entry(catalogue, overlay, sibling, knowledge, {}, {})
	var stored: Dictionary = {}
	for kit: String in DressingStore.TREE_KITS:
		stored[edited + "|trees." + kit] = first_e["families"]["trees." + kit]["stamp"]
		stored[sibling + "|trees." + kit] = first_s["families"]["trees." + kit]["stamp"]
	var flat_emit: PackedByteArray = first_e["families"]["trees.full"]["emit"]
	var kept_e: Dictionary = RoomEmit.entry(catalogue, overlay, edited, knowledge, stored, {})
	var kept_s: Dictionary = RoomEmit.entry(catalogue, overlay, sibling, knowledge, stored, {})
	for kit: String in DressingStore.TREE_KITS:
		check(not (kept_e["families"]["trees." + kit] as Dictionary).has("emit"), "unchanged land keeps %s trees.%s" % [edited, kit])
		check(not (kept_s["families"]["trees." + kit] as Dictionary).has("emit"), "unchanged land keeps %s trees.%s" % [sibling, kit])
	var cell: Vector3i = layout.cell_of(edited)
	var ox: int = (cell.x - surf.west) * per
	var oy: int = (surf.north - cell.y) * per
	for py: int in range(2, per - 2):
		for px: int in range(2, per - 2):
			if ((px + py) & 1) == 1:
				surf.fine.set_pixel(ox + px, oy + py, Color(2.5, 0.0, 0.0, 1.0))
	for k: int in [1, 3, 5]:
		surf.fine.set_pixel(ox, oy + k, Color(2.5, 0.0, 0.0, 1.0))
		surf.fine.set_pixel(ox + k, oy, Color(2.5, 0.0, 0.0, 1.0))
	for k: int in [2, 4, 6]:
		surf.fine.set_pixel(ox + per - 1, oy + k, Color(2.5, 0.0, 0.0, 1.0))
		surf.fine.set_pixel(ox + k, oy + per - 1, Color(2.5, 0.0, 0.0, 1.0))
	var moved_e: Dictionary = RoomEmit.entry(catalogue, overlay, edited, knowledge, stored, {})
	var moved_s: Dictionary = RoomEmit.entry(catalogue, overlay, sibling, knowledge, stored, {})
	var cold_e: Dictionary = RoomEmit.entry(catalogue, overlay, edited, knowledge, {}, {})
	for kit: String in DressingStore.TREE_KITS:
		var fam: Dictionary = moved_e["families"]["trees." + kit]
		check(fam.has("emit"), "a land bump between 5x5 samples remakes %s trees.%s" % [edited, kit])
		if fam.has("emit"):
			check_eq(fam["emit"], cold_e["families"]["trees." + kit]["emit"], "remade %s trees.%s matches cold run" % [edited, kit])
		check(not (moved_s["families"]["trees." + kit] as Dictionary).has("emit"), "a bump in %s keeps %s trees.%s" % [edited, sibling, kit])
	check(cold_e["families"]["trees.full"]["emit"] != flat_emit, "the land bump between 5x5 samples actually moves %s trees" % edited)
	var after_bump: Dictionary = {}
	for kit: String in DressingStore.TREE_KITS:
		after_bump[edited + "|trees." + kit] = cold_e["families"]["trees." + kit]["stamp"]
		after_bump[sibling + "|trees." + kit] = first_s["families"]["trees." + kit]["stamp"]
	surf.cuts.set_pixel(ox + 2, oy + 2, Color(float(LandCodecs.CUT_EAST) / 255.0, 0.0, 0.0, 1.0))
	var cut_e: Dictionary = RoomEmit.entry(catalogue, overlay, edited, knowledge, after_bump, {})
	var cut_s: Dictionary = RoomEmit.entry(catalogue, overlay, sibling, knowledge, after_bump, {})
	for kit: String in DressingStore.TREE_KITS:
		check((cut_e["families"]["trees." + kit] as Dictionary).has("emit"), "a cut bit change remakes %s trees.%s" % [edited, kit])
		check(not (cut_s["families"]["trees." + kit] as Dictionary).has("emit"), "a cut bit change in %s keeps %s trees.%s" % [edited, sibling, kit])
	layout.ground_rows = old_rows
	layout.grounds = old_grounds
	layout.ground.hold(old_land)

func check_recorded_reach_case(label: String, site: DressingSite, own: PackedByteArray, fine: Image,
		west: int, north: int, per: int, must_move: bool) -> void:
	var placed: Transform3D = site.land_placed
	var frozen: GroundHeight = site.land_frozen
	var cold_before: Dictionary = RoomEmit.dressing_family(site, own, "")
	var stored_stamp: String = str(cold_before["stamp"])
	var flat_emit: PackedByteArray = cold_before["emit"]
	var rec_mm: Variant = DressingSite.stored_reach(stored_stamp)
	check(rec_mm != null and int(rec_mm) > 0, "%s: stored stamp carries recorded reach (%s)" % [label, stored_stamp])
	if rec_mm == null:
		return
	var rec_reach: float = float(int(rec_mm)) / 1000.0
	var spy: Dictionary = {"reach": -1.0, "pt": Vector3.ZERO}
	var orig_ground: Callable = site.ground
	var orig_heights: Callable = site.heights
	site.ground = func(local: Vector3) -> float:
		var d: float = maxf(absf(local.x), absf(local.z))
		if d > float(spy["reach"]):
			spy["reach"] = d
			spy["pt"] = local
		return float(orig_ground.call(local))
	site.heights = func(points: PackedVector3Array) -> PackedFloat64Array:
		for pt: Vector3 in points:
			var d: float = maxf(absf(pt.x), absf(pt.z))
			if d > float(spy["reach"]):
				spy["reach"] = d
				spy["pt"] = pt
		return orig_heights.call(points)
	site.place()
	site.ground = orig_ground
	site.heights = orig_heights
	var true_reach: float = float(spy["reach"])
	var furthest_pt: Vector3 = spy["pt"]
	check(rec_reach >= true_reach and rec_reach <= true_reach + 0.002,
		"%s: recorded reach (%.4f) matches actual furthest land read (%.4f)" % [label, rec_reach, true_reach])
	var kept_flat: Dictionary = RoomEmit.dressing_family(site, own, stored_stamp)
	check(not kept_flat.has("emit"), "%s: unchanged land keeps row" % label)
	for bad_stamp: String in ["", "noreachhex0123456789abcd", "bad:0123456789abcdef", "-1:0123456789abcdef", "1.5:0123456789abcdef"]:
		var redone_bad: Dictionary = RoomEmit.dressing_family(site, own, bad_stamp)
		check(redone_bad.has("emit"), "%s: unreadable stored reach (%s) redoes row" % [label, bad_stamp])
	var fp_world: Vector3 = placed * furthest_pt
	var fp_e: float = fp_world.x / Grid.SIZE
	var fp_n: float = -fp_world.z / Grid.SIZE
	var px_f: float = (fp_e - (float(west) - 0.5)) * float(per) - 0.5
	var py_f: float = ((float(north) + 0.5) - fp_n) * float(per) - 0.5
	var fp_px: int = clampi(floori(px_f) + (1 if px_f - floor(px_f) > 1e-4 else 0), 0, fine.get_width() - 1)
	var fp_py: int = clampi(floori(py_f), 0, fine.get_height() - 1)
	fine.set_pixel(fp_px, fp_py, Color(-5.0, 0.0, 0.0, 1.0))
	var in_kept: Dictionary = RoomEmit.dressing_family(site, own, stored_stamp)
	var in_cold: Dictionary = RoomEmit.dressing_family(site, own, "")
	check(in_kept.has("emit"), "%s: changing furthest real-read pixel (%d,%d) redoes row" % [label, fp_px, fp_py])
	if in_kept.has("emit"):
		check_eq(in_kept["emit"], in_cold["emit"], "%s: redone row equals cold run" % label)
	if must_move:
		check(in_cold["emit"] != flat_emit, "%s: changing furthest real-read pixel really changes the row" % label)
	fine.set_pixel(fp_px, fp_py, Color(0.0, 0.0, 0.0, 1.0))
	var win: Rect2i = DressingSite.land_window(frozen, placed, rec_reach)
	var out_x: int = mini(win.end.x, fine.get_width() - 1)
	var out_y: int = clampi(win.position.y + win.size.y / 2, 0, fine.get_height() - 1)
	if out_x >= win.end.x:
		fine.set_pixel(out_x, out_y, Color(-5.0, 0.0, 0.0, 1.0))
		var out_kept: Dictionary = RoomEmit.dressing_family(site, own, stored_stamp)
		check(not out_kept.has("emit"), "%s: changing pixel just outside recorded window keeps row" % label)
		fine.set_pixel(out_x, out_y, Color(0.0, 0.0, 0.0, 1.0))

func land_reach_and_edge_cases(edited: String, sibling: String) -> void:
	var layout: MapLayout = catalogue.layout
	var old_land: GroundLand = layout.ground.land
	var old_rows: WorldRows = layout.ground_rows
	var old_grounds: Dictionary = layout.grounds
	var old_rule: Callable = overlay.look_rule
	var copy_grounds: Dictionary = {}
	for rid: String in ROOMS:
		var rec: Dictionary = layout.ground_record(rid).duplicate(true)
		if rid == edited or rid == sibling:
			rec["S"] = true
		copy_grounds[rid] = rec
	var surf := WorldSurfaceScript.new()
	surf.west = -4
	surf.east = 22
	surf.south = -4
	surf.north = 4
	surf.width = surf.east - surf.west + 1
	surf.height = surf.north - surf.south + 1
	surf.owned = PackedByteArray()
	surf.owned.resize(surf.width * surf.height)
	surf.owned.fill(1)
	surf.owned_cells = surf.width * surf.height
	surf.loaded = true
	var per: int = WorldSurfaceScript.FINE_PER_CELL
	surf.fine = Image.create(surf.width * per, surf.height * per, false, Image.FORMAT_RF)
	surf.cuts = Image.create(surf.width * per, surf.height * per, false, Image.FORMAT_R8)
	layout.ground_rows = null
	layout.grounds = copy_grounds
	layout.ground.hold(GroundLand.of_surface(surf))
	overlay.look_rule = func(ov: MapOverlay, map: MapCatalogue, id: String) -> Dictionary:
		var res: Dictionary = old_rule.call(ov, map, id)
		if id == edited:
			res["canopy"] = 1.0
			res["tree_height"] = [16.0, 20.0]
		elif id == sibling:
			res["variant"] = 1
		return res
	var knowledge := RecordingKnowledge.new()
	var rf_e: RoomFloor = RoomFloor.of(catalogue, overlay, edited, knowledge)
	var own_e: PackedByteArray = RoomTileKeys.overlay_digest(catalogue, overlay, edited)
	var deep_site: DressingSite = DressingSite.of(catalogue, overlay, edited, rf_e.facts, false)
	check_recorded_reach_case("deep_forest", deep_site, own_e, surf.fine, surf.west, surf.north, per, true)
	var light_site: DressingSite = DressingSite.of(catalogue, overlay, edited, rf_e.facts, true)
	check_recorded_reach_case("light_kit", light_site, own_e, surf.fine, surf.west, surf.north, per, false)
	var wood_site: DressingSite = DressingSite.of(catalogue, overlay, edited, rf_e.facts, false)
	wood_site.deep = false
	wood_site.canopy_tier = Canopy.CLOSED
	wood_site.wood = true
	check_recorded_reach_case("closed_wood", wood_site, own_e, surf.fine, surf.west, surf.north, per, false)
	var lone_site: DressingSite = DressingSite.of(catalogue, overlay, edited, rf_e.facts, false)
	lone_site.deep = false
	lone_site.wood = false
	lone_site.stand = "none"
	lone_site.canopy_tier = Canopy.LONE
	lone_site.one_tree = true
	check_recorded_reach_case("lone_tree", lone_site, own_e, surf.fine, surf.west, surf.north, per, false)
	var dial_site: DressingSite = DressingSite.of(catalogue, overlay, edited, rf_e.facts, false)
	dial_site.on_dial = true
	check(DistanceDial.on(dial_site.dial), "dial_extras case has DistanceDial enabled")
	check_recorded_reach_case("dial_extras", dial_site, own_e, surf.fine, surf.west, surf.north, per, false)
	var rf_s: RoomFloor = RoomFloor.of(catalogue, overlay, sibling, knowledge)
	var own_s: PackedByteArray = RoomTileKeys.overlay_digest(catalogue, overlay, sibling)
	var boulder_site: DressingSite = DressingSite.of(catalogue, overlay, sibling, rf_s.facts, false)
	boulder_site.massif = false
	boulder_site.terrain = "MOUNTAINS"
	check_recorded_reach_case("boulder_group", boulder_site, own_s, surf.fine, surf.west, surf.north, per, false)
	var frozen: GroundHeight = layout.ground.frozen()
	var placed: Transform3D = RectIndex.room_transform(layout, edited)
	var reach: float = maxf(deep_site.read_box[0], 14.0)
	var win: Rect2i = DressingSite.land_window(frozen, placed, reach)
	var mid_y: int = win.position.y + win.size.y / 2
	var rotated: Transform3D = Transform3D(Basis(Vector3.UP, PI * 0.25), placed.origin)
	var rot_win: Rect2i = DressingSite.land_window(frozen, rotated, reach)
	check(rot_win.size.x > win.size.x and rot_win.size.y > win.size.y, "a 45-degree turned room widens its land window")
	var rot_before: PackedByteArray = DressingSite.land_digest(frozen, rotated, reach)
	surf.fine.set_pixel(rot_win.end.x - 1, mid_y, Color(1.5, 0.0, 0.0, 1.0))
	var rot_after: PackedByteArray = DressingSite.land_digest(frozen, rotated, reach)
	check(rot_after != rot_before, "a pixel inside a turned room's corner changes its digest")
	surf.fine.set_pixel(rot_win.end.x - 1, mid_y, Color(0.0, 0.0, 0.0, 1.0))
	surf.cuts = Image.create(surf.width * per - 4, surf.height * per - 4, false, Image.FORMAT_R8)
	layout.ground.hold(GroundLand.of_surface(surf))
	var cut_frozen: GroundHeight = layout.ground.frozen()
	var cut_before: PackedByteArray = DressingSite.land_digest(cut_frozen, placed, reach)
	var cut_pt := Vector2i(mini(win.position.x + 2, surf.cuts.get_width() - 1), mini(win.position.y + 2, surf.cuts.get_height() - 1))
	surf.cuts.set_pixel(cut_pt.x, cut_pt.y, Color(float(LandCodecs.CUT_SOUTH) / 255.0, 0.0, 0.0, 1.0))
	var cut_after: PackedByteArray = DressingSite.land_digest(cut_frozen, placed, reach)
	check(cut_after != cut_before, "a cut change in a smaller cuts image still changes land_digest")
	var edge_surf := WorldSurfaceScript.new()
	var cell: Vector3i = layout.cell_of(edited)
	edge_surf.west = cell.x
	edge_surf.east = cell.x + 1
	edge_surf.south = cell.y
	edge_surf.north = cell.y + 1
	edge_surf.width = 2
	edge_surf.height = 2
	edge_surf.owned = PackedByteArray([1, 1, 1, 1])
	edge_surf.owned_cells = 4
	edge_surf.loaded = true
	edge_surf.fine = Image.create(2 * per, 2 * per, false, Image.FORMAT_RF)
	edge_surf.cuts = Image.create(2 * per, 2 * per, false, Image.FORMAT_R8)
	layout.ground.hold(GroundLand.of_surface(edge_surf))
	var edge_frozen: GroundHeight = layout.ground.frozen()
	var edge_win: Rect2i = DressingSite.land_window(edge_frozen, placed, reach)
	check(edge_win.size.x == 2 * per and edge_win.size.y == 2 * per, "room at the land edge clamps window instead of shrinking (%s)" % [edge_win])
	var edge_before: PackedByteArray = DressingSite.land_digest(edge_frozen, placed, reach)
	edge_surf.fine.set_pixel(per / 2, per / 2, Color(3.0, 0.0, 0.0, 1.0))
	var edge_after: PackedByteArray = DressingSite.land_digest(edge_frozen, placed, reach)
	check(edge_after != edge_before, "pixel change inside an edge room's clamped window changes land_digest")
	var bump: Dictionary = {"hit": 0.0}
	var sampler_land := GroundLand.new()
	sampler_land.source = GroundHeight.Source.SAMPLER
	sampler_land.sampler = func(i: int, j: int) -> float:
		return float(bump["hit"]) if i == cell.x + 1 and j == cell.y else 0.0
	layout.ground.hold(sampler_land)
	var samp_frozen: GroundHeight = layout.ground.frozen()
	var samp_before: PackedByteArray = DressingSite.land_digest(samp_frozen, placed, reach)
	bump["hit"] = 2.0
	var samp_after: PackedByteArray = DressingSite.land_digest(samp_frozen, placed, reach)
	check(samp_after != samp_before, "SAMPLER cell change inside reach changes land_digest")
	overlay.look_rule = old_rule
	layout.ground_rows = old_rows
	layout.grounds = old_grounds
	layout.ground.hold(old_land)

func stamps_of(ids: Array) -> Dictionary:
	var knowledge := RecordingKnowledge.new()
	var out: Dictionary = {}
	for id: String in ids:
		var room: Dictionary = RoomEmit.entry(catalogue, overlay, id, knowledge, {}, {})
		for family: String in room.get("families", {}):
			out[id + "|" + family] = room["families"][family]["stamp"]
	return out

func own_data_moves_its_room_only(ids: Array) -> void:
	var before: Dictionary = stamps_of(ids)
	var looks: Dictionary = {}
	for id: String in ids:
		looks[id] = overlay.resolve(catalogue, id)
	var edited: String = str(ids[0])
	(looks[edited] as Dictionary)["note"] = "one room's own data edited"
	var rule_was: Callable = overlay.look_rule
	overlay.look_rule = func(_overlay: MapOverlay, _map: MapCatalogue, id: String) -> Dictionary:
		return (looks.get(id, {}) as Dictionary).duplicate(true)
	var after: Dictionary = stamps_of(ids)
	overlay.look_rule = rule_was
	check_eq(after.keys(), before.keys(), "an overlay edit keeps the rooms' families")
	for key: String in before:
		if key.begins_with(edited + "|") and not key.ends_with("|props"):
			check(after[key] != before[key], "%s: the edited room's family is produced again (its stamp holds its own data)" % key)
		else:
			check_eq(after[key], before[key], "%s: another room's family keeps its stamp" % key)

static func kind_of(built: Dictionary) -> String:
	if built["sink"] == null:
		return ""
	var batches: Array[Dictionary] = (built["sink"] as RoomSink).of_part(RoomSink.GROUND)
	if batches.size() != 1:
		return ""
	var batch: Dictionary = batches[0]
	var record: Dictionary = batch["record"]
	var lifted: bool = absf((record["transform"] as Transform3D).origin.y) > 0.001
	return "%s%s%s%s" % [batch["key"], "+relief" if bool(record["relief"]) else "", "+lift" if lifted else "",
		"+hidden" if bool(record["hidden"]) else ""]

func ground_of(id: String) -> Dictionary:
	var view: MapRoomView = begin_view(id)
	view.build_next_piece()
	var out: Dictionary = {"sink": view.room_sink, "nodes": nodes_of(view)}
	view.get_parent().remove_child(view)
	view.free()
	return out

func begin_view(id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.begin_build(catalogue, overlay, id)
	return view

class Contrary extends WayKnowledge:
	func way_unknown(_map: MapCatalogue, _id: String, _direction: String) -> bool:
		return true

	func vertical_way_hidden(_map: MapCatalogue, _id: String, _direction: String) -> bool:
		return true

	func way_shown(_map: MapCatalogue, _from: String, _to: String, _direction: String) -> bool:
		return false

	func sees_room(_map: MapCatalogue, _id: String) -> bool:
		return false

func round_trip(chosen: Dictionary, name: String) -> void:
	catalogue.set_meta(RoomTiles.META, TileStore.new())
	var made: Dictionary = {}
	var folder: String = ProjectSettings.globalize_path(test_path(name))
	DirAccess.make_dir_recursive_absolute(folder)
	for stale: String in DirAccess.get_files_at(folder):
		DirAccess.remove_absolute(folder.path_join(stale))
	var rooms: Array = []
	var knowledge := RecordingKnowledge.new()
	for id: String in chosen:
		made[id] = ground_of(id)
		var room: Dictionary = RoomEmit.entry(catalogue, overlay, id, knowledge, {}, {})
		check(not room.is_empty() and (room["families"] as Dictionary).has(RoomEmit.GROUND), "%s (%s): the bake's producer emits the room" % [id, chosen[id]])
		if STOOD.has(id):
			stand_otherwise(made[id], room["families"][RoomEmit.GROUND], STOOD[id])
		rooms.append(room)
	var emit: FileAccess = FileAccess.open(folder.path_join("shard_0_000000.emit"), FileAccess.WRITE)
	emit.store_buffer(var_to_bytes(rooms))
	emit.close()
	var dial: FileAccess = FileAccess.open(folder.path_join("shard_0.dial"), FileAccess.WRITE)
	dial.store_string(RoomTileKeys.dial_digest(catalogue))
	dial.close()
	var order_file: FileAccess = FileAccess.open(folder.path_join("shard_0.order"), FileAccess.WRITE)
	order_file.store_buffer(catalogue.room_table.order_bytes())
	order_file.close()
	var output: Array = []
	var looks: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		looks[id] = {"look": overlay.resolve(catalogue, id)}
	var rows_path: String = BakedFixture.rows_file(BakedRooms.NAME, {"rooms": looks})
	var code: int = OS.execute("python3", [ProjectSettings.globalize_path("res://tests/room_tiles_sample.py"), folder, rows_path], output, true)
	check_eq(code, 0, "the room tiles steps put, pack and export the producer's rooms: %s" % str(output))
	var store: TileStore = TileStore.read(folder.path_join("room_tiles.bin"))
	catalogue.set_meta(RoomTiles.META, store)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	fill_keeps_every_tile(store, chosen, policy)
	check_prop_demand(RoomFill.of(catalogue), rows_path)
	var damaged: PackedByteArray = FileAccess.get_file_as_bytes(store.path)
	if not damaged.is_empty():
		damaged[damaged.size() - 1] ^= 1
		var copy_path: String = folder.path_join("corrupt.bin")
		var copy: FileAccess = FileAccess.open(copy_path, FileAccess.WRITE)
		copy.store_buffer(damaged)
		copy.close()
		var fallback: TileStore = TileStore.read(copy_path)
		check(fallback.prop_preload.is_empty() and fallback.room_count() == store.room_count(),
			"damaged preload bytes leave the room index usable")
	for id: String in chosen:
		check(RoomTiles.sink_of(catalogue, id, overlay, policy) != null, "%s (%s) is read from the room tiles store" % [id, chosen[id]])
		var row: int = store.room_row(id)
		if row >= 0 and not store.room_asks(row).is_empty():
			check(RoomTiles.sink_of(catalogue, id, overlay, Contrary.new()) == null, "%s (%s): a player who knows otherwise produces the room" % [id, chosen[id]])
		var stored: Dictionary = ground_of(id)
		same_ground(id, chosen[id], made[id], stored)
		var sink: RoomSink = stored["sink"]
		check_eq(sink.prop_plan, RoomEmit.prop_plan(catalogue, overlay, id), "%s: static prop placements survive packing" % id)
		if name == "room_tiles" and id == "2":
			check_slots(sink.prop_plan, id)
	catalogue.set_meta(RoomTiles.META, TileStore.new())

class DemandProbe:
	extends PropsAhead

	func houses() -> Array:
		return _houses.keys()

	func bridges() -> Array:
		return _arched.keys()

	func wants(name: String) -> bool:
		return _wanted.has(name)

	func prefabs() -> Array:
		return _to_make

	func models() -> PackedStringArray:
		return _to_model

func check_prop_demand(fill: RoomFill, rows_path: String) -> void:
	var ahead := DemandProbe.new()
	ahead.plan(catalogue, overlay)
	check(not ahead.collect_some(0, fill), "demand collection yields between rooms")
	check(ahead.collect_some(-1, fill), "the remaining demand is collected")
	check_eq(ahead.live_rooms, 0, "an unchanged room reads only packed demand")
	var row: int = fill.store.room_row("4")
	var geometry: Dictionary = TypedRead.dict(fill.tile_of_room(row), TileStore.GEOMETRY)
	var slots: Array = TypedRead.arr(TypedRead.dict(geometry, &"records"), fill.store.room_index(row))
	check_eq(slots[RoomTileKeys.DEMAND_SLOT], PackedStringArray(["house:shire", "bridge_cross:rope", "cauldron:fire", "cauldron:fire"]),
		"removed and replaced props stay out, sides drop out of demand and repeated requirements keep their order")
	var poses: PackedByteArray = slots[RoomTileKeys.PROPS_SLOT]
	check(poses.is_empty(), "a room without static poses can still demand props")
	check(ahead.houses().has("town|cauldron") and ahead.houses().has("smial|hobbit_dome_hole"), "town and smial models remain live")
	check(ahead.wants("bridge_cross|rope"), "the bridge is resolved at its room")
	var direct := DemandProbe.new()
	direct.plan(catalogue, overlay)
	direct.collect_some(-1)
	compare_demand(ahead, direct)
	var changed := MapOverlay.new()
	changed.look_rule = func(_overlay: MapOverlay, map: MapCatalogue, id: String) -> Dictionary:
		if id == "4":
			return {"props": ["torch"]}
		if id == "6":
			return {"props": ["cauldron"]}
		return overlay.resolve(map, id)
	var edited := DemandProbe.new()
	edited.plan(catalogue, changed)
	edited.collect_some(-1, fill)
	check_eq(edited.live_rooms, 2, "only changed rooms, including the first prop in an empty room, resolve live")
	check(not edited.wants("bridge_cross|rope") and not edited.houses().has("smial|hobbit_dome_hole"), "removed bridge and house leave the plan")
	var current := DemandProbe.new()
	current.plan(catalogue, changed)
	current.collect_some(-1)
	compare_demand(edited, current)
	var original: BakedRooms = BakedRooms.of(catalogue)
	var paired := BakedRooms.new()
	paired.read(rows_path)
	BakedRooms.hold(catalogue, paired)
	var standard := MapOverlay.new()
	standard.looks = BakedRooms.looks(catalogue)
	check(RoomTiles.matching_looks(catalogue, standard, fill.store), "the file read by Godot matches the exported room digest")
	var fast := DemandProbe.new()
	fast.plan(catalogue, standard)
	fast.collect_some(-1, fill)
	check(fast.used_manifest, "the paired table uses the aggregate prop manifest")
	check_eq(fast.live_rooms, 0, "the paired table supplies demand for every room")
	compare_demand(fast, direct)
	var manifest: Dictionary = fill.store.prop_preload
	fill.store.prop_preload = {"order": "changed", "events": []}
	var reordered := DemandProbe.new()
	reordered.plan(catalogue, standard)
	reordered.collect_some(-1, fill)
	check(not reordered.used_manifest, "a different catalogue order uses per-room demand")
	compare_demand(reordered, direct)
	fill.store.prop_preload = manifest
	var rooms: Dictionary = {}
	for id: String in catalogue.room_table.ids():
		rooms[id] = {"look": changed.resolve(catalogue, id)}
	var replacement := BakedRooms.new()
	replacement.read(BakedFixture.rows_file(BakedRooms.NAME, {"rooms": rooms}))
	BakedRooms.hold(catalogue, replacement)
	var folder: String = catalogue.bake_folder
	var old_path: String = fill.store.path
	catalogue.bake_folder = test_path("room_tile_pair")
	fill.store.path = MapBake.in_map(catalogue, BakeFolder.ROOM_TILES)
	replacement.rows.path = WorldPack.twin_of(MapBake.in_map(catalogue, BakedRooms.NAME))
	var swapped := MapOverlay.new()
	swapped.looks = BakedRooms.looks(catalogue)
	var stale := DemandProbe.new()
	stale.plan(catalogue, swapped)
	stale.collect_some(-1, fill)
	compare_demand(stale, current)
	check(stale.live_rooms >= 2, "a different table invalidates stale demand including empty slots")
	fill.store.path = old_path
	catalogue.bake_folder = folder
	BakedRooms.hold(catalogue, original)

func compare_demand(actual: DemandProbe, direct: DemandProbe) -> void:
	check_eq(actual.prefabs(), direct.prefabs(), "prefab order and named models match the overlay")
	check_eq(actual.models(), direct.models(), "model order matches the overlay")
	check_eq(actual.bridges(), direct.bridges(), "bridge profiles match the overlay")
	check_eq(actual.houses(), direct.houses(), "house order matches the overlay")
	check_eq(actual.instances, direct.instances, "repeated requirements count every instance")

func stand_otherwise(made: Dictionary, family: Dictionary, stood: Dictionary) -> void:
	var emitted: Dictionary = bytes_to_var(family["emit"])
	var held: Dictionary = bytes_to_var(emitted["record"])
	for row: Dictionary in held["batches"]:
		stand_record(row["record"], stood)
	emitted["record"] = var_to_bytes(held)
	family["emit"] = var_to_bytes(emitted)
	for batch: Dictionary in (made["sink"] as RoomSink).of_part(RoomSink.GROUND):
		stand_record(batch["record"], stood)
	for node: Dictionary in made["nodes"]:
		node["transform"] = (node["transform"] as Transform3D).translated(Vector3.UP * float(stood["lift"]))
		node["visible"] = not bool(stood["hidden"])

static func stand_record(record: Dictionary, stood: Dictionary) -> void:
	record["transform"] = (record["transform"] as Transform3D).translated(Vector3.UP * float(stood["lift"]))
	record["hidden"] = bool(stood["hidden"])

func fill_keeps_every_tile(store: TileStore, chosen: Dictionary, policy: DiscoveryPolicy) -> void:
	var fill: RoomFill = RoomFill.of(catalogue)
	check(fill.store == store, "the fill reads the store the catalogue holds")
	var lazy := RoomFill.new()
	lazy.store = store
	switch_env(PerformanceSwitches.PREPARE_WORLD, "0")
	switch_env(PerformanceSwitches.PREPARE_WALL_FACTS, "0")
	switch_env(PerformanceSwitches.PREPARE_PIECES, "0")
	switch_env(PerformanceSwitches.PREPARE_FACES, "0")
	switch_env(PerformanceSwitches.PREPARE_PROPS, "0")
	lazy.start(catalogue, overlay, str(chosen.keys()[0]))
	lazy.fill_now()
	check(lazy.ready() and lazy.floors_made == 0 and lazy.dressings_made == 0 and lazy.closures_made == 0 and lazy.pieces_made == 0,
		"switched off, the fill reads the tiles and prepares nothing ahead")
	fill_makes_the_pieces(store, str(chosen.keys()[0]))
	fill_waits_only_for_models_that_come(store, str(chosen.keys()[0]))
	var walls_only := RoomFill.new()
	walls_only.store = store
	switch_env(PerformanceSwitches.PREPARE_WALL_FACTS, "1")
	walls_only.start(catalogue, overlay, str(chosen.keys()[0]))
	walls_only.fill_now()
	check(walls_only.closures_made > 0 and walls_only.floors_made == 0, "the walls' facts are prepared by their own switch")
	switch_env(PerformanceSwitches.PREPARE_WALL_FACTS, "0")
	switch_env(PerformanceSwitches.PREPARE_WORLD, "1")
	var floors_only := RoomFill.new()
	floors_only.store = store
	floors_only.start(catalogue, overlay, str(chosen.keys()[0]))
	floors_only.fill_now()
	check(floors_only.floors_made > 0 and floors_only.closures_made == 0, "the whole world prepared leaves the walls' facts to the room's build")
	check(floors_only.faces_made == 0 and floors_only.face_rows(str(chosen.keys()[0]), 0, Transform3D.IDENTITY, {}, {}) == null,
		"with the faces' switch off, the room's build makes its rock faces")
	switch_env(PerformanceSwitches.PREPARE_FACES, "1")
	var faces := RoomFill.new()
	faces.store = store
	faces.start(catalogue, overlay, str(chosen.keys()[0]))
	faces.fill_now()
	switch_env(PerformanceSwitches.PREPARE_FACES, "0")
	check(faces.ready() and faces.prepare_faces and faces.floors_made > 0, "the rock faces are made with the whole world, by their own switch")
	check_eq(faces.face_misses, 0, "nothing asked the faces' rows before a room was built")
	var id_built: String = str(chosen.keys()[0])
	fill_changes_tree_kit(store, id_built)
	var produced: int = floors_only.closures_produced
	floors_only.shell_facts(catalogue, overlay, id_built, null)
	floors_only.shell_facts(catalogue, overlay, id_built, null)
	check_eq(floors_only.closures_produced, produced + 2, "with the walls' facts off, the room's build makes them each time")
	switch_env(PerformanceSwitches.PREPARE_WALL_FACTS, "1")
	fill.start(catalogue, overlay, str(chosen.keys()[0]))
	fill.fill_now()
	switch_env(PerformanceSwitches.PREPARE_WORLD, "")
	switch_env(PerformanceSwitches.PREPARE_WALL_FACTS, "")
	switch_env(PerformanceSwitches.PREPARE_PIECES, "")
	switch_env(PerformanceSwitches.PREPARE_FACES, "")
	switch_env(PerformanceSwitches.PREPARE_PROPS, "")
	check(fill.ready(), "the fill reads every tile and makes every floor")
	check(fill.tile_count() > 0, "the store holds tiles")
	for at: int in fill.tile_count():
		check(not fill.tile(at).is_empty(), "tile %d is held in memory" % at)
	for id: String in chosen:
		var sink: RoomSink = RoomTiles.sink_of(catalogue, id, overlay, policy)
		if sink == null:
			continue
		var grounds: Array[Dictionary] = sink.of_part(RoomSink.GROUND)
		check_eq(sink.floors.size(), grounds.size(), "%s: every ground batch has a ready floor" % id)
		var again: RoomSink = RoomTiles.sink_of(catalogue, id, overlay, policy)
		for k: int in mini(sink.floors.size(), again.floors.size()):
			var record: Dictionary = grounds[k]["record"]
			var unseen: bool = bool(record.get("hidden", false)) and not bool(record.get("relief", false))
			check((sink.floors[k] == null) == unseen, "%s: a flat hidden floor has no mesh, every other floor has one" % id)
			check(sink.floors[k] == again.floors[k], "%s: a floor is made once and kept" % id)
			check(sink.floors[k] == null or sink.floors[k].get_surface_count() <= 1, "%s: a floor is one surface at most" % id)
	fill_makes_every_dressing(fill, chosen, policy)
	fill_prepares_shell_facts(fill, chosen, policy)
	catalogue.set_meta(RoomTiles.META, TileStore.new())
	check(RoomFill.of(catalogue) != fill, "a new store gets a new fill")
	catalogue.set_meta(RoomTiles.META, store)

func fill_makes_the_pieces(store: TileStore, near: String) -> void:
	var pieces := RoomFill.new()
	pieces.store = store
	switch_env(PerformanceSwitches.PREPARE_PIECES, "1")
	pieces.start(catalogue, overlay, near)
	pieces.fill_now()
	switch_env(PerformanceSwitches.PREPARE_PIECES, "0")
	check(pieces.ready() and pieces.pieces_made >= WallPieces.PIECES.size() * BakedRooms.PIECE_LOOKS.size() and pieces.floors_made == 0,
		"the side pieces are made by their own switch, every wall piece of every look among them")
	for look: String in BakedRooms.PIECE_LOOKS:
		for piece: String in WallPieces.PIECES:
			var first: Mesh = WallPieces.mesh(piece, look)
			check(is_same(first, WallPieces.mesh(piece, look)), "wall piece %s of %s is made once and kept" % [piece, look])
	var gate: Mesh = WayObject.gate_mesh(2.0, 1.5)
	check(is_same(gate, WayObject.gate_mesh(2.0, 1.5)), "a gate leaf of one size is made once and kept")
	for kind: String in CaveFormations.SHAPES:
		check(is_same(pieces.formation(kind), pieces.formation(kind)), "the cave formation %s is made once and kept" % kind)

func fill_waits_only_for_models_that_come(store: TileStore, near: String) -> void:
	var was: KitLoad.Mode = KitLoad.mode
	switch_env(PerformanceSwitches.PREPARE_PIECES, "1")
	for mode: KitLoad.Mode in [KitLoad.Mode.OFFLINE, KitLoad.Mode.PLAY]:
		KitLoad.mode = mode
		var fill := RoomFill.new()
		fill.store = store
		fill.start(catalogue, overlay, near)
		var deadline: int = Time.get_ticks_msec() + 30000
		while not fill.ready() and fill.kit_waits == 0 and Time.get_ticks_msec() < deadline:
			fill.step(-1)
			OS.delay_msec(1)
		if mode == KitLoad.Mode.OFFLINE:
			check(fill.ready() and fill.kit_waits == 0, "where models are read on demand the fill ends frame by frame, with no models step to wait for")
		else:
			check(not fill.ready() and fill.kit_waits == 1, "where the models step runs the fill waits for it")
			fill.fill_now()
	KitLoad.mode = was
	switch_env(PerformanceSwitches.PREPARE_PIECES, "0")

func switch_env(key: String, word: String) -> void:
	OS.set_environment(str(PerformanceSwitches.row(key)["env"]), word)

func flat_facts(walls: RoomWalls) -> String:
	return var_to_str([walls.sides, walls.floor, walls.own, walls.toward, walls.deck_ways])

func walls_answer(fill: RoomFill, ids: Array, when: String, map: MapCatalogue = catalogue) -> void:
	for id: String in ids:
		if map.drawn(id):
			check_eq(flat_facts(fill.shell_facts(map, overlay, id, null)), flat_facts(ShellFacts.of(map, overlay, id, null)),
				"%s: the walls' facts %s equal the ones made on demand" % [id, when])

func fill_prepares_shell_facts(fill: RoomFill, chosen: Dictionary, policy: DiscoveryPolicy) -> void:
	check(fill.closures_made > 0, "switched on, the fill prepares the rooms' shell facts ahead")
	for id: String in chosen:
		if not catalogue.drawn(id):
			continue
		var used: int = fill.closures_used
		var held: RoomWalls = fill.shell_facts(catalogue, overlay, id, null)
		check_eq(fill.closures_used, used + 1, "%s: the room build takes the prepared shell facts" % id)
		var again: RoomWalls = fill.shell_facts(catalogue, overlay, id, null)
		for side: int in 4:
			check(is_same(held.sides[side], again.sides[side]) and held.sides[side].is_read_only(), "%s: side %d points at one shared read-only record" % [id, side])
		check(is_same(held.floor, again.floor) and held.floor.is_read_only() and is_same(held.own, again.own) and held.own.is_read_only(),
			"%s: its floor and own looks are shared and read-only" % id)
	walls_answer(fill, chosen.keys(), "prepared ahead")
	var learnt: String = str(chosen.keys()[0])
	policy.learn(learnt, "north")
	var produced: int = fill.closures_produced
	fill.shell_facts(catalogue, overlay, learnt, null)
	check_eq(fill.closures_produced, produced + 1, "a secret found in a room makes its shell facts anew")
	fill.shell_facts(catalogue, overlay, learnt, null)
	check_eq(fill.closures_produced, produced + 1, "and they are kept again")
	walls_answer(fill, chosen.keys(), "after a secret is found")
	policy.configure(catalogue, {}, policy.enabled)
	produced = fill.closures_produced
	fill.shell_facts(catalogue, overlay, str(chosen.keys()[-1]), null)
	check_eq(fill.closures_produced, produced + 1, "new knowledge makes every room's shell facts anew")
	walls_answer(fill, chosen.keys(), "after the knowledge is configured again")

func secret_corridor() -> MapCatalogue:
	var map := MapCatalogue.new()
	var ways: Dictionary = {"1": {"east": "2"}, "2": {"west": "1", "east": "3"}, "3": {"west": "2", "east": "4"}, "4": {"west": "3"}}
	for id: String in ways:
		LayoutOrder.add_room(map, id, Vector3i(id.to_int(), 0, 0), "CAVERN", ways[id])
	for hidden: Array in [["2", "east"], ["3", "west"]]:
		map.room_table.change_exit(hidden[0], hidden[1], {"flags": ["EXIT", "DOOR"], "door_flags": ["HIDDEN"], "door_name": "slab"})
	check_eq(BakedFixture.layout(map, overlay), "", "the corridor's layout is baked")
	check_eq(BakedFixture.ways(map, overlay), "", "the corridor's edges and ways are baked")
	return map

func finds_change_the_facts() -> void:
	var map: MapCatalogue = secret_corridor()
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(map)
	policy.configure(map, {}, true)
	for id: String in ["1", "2", "4"]:
		policy.visit(id)
	var fill := RoomFill.new()
	fill.prepare_walls = true
	var ids: Array = map.room_table.ids()
	walls_answer(fill, ids, "with a room not entered", map)
	policy.visit("3")
	var produced: int = fill.closures_produced
	fill.shell_facts(map, overlay, "2", null)
	check_eq(fill.closures_produced, produced + 1, "a room entered has its neighbour's facts made anew")
	walls_answer(fill, ids, "once the room is entered", map)
	produced = fill.closures_produced
	walls_answer(fill, ids, "asked again", map)
	check_eq(fill.closures_produced, produced, "nothing new is known, so no facts are made")
	var before: Dictionary = {}
	for id: String in ids:
		before[id] = flat_facts(fill.shell_facts(map, overlay, id, null))
	policy.learn("2", "east")
	for id: String in ["2", "3"]:
		check(flat_facts(fill.shell_facts(map, overlay, id, null)) != before[id], "%s: the secret door found changes the facts of the rooms on both its sides" % id)
	walls_answer(fill, ids, "once the secret door is found", map)
	policy.configure(map, {}, false)
	walls_answer(fill, ids, "with Discovery off", map)

func some_walls(kind: String, across: String) -> RoomWalls:
	var made := RoomWalls.new()
	for side: int in 4:
		made.sides.append({ShellFacts.SEGMENTED: true, ShellFacts.PIECES: [{ShellFacts.KIND: kind, "rooms": [across]}]})
		made.toward.append(Vector3(side, 0.0, across.to_int()))
		made.deck_ways[side] = Vector3(side, across.to_int(), 1.0)
	made.floor = {"floor": kind}
	return made

func columns_hold_changed_rooms() -> void:
	var columns := WallColumns.new()
	columns.lay_out(["30", "4", "200"])
	for id: String in ["200", "4", "30"]:
		check(not columns.has(id) and columns.walls(id) == null, "%s: no answer before it is made" % id)
		columns.keep(id, some_walls("stone", id))
	for id: String in ["4", "30", "200"]:
		check_eq(flat_facts(columns.walls(id)), flat_facts(some_walls("stone", id)), "%s: rooms made in any order answer their own facts" % id)
	check(is_same(columns.walls("4").floor, columns.walls("200").floor), "two rooms of one look share its record")
	var piece: Dictionary = columns.walls("4").sides[0][ShellFacts.PIECES][0]
	check(piece.is_read_only() and (piece["rooms"] as Array).is_read_only(), "a shared record is read-only all the way down")
	columns.forget("30")
	check(not columns.has("30") and columns.has("4") and columns.has("200"), "a changed room alone loses its facts")
	columns.keep("30", some_walls("hedge", "4"))
	check_eq(flat_facts(columns.walls("30")), flat_facts(some_walls("hedge", "4")), "a changed room answers its new facts")
	for id: String in ["4", "200"]:
		check_eq(flat_facts(columns.walls(id)), flat_facts(some_walls("stone", id)), "%s: the others keep theirs" % id)
	columns.keep("5", some_walls("stone", "4"))
	check(not columns.has("5") and columns.walls("5") == null, "a room the map lacks is not kept as another's")
	columns.forget_all()
	check(not columns.has("4"), "new knowledge leaves no room's facts")
	folded_rooms_answer_as_kept_ones()

func folded_rooms_answer_as_kept_ones() -> void:
	var ids: Array[String] = ["4", "30", "200", "7"]
	var kinds: Array[String] = ["stone", "hedge", "stone", "hedge"]
	var folded := WallColumns.Folded.new()
	for at: int in ids.size():
		folded.add(some_walls(kinds[at], "9"))
	check_eq(folded.floors.held.size(), 2, "rooms of one look are folded into one record")
	var columns := WallColumns.new()
	columns.lay_out(ids)
	columns.keep("7", some_walls("stone", "9"))
	for turn: String in ["folded on a worker", "stored again after everything was forgotten"]:
		for at: int in ids.size():
			columns.keep_folded(ids[at], folded, at)
		for at: int in ids.size():
			check_eq(flat_facts(columns.walls(ids[at])), flat_facts(some_walls(kinds[at], "9")), "%s: a room %s answers its own facts" % [ids[at], turn])
		check(is_same(columns.walls("4").floor, columns.walls("200").floor), "two rooms of one look %s share its record" % turn)
		check(columns.walls("30").sides[0].is_read_only(), "a record %s is read-only" % turn)
		columns.forget_all()
		columns.keep("7", some_walls("hedge", "30"))
	columns.keep_folded("5", folded, 0)
	check(columns.walls("5") == null, "a folded room the map lacks is not kept as another's")

func appearance_edit(id: String) -> void:
	var before: Dictionary = stamps_of([id])
	var rule: Callable = overlay.look_rule
	overlay.look_rule = func(own: MapOverlay, map: MapCatalogue, room: String) -> Dictionary:
		var patch: Dictionary = rule.call(own, map, room)
		patch["palette"] = "308499"
		patch["ground_color"] = "239697"
		patch["saturation"] = 0.28000000000001
		patch["canopy"] = 1.0
		return patch
	var warm: Dictionary = RoomEmit.entry(catalogue, overlay, id, RecordingKnowledge.new(), before, {})
	var cold: Dictionary = RoomEmit.entry(catalogue, overlay, id, RecordingKnowledge.new(), {}, {})
	overlay.look_rule = rule
	for kit: String in DressingStore.TREE_KITS:
		var family: String = RoomEmit.TREES + kit
		var emitted: PackedByteArray = warm["families"][family].get("emit", PackedByteArray())
		check(emitted == cold["families"][family]["emit"], "%s: a look edit emits the cold dressing" % kit)
		if emitted.is_empty():
			continue
		var record: Dictionary = bytes_to_var(emitted)
		var appearance: Array = bytes_to_var(record["appearance"])
		check_eq(appearance[DressingStore.Look.GROUND], Color("239697"), "%s: the edited ground colour reaches the dressing" % kit)
		check_eq(appearance[DressingStore.Look.TINT], Color("308499"), "%s: the edited palette reaches the dressing" % kit)
		check_eq(appearance[DressingStore.Look.SATURATION], 0.28000000000001, "%s: saturation keeps its full precision" % kit)
		check_eq(appearance[DressingStore.Look.ABOVE], true, "%s: a deep forest is seen from above" % kit)

func check_appearance(fill: RoomFill, row: int, id: String) -> void:
	var tile: Dictionary = fill.tile_of_room(row)
	var geometry: Dictionary = tile[TileStore.GEOMETRY]
	var index: int = fill.store.room_index(row)
	var stored: Array = DressingStore.appearance_at(geometry, index)
	var live: Array = fill.appearance_of(row, catalogue, overlay, id)
	check_eq(var_to_bytes(stored), var_to_bytes(live), "%s: the packed appearance equals the live one" % id)
	var baked := MapOverlay.new()
	baked.data = overlay.data.duplicate(true)
	baked.looks = BakedRooms.looks(catalogue)
	var original: BakedRooms = BakedRooms.of(catalogue)
	var previous: String = original.rows.digest
	original.rows.digest = fill.store.code["rooms.var"]
	var count: int = fill.look_times.get("baked", 0)
	check(is_same(fill.appearance_of(row, catalogue, baked, id), stored), "%s: the baked reader uses the shared descriptor" % id)
	check_eq(fill.look_times.get("baked", 0), count + 1, "%s: the baked reader skipped live resolution" % id)
	var raised: bool = stored[DressingStore.Look.RAISED]
	stored[DressingStore.Look.RAISED] = not raised
	fill.appearance_of(row, catalogue, baked, id)
	stored[DressingStore.Look.RAISED] = raised
	var stand: String = stored[DressingStore.Look.STAND]
	stored[DressingStore.Look.STAND] = "changed"
	fill.appearance_of(row, catalogue, baked, id)
	stored[DressingStore.Look.STAND] = stand
	check_eq(fill.look_times.get("baked", 0), count + 1, "%s: changed elevation or stand forces live resolution" % id)
	baked.data["rooms"][id] = {"region": "changed"}
	var changed: Array = fill.appearance_of(row, catalogue, baked, id)
	check_eq(changed[DressingStore.Look.REGION], "changed", "%s: a live region takes precedence" % id)
	baked.data = overlay.data
	original.rows.digest = previous
	var replacement: BakedRooms = BakedFixture.room_rows(catalogue, {id: {"look": {"saturation": 0.437}}})
	replacement.rows.digest = "cd".repeat(32)
	baked.looks = BakedRooms.looks(catalogue)
	var stale: Array = fill.appearance_of(row, catalogue, baked, id)
	check_eq(stale[DressingStore.Look.SATURATION], 0.437, "%s: changed appearance in the same region wins" % id)
	BakedRooms.hold(catalogue, original)
	baked.looks = func(_room: String) -> Dictionary: return {"saturation": 0.3719}
	var custom: Array = fill.appearance_of(row, catalogue, baked, id)
	check_eq(custom[DressingStore.Look.SATURATION], 0.3719, "%s: a custom look takes precedence" % id)
	check(DressingStore.appearance_at({}, index).is_empty(), "%s: an old tile asks for live resolution" % id)

class DressingProbe:
	extends RoomFill

	func rows_released() -> bool:
		return _grouped.is_empty()

	func prime(above: Dictionary[String, Array], below: Dictionary[String, Array]) -> void:
		_fill_key = ["full"]
		_looks["base||floor|full|true"] = above
		_looks["base||floor|full|false"] = below

	func apply_sequence(ready: ReadyDressing, id: String, descriptor: Array) -> void:
		_bind_looks(ready, id, descriptor, "", Time.get_ticks_usec())

func fill_changes_tree_kit(store: TileStore, near: String) -> void:
	var before: Variant = ProjectSettings.get_setting(GraphicsWords.KIT_SETTING, null)
	var fill := DressingProbe.new()
	fill.store = store
	GraphicsSettings.set_live_tree_kit("full")
	fill.start(catalogue, overlay, near)
	fill.step(0, true)
	for _slice: int in fill.progress().y:
		if fill.looks_made > 0 or fill.ready():
			break
		fill.step(0, true)
	check(fill.looks_made == 1 and fill.dressings_made > 1 and fill.progress().x < fill.progress().y, "one full look is bound while more tree rows wait")
	GraphicsSettings.set_live_tree_kit("light")
	var light := RoomFill.dressing_key(catalogue)
	for _slice: int in fill.progress().y + 1:
		if fill.ready():
			break
		fill.step(0, true)
	ProjectSettings.set_setting(GraphicsWords.KIT_SETTING, before)
	check(fill.stage == RoomFill.READY and fill.rows_released(), "the sliced fill finishes and releases the grouped rows")
	check(light[0] == "light" and fill.same_key(light) and fill.looks_made == 1, "the remaining rows stop binding looks for the old kit")
	var grounds: int = 0
	var made: int = fill.floors_made
	for row: int in store.room_count():
		check(not fill.dressing_ready(row, light), "row %d does not offer a full dressing under the light key" % row)
		if store.room_families(row) & RoomTileKeys.GROUND:
			grounds += 1
			var sink: RoomSink = fill.ground_sink(row)
			check_eq(sink.floors.size(), sink.of_part(RoomSink.GROUND).size(), "row %d keeps one floor per ground batch" % row)
	check_eq(made, grounds, "every ground row was prepared once")
	check_eq(fill.floors_made, made, "reading the prepared floors makes none on demand")

func sequence_fixture(appearance: Array, kit: String = "full", kinds: String = "abaa", split: int = 3) -> ReadyDressing:
	var ready := ReadyDressing.new()
	ready.own = DressingPlan.new()
	if split >= 0:
		ready.features = DressingPlan.new()
	for i: int in kinds.length():
		var plan: DressingPlan = ready.own if split < 0 or i < split else ready.features
		var rows := DressingRows.new(kinds[i])
		rows.count = i + 1
		plan.rows.append(rows)
	var count: int = ready.prepare_rows(kit, appearance)
	check(count == 10, "preparing the ordered look key still counts every instance")
	return ready

func check_dressing_sequences() -> void:
	var fill := DressingProbe.new()
	var above: Dictionary[String, Array] = {"a": [ArrayMesh.new()], "b": [ArrayMesh.new()]}
	var below: Dictionary[String, Array] = {"a": [ArrayMesh.new()]}
	fill.prime(above, below)
	var descriptor: Array = ["", Color.WHITE, 0.28000000000001, Color.WHITE, true, "base|", "|floor|", false, ""]
	var first := sequence_fixture(descriptor)
	fill.apply_sequence(first, "one", descriptor)
	var second_descriptor: Array = descriptor.duplicate()
	var second := sequence_fixture(second_descriptor)
	fill.apply_sequence(second, "two", second_descriptor)
	check(is_same(first.looks, second.looks) and first.looks.is_read_only(), "identical baked sequences share one frozen result across tiles")
	var own: Array = first.looks[DressingStore.OWN]
	var features: Array = first.looks[DressingStore.FEATURES]
	check(own.is_read_only() and features.is_read_only() and own.size() == 3 and features.size() == 1
		and is_same(own[0], above["a"]) and is_same(own[1], above["b"]) and is_same(own[2], above["a"]) and is_same(features[0], below["a"]),
		"own order and repetitions survive and features always use the lower look")
	var key: PackedByteArray = sequence_fixture(descriptor).take_sequence(descriptor, "")
	check(not key.is_empty() and key != sequence_fixture(descriptor, "light").take_sequence(descriptor, ""), "different kits do not share")
	check(key != sequence_fixture(descriptor, "full", "baaa").take_sequence(descriptor, ""), "a different row order does not share")
	check(key != sequence_fixture(descriptor, "full", "abaa", 2).take_sequence(descriptor, ""), "the same kinds split across different plans do not share")
	check(sequence_fixture(descriptor, "full", "abaa", 4).take_sequence(descriptor, "") != sequence_fixture(descriptor, "full", "abaa", -1).take_sequence(descriptor, ""),
		"an empty feature plan differs from an absent plan")
	second_descriptor[DressingStore.Look.SATURATION] = 0.28
	check(key != sequence_fixture(second_descriptor).take_sequence(second_descriptor, ""), "the rounded resource prefix cannot merge different exact saturation values")
	check(sequence_fixture(descriptor).take_sequence(descriptor.duplicate(), "").is_empty(), "a live descriptor bypasses sharing even if the values match")
	check(sequence_fixture(descriptor).take_sequence(descriptor, "trial").is_empty(), "a room's trial wood bypasses sharing")
	var blocked := sequence_fixture(second_descriptor)
	var placeholder := ArrayMesh.new()
	ModelMeshes.mark(placeholder, PackedStringArray(["pending"]))
	below["a"] = [placeholder]
	fill.apply_sequence(blocked, "three", second_descriptor)
	check(blocked.looks.is_empty() and fill.looks_made == 2 and fill.look_times.get("sequences", 0) == 1, "one stand-in prevents publication of the whole new sequence")

func fill_makes_every_dressing(fill: RoomFill, chosen: Dictionary, policy: DiscoveryPolicy) -> void:
	check_dressing_sequences()
	var key: Array = RoomFill.dressing_key(catalogue)
	var dressed: int = 0
	var rows_of: Dictionary[int, ReadyDressing] = {}
	for id: String in chosen:
		var row: int = RoomTiles.dressing_row(catalogue, id, str(key[0]), overlay, policy)
		if row < 0:
			continue
		dressed += 1
		check_appearance(fill, row, id)
		check(fill.dressing_ready(row, key), "%s: the fill made the room's dressing while it read the tiles" % id)
		var ready: ReadyDressing = fill.dressing(row, key, catalogue)
		check(ready != null and ready == fill.dressing(row, key, catalogue), "%s: the dressing is made once and kept" % id)
		if ready == null:
			continue
		for rows: DressingRows in ready.own.rows:
			check(rows.laid.size() == rows.count * rows.stride, "%s %s: the kept buffer holds every laid row" % [id, rows.kind])
			check(rows.where.is_empty(), "%s %s: only the laid buffer is kept" % [id, rows.kind])
		rows_of[row] = ready
	check(dressed > 0, "the made-up map's dressed rooms are stored with their dressing")
	if not rows_of.is_empty():
		var row: int = rows_of.keys()[0]
		var ready: ReadyDressing = rows_of[row]
		var toggled: Array = key.duplicate()
		toggled[4] = not bool(key[4])
		check(not fill.dressing_ready(row, toggled), "a live feature change invalidates the prepared plan")
		var other: Array = [key[0], key[1], (key[2] as Dictionary).duplicate(true), key[3], key[4]]
		check(not fill.dressing_ready(row, other), "another dial is not taken for this one")
		var again: ReadyDressing = fill.dressing(row, other, catalogue)
		check(again != null and again != ready and again.own.rows.size() == ready.own.rows.size(), "another dial's dressing is made again from the kept tile")
		if again != null and again.own.rows.size() == ready.own.rows.size():
			for k: int in ready.own.rows.size():
				check(again.own.rows[k].laid == ready.own.rows[k].laid, "%s: the same dial lays the same buffer" % ready.own.rows[k].kind)
	check(fill.dressings_made >= dressed, "switched on, the fill prepared every stored dressing (%d)" % fill.dressings_made)

func check_slots(plan: Dictionary, id: String) -> void:
	var items: Array[Dictionary] = overlay.room_items(catalogue, id, false)
	var seed_value: int = PropPlan.slot_seed(OverlayKeys.stable_key(catalogue, id), items[0])
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var saved: Dictionary = plan.get(rng.state, {})
	check(not saved.is_empty(), "a street lamp has a resolved pose")
	if saved.is_empty():
		return
	var fixed: Dictionary = PropPlan.pinned(plan, items[1])
	check_eq(fixed["position"], Vector3(2.0, 0.5, -3.0), "pinned coordinates use room axes")
	fixed["yaw"] = -77.0
	check(PropPlan.pinned(plan, items[1])["yaw"] != -77.0, "placing a pin leaves the stored pose intact")
	items[1]["at"] = [5.0, 1.0]
	check_eq(PropPlan.pinned(plan, items[1])["position"], Vector3(5.0, 0.0, -1.0), "an edited pin wins")
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append(KnownExits.closure_on(catalogue, id, side))
	var view: MapRoomView = begin_view(id)
	var spec: Dictionary = PropNames.kind_row("lamp")
	var before: PackedByteArray = var_to_bytes(plan)
	var taken: Array[Vector3] = []
	for mode: String in ["baked", "edited", "discovery"]:
		if mode == "edited":
			view.anchors["slot:corner:nw"] = {"at": [-5, 5], "by_hand": true}
		if mode == "discovery":
			view.anchors.erase("slot:corner:nw")
			sides[0]["opening"] = not bool(sides[0]["opening"])
		rng.seed = seed_value
		var hit: bool = PropSlots.matches_pose(view, sides, spec, "approach", 0.3, taken, saved)
		check(hit == (mode == "baked"), mode + ": reuse only a matching pose")
		view.prop_plan = {}
		var expected: Dictionary = PropSlots.find_slot(view, sides, spec, taken, rng)
		var state: int = rng.state
		view.prop_plan = plan
		rng.seed = seed_value
		var slot: Dictionary = PropSlots.find_slot(view, sides, spec, taken, rng)
		check(not slot.is_empty() and slot == expected and rng.state == state, mode + ": same usable slot and next random draw")
		if not slot.is_empty():
			var point: Vector3 = slot["position"]
			taken.append(Vector3(point.x, point.z, 0.5))
			slot["yaw"] = -77.0
	check_eq(var_to_bytes(plan), before, "choosing a slot never edits the stored pose")
	view.free()
	check_resolved_poses()
	check_hand_pose()
	check_course_rule()

func check_course_rule() -> void:
	var view := MapRoomView.new()
	view.cave_sides.assign(["", "", "", ""])
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append({"kind": "none", "opening": false})
	var area: ActiveArea = RoomArea.dressing_of(view)
	var spec: Dictionary = {"place": "edge", "footprint": 0.45}
	var rng := RandomNumberGenerator.new()
	rng.seed = 91
	var free: Dictionary = PropPlan.placement(spec, sides, area, [] as Array[Vector3], rng)
	check(not free.is_empty(), "course: an edge prop finds a place with no course")
	var at: Vector3 = free["slot"]["position"]
	var course: Array[Vector3] = [Vector3(at.x, at.z, 2.0)]
	rng.seed = 91
	var moved: Dictionary = PropPlan.placement(spec, sides, area, [] as Array[Vector3], rng, PropPlan.UNIT_FACES, course)
	check(not moved.is_empty() and PropPlan.course_depth(moved["slot"]["position"], course) <= 0.0, "course: a standing prop is not set in a side course")
	var graded: Array[Vector3] = [Vector3(-8.0, 0.0, 30.0), Vector3(8.0, 0.0, 12.0)]
	rng.seed = 91
	var shallow: Dictionary = PropPlan.placement(spec, sides, area, [] as Array[Vector3], rng, PropPlan.UNIT_FACES, graded)
	check(not shallow.is_empty(), "course: a prop with no free place keeps a place")
	var cheapest: float = INF
	rng.seed = 91
	for slot: Dictionary in PropPlan.floor_order("edge", spec, 0.45, sides, {}, rng):
		cheapest = minf(cheapest, PropPlan.course_depth(slot["position"], graded))
	check(not shallow.is_empty() and absf(PropPlan.course_depth(shallow["slot"]["position"], graded) - cheapest) < 0.0001, "course: the fallback takes the least deep of all places")
	var made_by: Array[bool] = []
	for make: String in ["built", "carved", "grown", ""]:
		made_by.append(PropPlan.made({"make": make}))
	check_eq(made_by, [true, true, false, false] as Array[bool], "course: only what is built or carved is made")
	for mesh: String in ["thicket", "rock", "fence"]:
		check(mesh in PropPlan.COURSE_MESHES, "course: what is made keeps clear of %s" % mesh)
	check_eq(PropPlan.FENCE_MESHES, ["fence"] as Array[String], "course: a natural prop keeps clear of a fence alone")
	var wide: Vector3 = PropPlan.course_circle(Vector2(24.0, -4.0), 0.5, Vector2(16.0, 0.0), Vector2(2.0, 1.0))
	check(wide.is_equal_approx(Vector3(4.0, 4.0, 0.5 / sqrt(2.0))), "course: a piece is read in the room's own stretch per axis")
	view.free()

func check_hand_pose() -> void:
	var view := MapRoomView.new()
	var line: Dictionary = {"id": "hand", "anchor": "wall", "side": "east", "along": 0.4, "up": 1.0, "off": 0.5, "facing": 90.0}
	var original: Dictionary = PropAnchor.resolve(line)
	view.prop_plan = bytes_to_var(var_to_bytes({"hand": {"slot": original, "anchor": PropPlan.anchor_key(line)}}))
	var drawn: Dictionary = PropAnchor.resolve(line, view)
	check_eq(drawn, original, "an exact fixture has its original wall and facing")
	drawn["yaw"] = -99.0
	check_eq(PropAnchor.resolve(line, view), original, "drawing never mutates the saved fixture")
	line["along"] = 0.2
	var edited: Dictionary = PropAnchor.resolve(line, view)
	check(edited == PropAnchor.resolve(line) and edited != original, "a live fixture edit replaces the saved pose")
	view.free()

func check_resolved_poses() -> void:
	var view := MapRoomView.new()
	view.cave_sides.assign(["", "", "", ""])
	var sides: Array[Dictionary] = []
	for side: int in range(4):
		sides.append({"kind": "stone", "opening": side == 1})
	var area: ActiveArea = RoomArea.dressing_of(view)
	var rng := RandomNumberGenerator.new()
	for place: String in ["edge", "wall", "corner", "approach", "quadrant"] + NamedTrees.PLACES:
		var spec: Dictionary = {"place":place, "footprint":0.45, "size": TreeWords.NORMAL, "near": false}
		if place == NamedTrees.FALLEN:
			spec["length"] = 4.0
		var taken: Array[Vector3] = []
		var poses: int = 0
		for i: int in range(3):
			rng.seed = 751
			var start: int = rng.state
			var pose: Dictionary = PropPlan.placement(spec, sides, area, taken, rng)
			if pose.is_empty():
				break
			view.prop_plan = {}
			rng.state = start
			var expected: Dictionary = PropSlots.find_slot(view, sides, spec, taken, rng)
			var end: int = rng.state
			view.prop_plan = bytes_to_var(var_to_bytes({start: pose}))
			rng.state = start
			var hit: Dictionary = view.prop_plan[start]
			check(PropSlots.matches_pose(view, sides, spec, place, 0.45, taken, hit), place + ": resolved pose passes occupancy")
			var drawn: Dictionary = PropSlots.find_slot(view, sides, spec, taken, rng)
			check(drawn == expected and drawn == hit["slot"] and rng.state == end, place + ": resolved pose agrees with live solver")
			if i > 0:
				check(not PropSlots.matches_pose(view, sides, spec, place, 0.45, [], hit), place + ": removing a blocker reopens earlier space")
			taken.append_array(PropSlots.footprints(spec, drawn))
			check(not PropSlots.matches_pose(view, sides, spec, place, 0.45, taken, hit), place + ": new obstruction invalidates the pose")
			poses += 1
		check(poses >= 2, place + ": multiple props have distinct resolved poses")
	view.free()

func baked_sink(id: String) -> RoomSink:
	var store: TileStore = RoomTiles.of(catalogue)
	var row: int = store.room_row(id)
	var place: Array = store.room_tile(row)
	var sink: RoomSink = RoomSink.from_tile(store.tile_at(place[1], [TileStore.GEOMETRY]), store.room_index(row), store, id)
	for batch: Dictionary in sink.of_part(RoomSink.GROUND):
		GroundProducer.complete(batch)
	return sink

static func nodes_of(view: MapRoomView) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for child: Node in RoomGroundFrame.ground_node(view).get_children():
		if child.name != RoomAttach.GROUND_NODE:
			continue
		var node := child as MeshInstance3D
		var material := node.material_override as ShaderMaterial
		found.append({"transform": node.transform, "visible": node.visible, "box": node.mesh.get_aabb(),
			"shader": material.shader if material != null else null, "material": material, "floor": view.has_meta("floor_mesh") and view.get_meta("floor_mesh") == node.mesh})
	if found.is_empty() and view.floor_undrawn and view.room_sink != null:
		var batches: Array[Dictionary] = view.room_sink.of_part(RoomSink.GROUND)
		if not batches.is_empty():
			var held: Variant = view.get_meta("floor_mesh") if view.has_meta("floor_mesh") else null
			var mesh: ArrayMesh = held as ArrayMesh if held != null else (view.room_sink.floors[0] if not view.room_sink.floors.is_empty() and view.room_sink.floors[0] != null else RoomFill.make_floor(batches[0]))
			var drawn: ShaderMaterial = RoomAttach.ground_material(null, view.floor_inputs)
			found.append({"transform": view.floor_transform, "visible": false, "box": mesh.get_aabb(), "shader": drawn.shader, "material": drawn,
				"floor": held != null and held == mesh})
	return found

func same_ground(id: String, kind: String, made: Dictionary, stored: Dictionary) -> void:
	var want: Array[Dictionary] = (made["sink"] as RoomSink).of_part(RoomSink.GROUND)
	var got: Array[Dictionary] = baked_sink(id).of_part(RoomSink.GROUND)
	check(want.size() == got.size() and want.size() == 1, "%s %s: one ground batch either way" % [id, kind])
	if want.size() != 1 or got.size() != 1:
		return
	check_eq(got[0]["key"], want[0]["key"], "%s: the material key" % id)
	var a: Array = want[0]["arrays"]
	var b: Array = got[0]["arrays"]
	check(close_points(a[Mesh.ARRAY_VERTEX], b[Mesh.ARRAY_VERTEX], POINT_NEAR), "%s %s: points within the 1/64 step" % [id, kind])
	check(close_points(a[Mesh.ARRAY_NORMAL], b[Mesh.ARRAY_NORMAL], NORMAL_NEAR), "%s %s: normals" % [id, kind])
	check((a[Mesh.ARRAY_INDEX] as PackedInt32Array) == (b[Mesh.ARRAY_INDEX] as PackedInt32Array), "%s %s: triangles" % [id, kind])
	check((a[Mesh.ARRAY_TEX_UV2] == null) == (b[Mesh.ARRAY_TEX_UV2] == null) and (a[Mesh.ARRAY_TEX_UV2] == null
		or close_shades(a[Mesh.ARRAY_TEX_UV2], b[Mesh.ARRAY_TEX_UV2])), "%s %s: the ground's shades" % [id, kind])
	var record_a: Dictionary = want[0]["record"]
	var record_b: Dictionary = got[0]["record"]
	check(JSON.stringify(JSON.from_native(record_a)) == JSON.stringify(JSON.from_native(record_b)), "%s %s: the record (parameters, place, hidden)" % [id, kind])
	var nodes_a: Array[Dictionary] = made["nodes"]
	var nodes_b: Array[Dictionary] = stored["nodes"]
	check(nodes_a.size() == 1 and nodes_b.size() == 1, "%s %s: one ground node either way" % [id, kind])
	if nodes_a.size() != 1 or nodes_b.size() != 1:
		return
	var na: Dictionary = nodes_a[0]
	var nb: Dictionary = nodes_b[0]
	check(na["shader"] != null and na["shader"] == nb["shader"], "%s %s: drawn in the same shader" % [id, kind])
	check((na["transform"] as Transform3D).is_equal_approx(nb["transform"]) and na["visible"] == nb["visible"] and na["floor"] == nb["floor"],
		"%s %s: the node stands, shows and serves heights the same" % [id, kind])
	check((na["box"] as AABB).grow(POINT_NEAR * 2.0).encloses(nb["box"]) and (nb["box"] as AABB).grow(POINT_NEAR * 2.0).encloses(na["box"]),
		"%s %s: the mesh spans the same box" % [id, kind])
	var params_same: bool = true
	for name: Variant in record_a.get("params", {}):
		var value_a: Variant = (na["material"] as ShaderMaterial).get_shader_parameter(StringName(str(name)))
		var value_b: Variant = (nb["material"] as ShaderMaterial).get_shader_parameter(StringName(str(name)))
		params_same = params_same and var_to_str(value_a) == var_to_str(value_b)
	check(params_same, "%s %s: the material's parameters" % [id, kind])

static func close_points(a: PackedVector3Array, b: PackedVector3Array, within: float) -> bool:
	if a.size() != b.size():
		return false
	for k: int in range(a.size()):
		if absf(a[k].x - b[k].x) > within or absf(a[k].y - b[k].y) > within or absf(a[k].z - b[k].z) > within:
			return false
	return true

static func close_shades(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.size() != b.size():
		return false
	for k: int in range(a.size()):
		if absf(a[k].x - b[k].x) > SHADE_NEAR or absf(a[k].y - b[k].y) > SHADE_NEAR:
			return false
	return true
