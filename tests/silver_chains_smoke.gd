# tier: map own
extends "res://tests/test_support.gd"

const MapSource = preload("res://tests/map_source.gd")
const Chains = preload("res://src/runtime/rooms/silver_chains.gd")
const TOUCH: float = 0.01

var failed: bool = false
var app: MapExplorer


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var path := real_map_path()
	if path.is_empty():
		return
	app = load("res://scenes/world.tscn").instantiate() as MapExplorer
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.startup_watch.begin_load(path, MapSource.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "load the map"):
		return
	var hung := 0
	var plain := 0
	for id: String in app.catalogue.room_table.ids():
		if not BakedRooms.flag(app.catalogue, id, "bridge") or app.layout.undrawn(id):
			continue
		var look := look_of(id)
		if look != SilverSpan.LOOK and look != "silver":
			continue
		if not await room_checks(id, look):
			end_test(1)
			return
		var ceiling := app.window.view_of(id).ceiling
		var chained := ceiling != null and ceiling.has_node(Chains.NODE)
		hung += int(chained)
		plain += int(look == "silver")
	check(hung > 0 and plain > 0, "a hung and a plain silver bridge were visited: %d, %d" % [hung, plain])
	print("silver chains smoke: %d hung, %d plain" % [hung, plain])
	end_test(1 if failed else 0)


func look_of(id: String) -> String:
	var name := DeckWays.deck_of(app.catalogue, app.overlay, id)
	return PropLooks.bridge_look(app.catalogue, id, OverlayKeys.stable_key(app.catalogue, id), DeckWays.DECK, PropNames.appearance_of(name), {})


func room_checks(id: String, look: String) -> bool:
	if not app.navigator.request_room(id, true):
		check(false, "could not enter %s" % id)
		return false
	app.window.settle_now()
	if not await await_window(app.window, app.window.settled):
		return false
	var room := app.window.view_of(id)
	room.set_ceiling(true)
	await process_frame
	var deck := room.get_node_or_null("Props/bridge")
	var built := deck.find_children("*", "RoomObjectView", true, false) if deck != null else []
	check(built.size() > 0 and (built[0] as Node).get_meta(ObjectBridges.LOOK_META) == look, "%s: its deck is built as %s" % [id, look])
	var chains := room.ceiling.get_node_or_null(Chains.NODE) as MeshInstance3D if room.ceiling != null else null
	check((chains != null) == hangs(room), "%s (%s): chains hang over a straight hung bridge with a ceiling in sight, and nowhere else" % [id, look])
	if chains == null or built.is_empty():
		return true
	touch_checks(id, room, built[0] as Node3D, chains)
	room.set_ceiling(false)
	check(not chains.is_visible_in_tree(), "%s: the chains go with the ceiling" % id)
	room.set_ceiling(true)
	check(chains.is_visible_in_tree(), "%s: the chains come back with the ceiling" % id)
	return true


func hangs(room: MapRoomView) -> bool:
	return room.ceiling != null and room.ceiling.mesh != null and not TypedRead.flag(room.ceiling.get_meta("ceiling_plan") as Dictionary, "unseen") \
		and not Chains.hung_deck(room, app.catalogue, app.overlay).is_empty()


func touch_checks(id: String, room: MapRoomView, deck: Node3D, chains: MeshInstance3D) -> void:
	var feet := SilverSpan.stations(ObjectBridges.open_edges(deck as RoomObjectView))
	var points := chains.global_transform * chains.mesh.get_faces()
	for foot: Vector3 in feet:
		var at := deck.global_transform * foot
		var top := -INF
		for point: Vector3 in points:
			if Vector2(point.x - at.x, point.z - at.z).length() < 0.2:
				top = maxf(top, point.y)
		var over := ceiling_face(room.ceiling, at, top)
		check(absf(over - top) < TOUCH, "%s %s: its socket meets the ceiling drawn over it: %.3f, %.3f" % [id, foot, top, over])


func ceiling_face(ceiling: MeshInstance3D, at: Vector3, near: float) -> float:
	var back := ceiling.global_transform.affine_inverse()
	var from := back * Vector3(at.x, at.y + 0.5, at.z)
	var to := back * Vector3(at.x, at.y + 20.0, at.z)
	var faces := ceiling.mesh.get_faces()
	var found := INF
	for i: int in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.segment_intersects_triangle(from, to, faces[i], faces[i + 1], faces[i + 2])
		if hit is Vector3:
			var spot: Vector3 = ceiling.global_transform * (hit as Vector3)
			if absf(spot.y - near) < absf(found - near):
				found = spot.y
	return found
