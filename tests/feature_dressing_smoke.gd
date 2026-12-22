# tier: map
# world: readonly
extends "res://tests/test_support.gd"
const ReadonlyWorld = preload("res://tests/readonly_world.gd")

const MapSource = preload("res://tests/map_source.gd")

const PINNED: Dictionary = {
	"112045": ["boulder_field", "scree"],
	"193": ["scree"],
	"20819": ["boulder_field", "lone_tree"],
	"16514": ["scree"],
	"13501": ["ruined_wall"],
	"4951": ["standing_stones"],
	"10015": ["thicket"],
}
const SKIPPED: Array[String] = ["8502"]
const ROOM_HALF: float = 8.0

var catalogue: MapCatalogue
var overlay: MapOverlay
var failed: bool = false
var notes: Array[String] = []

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
	for id: String in PINNED:
		check_room(id, PINNED[id])
	for id: String in SKIPPED:
		if not catalogue.rooms.has(id):
			continue
		var view: MapRoomView = build(id)
		check_that(not view.has_meta(FeatureDressing.DRAWN) and feature_batches(view).is_empty(),
			"%s draws nothing: its entries are doubted or the props' (%s)" % [id, str(view.get_meta(FeatureDressing.DRAWN, []))])
		view.free()
	check_doubted()
	check_bridge_is_the_arch()
	check_side()
	check_stable()
	check_ways_and_people()
	OS.set_environment(GraphicsSettings.LAND_FEATURES_ENV, "0")
	var off: MapRoomView = build("112045")
	check_that(feature_batches(off).is_empty(), "Off, 112045 draws no feature dressing")
	off.free()
	OS.unset_environment(GraphicsSettings.LAND_FEATURES_ENV)
	check_that(bool(GraphicsSettings.room_build()["features"]), "On as shipped: drawn where nothing was chosen")
	for line: String in notes:
		print(line)
	print("Feature dressing smoke: " + ("FAILED" if failed else "ok"))
	if not failed:
		print("PASS: pinned rooms draw their words' dressing, off the walkable cross, stable, doubted and props' entries skipped")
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

func check_room(id: String, kinds: Array) -> void:
	if not check_that(catalogue.rooms.has(id), "%s is on the map" % id):
		return
	var view: MapRoomView = build(id)
	var drawn: Dictionary = drawn_kinds(view)
	for kind: String in kinds:
		check_that(drawn.has(kind), "%s (%s) draws its %s (drew %s)" % [id, view.terrain, kind, str(drawn.keys())])
	var points: Array[Vector3] = placements(view)
	check_that(not points.is_empty(), "%s has Feature_* pieces" % id)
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

func check_bridge_is_the_arch() -> void:
	for id: String in ["17898", "13812", "7014", "115356", "8088"]:
		if not catalogue.rooms.has(id):
			continue
		var view: MapRoomView = build(id)
		check_that(not drawn_kinds(view).has("arch"), "%s, a bridge, draws no arch of its own (drew %s)" % [id, str(drawn_kinds(view).keys())])
		view.free()

func check_doubted() -> void:
	var view: MapRoomView = build("112045")
	for record: Dictionary in view.get_meta(FeatureDressing.DRAWN, []):
		check_that(str(record["trust"]) != "doubted", "112045 draws no doubted entry (drew %s)" % str(record))
		check_that(str(record["kind"]) != "standing_stones", "112045's doubted standing stones are not drawn")
	view.free()

func check_side() -> void:
	var view: MapRoomView = build("20819")
	var east: bool = false
	for record: Dictionary in view.get_meta(FeatureDressing.DRAWN, []):
		if str(record["kind"]) == "lone_tree":
			east = str(record["side"]) == "east" and int(record["pieces"]) == 1
	check_that(east, "20819's lone tree is drawn east: %s" % str(view.get_meta(FeatureDressing.DRAWN, [])))
	for node: Node in feature_batches(view):
		if str(node.name).begins_with(FeatureDressing.BATCH_PREFIX + "tree_"):
			for pose: Variant in BatchPoses.of(node):
				check_that((pose as Transform3D).origin.x > 0.0, "20819's lone tree stands east of the middle: %s" % str((pose as Transform3D).origin))
	var span: Vector2 = TreeHeights.span("lone_in_words")
	var measured: int = 0
	for node: Node in feature_batches(view):
		var piece: String = str(node.name).trim_prefix(FeatureDressing.BATCH_PREFIX)
		if NatureKit.is_tree(piece):
			for pose: Transform3D in BatchPoses.of(node):
				var tall: float = NatureKit.height_of(piece) * pose.basis.get_scale().y
				measured += 1
				check_that(tall >= span.x - 0.01 and tall <= span.y + 0.01, "20819's lone tree stands in its class: %.2f of %s" % [tall, str(span)])
	check_that(measured > 0, "20819's lone tree is measured")
	view.free()

const WAY_ROOMS: int = 6

func check_ways_and_people() -> void:
	var layer: FeatureLayer = FeatureLayer.of(catalogue)
	var by_key: Dictionary = {}
	for key: Variant in layer.rooms:
		by_key[str(key)] = true
	var checked: int = 0
	var ids: Array = catalogue.rooms.keys()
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
	var first: MapRoomView = build("112045")
	var once: Array[Vector3] = placements(first)
	first.free()
	var second: MapRoomView = build("112045")
	var twice: Array[Vector3] = placements(second)
	second.free()
	check_that(once == twice, "112045 builds the same feature pieces twice (%d, %d)" % [once.size(), twice.size()])
