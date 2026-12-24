# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const ROOMS_EACH: int = 2
const TRIED_EACH: int = 8
const SIDED: Array[String] = ["lone_tree", "boulder", "boulder_field", "scree"]
const ROOM_HALF: float = 8.0

var catalogue: MapCatalogue
var overlay: MapOverlay
var failed: bool = false
var notes: Array[String] = []
var dressed: Array[String] = []
var bare: Array[String] = []
var props_own: Array[String] = []
var bridges: Array[String] = []
var of_kind: Dictionary[String, Array] = {}
var of_side: Array[String] = []

func _initialize() -> void: call_deferred("run")

func check_that(condition: bool, message: String) -> bool:
	checks_run += 1
	if not condition:
		failed = true
		push_error(message)
	return condition

func run() -> void:
	var path: String = MapSource.require()
	if path.is_empty():
		end_test(1)
		return
	var laid: BakedMapLoad.Loaded = ReadonlyWorld.laid(path)
	if not check_that(laid.catalogue != null and laid.overlay != null, "The map lays out as the game lays it: " + laid.error):
		end_test(1)
		return
	catalogue = laid.catalogue
	overlay = laid.overlay
	check_that(catalogue.layout.ground.has_land(), "The land is under the rooms")
	check_that(FeatureLayer.of(catalogue).loaded, "The feature catalogue loads: " + FeatureLayer.of(catalogue).path)
	OS.set_environment(GraphicsSettings.LAND_FEATURES_ENV, "1")
	choose_rooms()
	for kind: String in of_kind:
		check_kind(kind)
	check_bare()
	check_bridge_is_the_arch()
	check_side()
	check_lone_tree_height()
	check_stable()
	check_ways_and_people()
	OS.set_environment(GraphicsSettings.LAND_FEATURES_ENV, "0")
	if not dressed.is_empty():
		var off: MapRoomView = build(dressed[0])
		check_that(feature_batches(off).is_empty(), "Off, %s draws no feature dressing" % dressed[0])
		off.free()
	OS.unset_environment(GraphicsSettings.LAND_FEATURES_ENV)
	check_that(bool(GraphicsSettings.room_build()["features"]), "On as shipped: drawn where nothing was chosen")
	for line: String in notes:
		print(line)
	print("Feature dressing smoke: " + ("FAILED" if failed else "ok"))
	if not failed:
		print("PASS: rooms of every kind draw their words' dressing, off the walkable cross, stable, doubted and props' entries skipped")
	end_test(1 if failed else 0)

func build(id: String) -> MapRoomView:
	var view := MapRoomView.new()
	root.add_child(view)
	view.build_map_room(catalogue, overlay, id)
	return view

func feature_batches(view: MapRoomView) -> Array[Node]:
	return view.find_children(FeatureDressing.BATCH_PREFIX + "*", "MultiMeshInstance3D", true, false)

func placements(view: MapRoomView) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for node: Node in feature_batches(view):
		for pose: Variant in BatchPoses.of(node):
			found.append((pose as Transform3D).origin)
	return found

func drawn_kinds(view: MapRoomView) -> Dictionary:
	var kinds: Dictionary = {}
	for record: Dictionary in view.get_meta(FeatureDressing.DRAWN, []):
		if int(record["pieces"]) > 0:
			kinds[str(record["kind"])] = true
	return kinds

func choose_rooms() -> void:
	var layer: FeatureLayer = FeatureLayer.of(catalogue)
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		var entries: Array = layer.entries_of(OverlayKeys.stable_key(catalogue, id))
		if entries.is_empty() or not catalogue.drawn(id):
			continue
		var chosen: Array[Dictionary] = entries_of(id)
		if chosen.is_empty():
			bare.append(id)
		if entries.all(func(entry: Dictionary) -> bool: return drawn_as_prop(entry) and str(entry.get("trust", "")) != "doubted"):
			props_own.append(id)
		for entry: Dictionary in chosen:
			var rooms: Array = of_kind.get_or_add(str(entry["kind"]), [])
			if not id in rooms:
				rooms.append(id)
		if chosen.size() == 1 and str(chosen[0]["kind"]) in SIDED and str(chosen[0].get("side", "")) in Grid.SIDES:
			of_side.append(id)
		if entries.any(func(entry: Dictionary) -> bool: return str(entry.get("kind", "")) == "arch") \
				and FeatureDressing.bridge_is_the_arch(catalogue, overlay, id):
			bridges.append(id)
	check_that(of_kind.size() >= FeatureDressing.KINDS.size() / 2, "The catalogue has rooms of most kinds: %s" % [of_kind.keys()])

