# ticket: FIX.299
extends SceneTree

# A census of stones standing off the land (FIX.299: the user at 261 The Nan Duin, 2026-10-26, "there are floating stones": the
# river room's lip rocks stood against the bank's face rising behind them, half in it and half in the air before it). Every piece
# of the border batches (BarrierBatch: a rock side's and a lip's rock masses, a rim's stones, cairns, the face dressing's scree and
# shingle, the hedges' and walls' pieces) is read against the ground its room seats it on (Placement.view_ground(): the land with
# its cut faces, GroundHeight) at its middle (its origin) and a ring of points over its footprint (FOOT of its mesh's radius at its
# scale), and counted
#   hanging   its box's foot more than OFF over the ground at every point (it stands in the air), or
#   astride   the ground over its footprint rising more than half its height above the ground at its middle, as steep as STEEP
#             (a face runs through it: half of it in the face, the rest standing out of it, as at 261),
# by layer (the batch's accent; "growth" a barrier of growth's) and how far off (the hanging's air, the astride's rise).
#
#   ./run.sh --headless --script tools/floating_stones_census.gd -- --map=$(tools/store_paths.py map) [--room=ID ...] [--list]
#
# --room=ID (repeatable) draws the window round each room as the game does and judges the views within a cell of it; without,
# the map-wide census: every room of the world's frame on the ground storey, built alone (MapRoomView.build_map_room()). --list
# prints every stone off the land.

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")

## How far over the ground at every point of its foot a piece must stand to hang (PassProbe.HANGING).
const OFF: float = 0.3
## The share of a piece's half width its footprint's ring of points stands out at.
const FOOT: float = 0.8
## How steep the ground's rise over a footprint must be (rise over run) to be a face through it.
const STEEP: float = 1.2
## The bins of how far off.
const BINS: Array[float] = [0.6, 1.2, 2.5, 5.0]

var app: Node3D
var counts: Dictionary = {}
var judged: Dictionary = {}
var rows: Array[String] = []

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var rooms: Array[String] = []
	var listing: bool = false
	for from_command_line: String in HeadlessWorld.values("room"):
		rooms.append(from_command_line)
	listing = listing or HeadlessWorld.flag("list")
	app = HeadlessWorld.open_world(self, "floating_stones_census")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	if not rooms.is_empty():
		app.initial_reference = "local:" + rooms[0]
	for i: int in range(3):
		await process_frame
	app.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	while app.loading:
		await process_frame
	for i: int in range(3):
		await process_frame
	if rooms.is_empty():
		map_wide()
	else:
		for room: String in rooms:
			await window_round(room)
	print("floating stones: %d pieces judged, %d off the land (%d hanging over %.1f, %d astride a face)" % [int(judged.get("all", 0)),
		int(counts.get("all", 0)), int(counts.get("hanging", 0)), OFF, int(counts.get("astride", 0))])
	var layers: Array = judged.keys()
	layers.sort()
	for layer: String in layers:
		if layer != "all":
			print("  %-14s %6d judged, %4d off %s" % [layer, int(judged[layer]), int(counts.get(layer, 0)), str(counts.get(layer + " bins", {}))])
	if listing:
		for line: String in rows:
			print("  " + line)
	quit(0)

func window_round(room: String) -> void:
	var catalogue: MapCatalogue = app.catalogue
	if not catalogue.room_table.has(room):
		print("no room %s" % room)
		return
	app.navigator.request_room(room, true)
	await HeadlessWorld.drawn_frames(self, app.window, 3000)
	for frame: int in range(6):
		await process_frame
	var layout: MapLayout = catalogue.layout
	var cell: Vector3i = layout.cell_of(room)
	for other: MapRoomView in app.window.views.values():
		if other == null or not is_instance_valid(other) or not other.is_visible_in_tree():
			continue
		var there: Vector3i = layout.cell_of(other.id)
		if layout.frame_of(other.id) == layout.frame_of(room) and absi(there.x - cell.x) <= 1 and absi(there.y - cell.y) <= 1:
			judge(other)

