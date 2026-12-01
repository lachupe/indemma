# ticket: FIX.481
extends SceneTree

# Waterfront decks against their water (FIX.481, the user at On a Dock 709: "the pier is still under water"). For every room
# drawn as a waterfront's deck (MapPresentation.waterfront_deck()), the room is built as the game builds it and this prints its
# deck's top (the waterfront item's holder, the planks' top), the highest drawn water under the deck's footprint
# (GroundHeight.deck_water_of(), else water_near() within half a cell) and the clearance between them; a deck whose top stands less than
# LandCodecs.DECK_THICKNESS over its water has its planks in the water. The last line counts them.
#
#   ./run.sh --headless --script tools/deck_water_probe.gd -- --map=$(tools/store_paths.py map) [--rooms=709,99150]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Probe = preload("res://tools/figures_ground_probe.gd")

var app: Node3D

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	if map_path.is_empty():
		quit(2)
		return
	app = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	var rooms: PackedStringArray = HeadlessWorld.list("rooms")
	if rooms.is_empty():
		for id: String in app.catalogue.rooms:
			if not MapPresentation.waterfront_deck(app.catalogue, app.overlay, id, app.catalogue.layout).is_empty():
				rooms.append(id)
	var wet: int = 0
	var measured: int = 0
	for id: String in rooms:
		app.navigator.request_room(id, true)
		await Probe.settle(self, app)
		var row: Dictionary = measure(id)
		print(row["line"])
		if row.has("clear"):
			measured += 1
			if float(row["clear"]) < LandCodecs.DECK_THICKNESS:
				wet += 1
	print("decks measured %d of %d; planks in the water (top under DECK_THICKNESS %.2f over the water): %d" % [measured, rooms.size(), LandCodecs.DECK_THICKNESS, wet])
	quit(0)

func measure(id: String) -> Dictionary:
	var name: String = str(app.catalogue.rooms[id].get("name", "")) if app.catalogue.rooms[id] is Dictionary else ""
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		return {"line": "%s %s: no view" % [id, name]}
	var holder: Node3D = null
	for found: Node in view.find_children("*", "Node3D", true, false):
		if found.has_meta(Placement.WATER) or (found.name == "bridge" and found.get_parent().name == "Props" and found.has_meta("extent")):
			holder = found as Node3D
			if found.has_meta(Placement.WATER):
				break
	if holder == null:
		var names: PackedStringArray = []
		for found: Node in view.find_children("*", "Node3D", true, false):
			if found.has_meta("extent"):
				names.append("%s(%s)" % [found.name, found.get_parent().name])
		return {"line": "%s %s: no deck drawn (frame %s) among %s" % [id, name, app.catalogue.layout.frame_of(id), ", ".join(names)]}
	var ground: GroundHeight = app.catalogue.layout.ground
	var top: float = holder.global_position.y
	# the drawn water at the deck's middle (water.bin, the bake's one level there), else the highest within half a cell of the holder
	var water: float = ground.deck_water_of(id)
	if is_nan(water):
		water = ground.water_near(holder.global_position.x, holder.global_position.z, Grid.SIZE * 0.5)
	if is_nan(water):
		water = -INF
	if water == -INF:
		return {"line": "%s %s: deck top %.2f, no drawn water under it (frame %s)" % [id, name, top, app.catalogue.layout.frame_of(id)]}
	return {"clear": top - water, "line": "%s %s: deck top %.3f, water %.3f, clear %.3f%s" % [id, name, top, water, top - water,
		"  PLANKS IN THE WATER" if top - water < LandCodecs.DECK_THICKNESS else ""]}