static func drawn_as_prop(entry: Dictionary) -> bool:
	return not entry.get("prop_drawn") in [null, false, "", []]

func entry_named(id: String, record: Dictionary) -> Dictionary:
	for entry: Dictionary in FeatureLayer.of(catalogue).entries_of(OverlayKeys.stable_key(catalogue, id)):
		if str(entry.get("kind", "")) == str(record["kind"]) and int(entry.get("seed", 0)) == int(record["seed"]):
			return entry
	return {}

func entries_of(id: String) -> Array[Dictionary]:
	return FeatureDressing.entries_for(catalogue, overlay, id, str(catalogue.field(id, "terrain", "")), false)

func check_kind(kind: String) -> void:
	var drew: int = 0
	for id: String in of_kind[kind].slice(0, TRIED_EACH):
		drew += int(check_room(id).has(kind))
		if drew >= ROOMS_EACH:
			break
	check_that(drew > 0, "a room whose words name a %s draws it: none of %s does" % [kind, of_kind[kind].slice(0, TRIED_EACH)])

func check_room(id: String) -> Dictionary:
	var view: MapRoomView = build(id)
	var drawn: Dictionary = drawn_kinds(view)
	var points: Array[Vector3] = placements(view)
	if not points.is_empty() and not id in dressed:
		dressed.append(id)
	for record: Dictionary in view.get_meta(FeatureDressing.DRAWN, []):
		var entry: Dictionary = entry_named(id, record)
		check_that(str(entry.get("layer", "")) == "dressing" and str(entry.get("trust", "doubted")) != "doubted" and not drawn_as_prop(entry),
			"%s draws only what its trusted words name and no prop already shows: %s from %s" % [id, record, entry])
	for node: Node in feature_batches(view):
		var piece: String = str(node.name).trim_prefix(FeatureDressing.BATCH_PREFIX)
		for pose: Variant in BatchPoses.of(node):
			var at: Transform3D = pose
			var tall: float = NatureKit.height_of(piece) * at.basis.get_scale().y if NatureKit.has(piece) else INF
			check_that(tall <= ActiveArea.LOW + 0.001 or RoomArea.of(view).keeps_clear(at.origin, 0.0),
				"%s: a %s %.2f tall at %s stands on the active area or a way" % [id, piece, tall, str(at.origin)])
	for point: Vector3 in points:
		check_that(absf(point.x) <= ROOM_HALF and absf(point.z) <= ROOM_HALF, "%s: a piece at %s stands outside the room" % [id, str(point)])
	notes.append("%s %s: %d pieces, %s" % [id, view.terrain, points.size(), str(drawn.keys())])
	view.free()
	return drawn

func check_bare() -> void:
	check_that(not bare.is_empty(), "some room has only doubted entries or the props'")
	check_that(not props_own.is_empty(), "some room's props already show everything its words name")
	for id: String in bare.slice(0, ROOMS_EACH) + props_own.slice(0, ROOMS_EACH):
		var view: MapRoomView = build(id)
		check_that(not view.has_meta(FeatureDressing.DRAWN) and feature_batches(view).is_empty(),
			"%s draws nothing: its entries are doubted or the props' (%s)" % [id, str(view.get_meta(FeatureDressing.DRAWN, []))])
		view.free()