## The map-wide census: every room of the world's frame on the ground storey, built alone.
func map_wide() -> void:
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var built: int = 0
	var ids: Array = catalogue.room_table.ids()
	ids.sort()
	for id: String in ids:
		if layout.frame_of(id) != MapLayout.WORLD or layout.cell_of(id).z != 0:
			continue
		var view := MapRoomView.new()
		root.add_child(view)
		view.build_map_room(catalogue, app.overlay, id)
		judge(view)
		view.free()
		built += 1
		if built % 2000 == 0:
			print("  ... %d rooms built, %d off so far" % [built, int(counts.get("all", 0))])
	print("map-wide: %d rooms built" % built)

## Every border piece of `view` against the ground it is seated on.
func judge(view: MapRoomView) -> void:
	var ground: Callable = Placement.view_ground(view)
	var into_view: Transform3D = view.global_transform.affine_inverse()
	for piece: Dictionary in BarrierBatch.pieces_under(view):
		var batch: MultiMeshInstance3D = piece["batch"]
		if batch.multimesh == null or batch.multimesh.mesh == null or not batch.is_visible_in_tree():
			continue
		var place: Transform3D = into_view * batch.global_transform * (piece["place"] as Transform3D)
		var box: AABB = place * batch.multimesh.mesh.get_aabb()
		var layer: String = "growth" if bool(piece["growth"]) else str(piece["accent"])
		judged["all"] = int(judged.get("all", 0)) + 1
		judged[layer] = int(judged.get(layer, 0)) + 1
		var verdict: Vector2 = off_the_land(ground, box, place.origin, foot_radius(place, batch.multimesh.mesh.get_aabb()))
		if verdict.x <= 0.0 and verdict.y <= 0.0:
			continue
		var kind: String = "hanging" if verdict.x > 0.0 else "astride"
		var far: float = verdict.x if verdict.x > 0.0 else verdict.y
		counts["all"] = int(counts.get("all", 0)) + 1
		counts[kind] = int(counts.get(kind, 0)) + 1
		counts[layer] = int(counts.get(layer, 0)) + 1
		var bins: Dictionary = counts.get(layer + " bins", {})
		var bin: String = "over %.1f" % BINS[BINS.size() - 1]
		for limit: float in BINS:
			if far <= limit:
				bin = "to %.1f" % limit
				break
		bins[bin] = int(bins.get(bin, 0)) + 1
		counts[layer + " bins"] = bins
		var side: int = int(piece["side"])
		rows.append("%s %s side %s %-8s %s %.2f, %.1f high, at %.1f %.1f %.1f (room frame)" % [view.id, view.terrain,
			Grid.SIDES[side] if side in range(4) else "-", layer, kind, far, box.size.y, box.get_center().x, box.position.y, box.get_center().z])

## A piece's footprint's radius: the larger horizontal half of its mesh's box `mesh_box` at the scale of `place` (a turned piece's
## world box is wider than the piece).
static func foot_radius(place: Transform3D, mesh_box: AABB) -> float:
	return 0.5 * maxf(mesh_box.size.x * place.basis.x.length(), mesh_box.size.z * place.basis.z.length())

## How far a piece standing at `at` (its origin, the room's frame), `radius` round and of world box `box`, stands off the ground
## `ground` (a point of the room's frame -> the height): x its box's foot's least air over the ground at its middle and a ring
## FOOT of its radius out (> OFF: hanging, else 0), y the ground's rise over that ring above the ground at its middle where that
## is more than half its height and as steep as STEEP (astride a face, else 0).
static func off_the_land(ground: Callable, box: AABB, at: Vector3, radius: float) -> Vector2:
	var middle: float = float(ground.call(Vector3(at.x, 0.0, at.z)))
	var least_air: float = box.position.y - middle
	var rise: float = 0.0
	var out: float = maxf(radius * FOOT, 0.001)
	for k: int in range(8):
		var way := Vector3(cos(k * TAU / 8.0), 0.0, sin(k * TAU / 8.0))
		var h: float = float(ground.call(Vector3(at.x, 0.0, at.z) + way * out))
		least_air = minf(least_air, box.position.y - h)
		if h - middle > box.size.y * 0.5 and (h - middle) / out > STEEP:
			rise = maxf(rise, h - middle)
	return Vector2(least_air if least_air > OFF else 0.0, rise)