func check_bridge_is_the_arch() -> void:
	check_that(not bridges.is_empty(), "some bridge's words name an arch")
	for id: String in bridges.slice(0, ROOMS_EACH):
		var view: MapRoomView = build(id)
		check_that(not drawn_kinds(view).has("arch"), "%s, a bridge, draws no arch of its own (drew %s)" % [id, str(drawn_kinds(view).keys())])
		view.free()

func check_side() -> void:
	var checked: int = 0
	for id: String in of_side.slice(0, TRIED_EACH):
		var side: String = str(entries_of(id)[0]["side"])
		var toward: Vector2 = FeatureDressing.DIRECTIONS[side]
		var view: MapRoomView = build(id)
		var points: Array[Vector3] = placements(view)
		view.free()
		for point: Vector3 in points:
			check_that(Vector2(point.x, point.z).dot(toward) > 0.0, "%s's dressing is named %s and stands there: %s" % [id, side, point])
		checked += int(not points.is_empty())
		if checked >= ROOMS_EACH:
			break
	check_that(checked > 0, "some room whose words name a side was checked: %s" % [of_side.slice(0, TRIED_EACH)])

func check_lone_tree_height() -> void:
	var span: Vector2 = TreeHeights.span("lone_in_words")
	var alone: Array = of_kind.get("lone_tree", []).filter(func(id: String) -> bool: return entries_of(id).size() == 1)
	var measured: int = 0
	for id: String in alone.slice(0, TRIED_EACH):
		var view: MapRoomView = build(id)
		for node: Node in feature_batches(view):
			var piece: String = str(node.name).trim_prefix(FeatureDressing.BATCH_PREFIX)
			if NatureKit.is_tree(piece):
				for pose: Transform3D in BatchPoses.of(node):
					var tall: float = NatureKit.height_of(piece) * pose.basis.get_scale().y
					measured += 1
					check_that(tall >= span.x - 0.01 and tall <= span.y + 0.01, "%s's lone tree stands in its class: %.2f of %s" % [id, tall, str(span)])
		view.free()
		if measured >= ROOMS_EACH:
			break
	check_that(measured > 0, "some lone tree is measured: %s" % [alone.slice(0, TRIED_EACH)])

const WAY_ROOMS: int = 6

func check_ways_and_people() -> void:
	var layer: FeatureLayer = FeatureLayer.of(catalogue)
	var by_key: Dictionary = {}
	for key: Variant in layer.rooms:
		by_key[str(key)] = true
	var checked: int = 0
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		if checked >= WAY_ROOMS:
			break
		var exits: Dictionary = catalogue.exits_of(id)
		if not (exits.has("up") or exits.has("down")) or catalogue.layout.frame_of(id) != MapLayout.WORLD:
			continue
		if not by_key.has(OverlayKeys.stable_key(catalogue, id)):
			continue
		var view: MapRoomView = build(id)
		var points: Array[Vector3] = placements(view)
		if points.is_empty():
			view.free()
			continue
		checked += 1
		for point: Vector3 in points:
			check_that(not RoomExits.in_stairwell(view, point, 0.0), "%s: a piece at %s stands on its way up or down" % [id, str(point)])
		for spot: Vector3 in PropSlots.occupied(view):
			check_that(Vector2(spot.x, spot.y).length() > spot.z, "%s: what props and mobs keep off covers the room's middle: %s" % [id, str(spot)])
			check_that(spot.z <= TerrainPlacing.MAX_FOOTPRINT * 2.0, "%s: an occupied circle of %.1f units" % [id, spot.z])
		notes.append("%s (way %s): %d pieces clear of the way and the middle" % [id, "up" if exits.has("up") else "down", points.size()])
		view.free()
	check_that(checked > 0, "some room with dressing and a way up or down was checked")

func check_stable() -> void:
	if not check_that(not dressed.is_empty(), "some room draws dressing"):
		return
	var id: String = dressed[0]
	var first: MapRoomView = build(id)
	var once: Array[Vector3] = placements(first)
	first.free()
	var second: MapRoomView = build(id)
	var twice: Array[Vector3] = placements(second)
	second.free()
	check_that(once == twice, "%s builds the same feature pieces twice (%d, %d)" % [id, once.size(), twice.size()])
