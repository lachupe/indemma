# tier: fast
extends "res://tests/test_support.gd"

# The readings' ground cover and particles drawn per room (TODO Y.12; src/runtime/world/place_cover.gd and
# src/runtime/world/place_particles.gd), and the place mist's thinning near the camera (TODO Y.11, src/runtime/world/maze_mist.gd).
#
#   ./run.sh --headless --script tests/place_cover_smoke.gd
#
# No map. First the families: the tool writes each entry's drawn `family` (ARCH.26, data/vocab/ground_families.json;
# the words' sorting is tests/test_readings_ground.py's), the table names only families drawn here, and the shipped
# data/overlays/readings_ground.json has a family for nearly every entry. Then a made-up map: a 5 x 5 forest, every room with fallen leaves or mud and some
# with drips or rain, and a water room with puddles. The covered rooms get pieces in one MultiMesh per family, round
# their middles, standing on their floors; the water room and the rain none; the caps hold at each detail (rooms,
# pieces, emitters, dots); Discovery mode draws nothing for a room not entered; the whole-map view hides both.

const PlaceCover = preload("res://src/runtime/world/place_cover.gd")
const PlaceParticles = preload("res://src/runtime/world/place_particles.gd")
const MazeMist = preload("res://src/runtime/world/maze_mist.gd")

var failed: bool = false

func _initialize() -> void: call_deferred("run")

func frames(count: int) -> void:
	for frame: int in range(count):
		await process_frame

func run() -> void:
	families()
	patches_face_up()
	coats_are_light()
	rime_follows_the_ground()
	shipped()
	await window_rooms()
	await frost_lies_on_the_ground()
	await rime_reaches_every_room()
	await rime_follows_a_late_neighbour()
	print("Place cover smoke: " + ("FAILED" if failed else "ok"))
	end_test(1 if failed else 0)

func families() -> void:
	var table: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/vocab/ground_families.json"))
	check(table is Dictionary, "ground_families.json parses")
	if not table is Dictionary:
		return
	for family: String in table["ground_cover"]["words"]:
		check(PlaceCover.FAMILIES.has(family), "The cover family %s of the table is drawn" % family)
	for family: String in table["particles"]["words"]:
		check(PlaceParticles.FAMILIES.has(family), "The particles family %s of the table is drawn" % family)
	var map := MapCatalogue.new()
	for id: String in ["1", "2"]:
		map.room_table.add(room_record(id, {"name": "A Snowy Glade", "fields": {"terrain": ["FIELD"]}}))
	var overlay := MapOverlay.new()
	overlay.data["rooms"] = {"1": {"ground_cover": {"kind": "snow", "family": "snow"}, "particles": {"kind": "snow", "family": "snow"}},
		"2": {"ground_cover": {"kind": "snow"}, "particles": {"kind": "snow"}}}
	var cover: Dictionary = PlaceCover.entries_of(map, overlay)
	var air: Dictionary = PlaceParticles.entries_of(map, overlay)
	check(cover.keys() == ["1"] and str(cover["1"]["family"]) == "snow" and air.keys() == ["1"],
		"The baked family is drawn; a kind with no family is not: %s %s" % [cover, air])

func patches_face_up() -> void:
	var arrays: Array = PlaceCover.patch_mesh().surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var away: int = 0
	for k: int in range(0, indices.size(), 3):
		var first: Vector3 = points[indices[k]]
		if (points[indices[k + 1]] - first).cross(points[indices[k + 2]] - first).y >= 0.0:
			away += 1
	check(away == 0, "Every triangle of a ground patch faces the sky, or the camera never sees it: %d of %d face down" % [away, indices.size() / 3])

func coats_are_light() -> void:
	var alpha: float = PlaceCover.FAMILIES["snow"]["alpha"]
	check(alpha <= 0.4, "A coat of snow lies lightly, never an opaque sheet: alpha %.2f" % alpha)

## Whether a kind's words name a family of the vocabulary (tools/readings_ground.py family_in(), the one sorting): a kind that
## does and has no family in its entry was withheld, one that names none is a word the vocabulary does not know.
func names_family(kind: String, vocabulary: Dictionary) -> bool:
	var words: PackedStringArray = kind.to_lower().replace(",", "_").replace(" ", "_").replace("'", "_").split("_", false)
	for word: String in words:
		if word in vocabulary["not"]:
			return false
	for word: String in words:
		for family: String in vocabulary["words"]:
			for key: String in vocabulary["words"][family]:
				if word.begins_with(key):
					return true
	return false

## The shipped layer: how many of its entries find a family, and of which.
func shipped() -> void:
	var layer: Variant = JSON.parse_string(FileAccess.get_file_as_string(OverlaySchema.READINGS_GROUND_LAYER))
	check(layer is Dictionary, "readings_ground.json parses")
	if not layer is Dictionary:
		return
	var cover: Dictionary[String, int] = {}
	var air: Dictionary[String, int] = {}
	var cover_all: int = 0
	var air_all: int = 0
	var withheld: int = 0
	var vocabulary: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/vocab/ground_families.json"))["particles"]
	for id: Variant in layer["rooms"]:
		var entry: Dictionary = layer["rooms"][id]
		if entry.get("ground_cover") is Dictionary:
			cover_all += 1
			var family: String = str(entry["ground_cover"].get("family", ""))
			cover[family] = cover.get(family, 0) + 1
		if entry.get("particles") is Dictionary:
			air_all += 1
			var family: String = str(entry["particles"].get("family", ""))
			if family == "" and names_family(str(entry["particles"].get("kind", "")), vocabulary):
				withheld += 1
				continue
			air[family] = air.get(family, 0) + 1
	print("Cover: %d entries, %d drawn: %s" % [cover_all, cover_all - cover.get("", 0), str(cover)])
	print("Particles: %d entries, %d drawn, %d withheld: %s" % [air_all, air_all - air.get("", 0) - withheld, withheld, str(air)])
	check(cover_all > 1500 and cover.get("", 0) < cover_all * 0.1, "Nine in ten cover entries find a family")
	check(air_all > 400 and air.get("", 0) < air_all * 0.05, "Nearly every particles entry finds a family or says why it is withheld")

func add_room(map: MapCatalogue, id: String, cell: Vector3i, terrain: String, exits: Dictionary) -> void:
	var built: Dictionary = {}
	for direction: String in exits:
		built[direction] = {"flags": ["EXIT"], "outgoing": [str(exits[direction])], "door_name": "", "door_flags": [], "fields": {}}
	map.index_room({"room_id": id, "server_id": "", "name": "Room " + id, "attributes": {},
		"map_position_enu": [cell.x, cell.y, cell.z], "fields": {"terrain": [terrain]}, "exits": built})

func room_id(x: int, y: int) -> String:
	return "%d" % (1 + x + y * 5)

func window_rooms() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	for y: int in range(5):
		for x: int in range(5):
			var exits: Dictionary = {}
			if x > 0: exits["west"] = room_id(x - 1, y)
			if x < 4: exits["east"] = room_id(x + 1, y)
			if y > 0: exits["south"] = room_id(x, y - 1)
			if y < 4: exits["north"] = room_id(x, y + 1)
			if x == 4 and y == 0: exits["east"] = "26"
			add_room(map, room_id(x, y), Vector3i(x, y, 0), "FOREST", exits)
			var leaves: bool = (x + y) % 2 == 0
			var entry: Dictionary = {"ground_cover": {"kind": "fallen_leaves" if leaves else "mud", "family": "leaves" if leaves else "mud", "amount": "deep"}}
			if x < 3 and y < 4:
				entry["particles"] = {"kind": "drips", "family": "drips"} if x != 1 else {"kind": "rain"}
			overlay.set_room_entry(room_id(x, y), entry)
	add_room(map, "26", Vector3i(5, 0, 0), "WATER", {"west": room_id(4, 0)})
	overlay.set_room_entry("26", {"ground_cover": {"kind": "puddles", "family": "puddle"}, "particles": {"kind": "spray", "family": "spray"}})
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	await frames(3)
	var cover: Node = window.place_cover
	var air: Node = window.place_particles
	cover.detail = "normal"
	air.detail = "normal"
	await frames(2)
	check(cover.get_parent() == window and air.get_parent() == window, "The window holds both")
	check(window.desired.size() == 26, "The window holds all 26 rooms: %d" % window.desired.size())
	print("Covered %d rooms (%d pieces), particles in %d rooms (%d dots); skipped %s" % [cover.covered.size(),
		cover.piece_count(), air.emitters.size(), air.dot_count(), str(cover.skipped)])
	check(not "26" in cover.covered and cover.pieces_for("26").is_empty(), "No cover on water")
	check(cover.covered.size() > 10 and cover.covered.size() <= PlaceCover.DETAIL["normal"]["rooms"], "Rooms covered, capped")
	check(cover.layers.has("leaves") and cover.layers.has("mud") and cover.layers["leaves"].visible, "A layer per family")
	check(not cover.layers.has("puddle") or cover.layers["puddle"].multimesh.instance_count == 0, "No puddles drawn")
	for layer: MultiMeshInstance3D in cover.layers.values():
		check(layer.multimesh.instance_count <= PlaceCover.MOST_PER_FAMILY, "A family is capped")
		check(layer.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "No shadows")
	# Each piece round its room's middle, on its floor, and not in rows: no two at the same distance and angle.
	var round_ok: bool = true
	var floor_ok: bool = true
	for id: String in cover.covered:
		var middle: Vector3 = window.center(id)
		var pieces: Array = cover.pieces_for(id)
		check(pieces.size() >= 5, "Room %s has pieces: %d" % [id, pieces.size()])
		for piece: Array in pieces:
			var at: Vector3 = (piece[1] as Transform3D).origin
			if Vector2(at.x - middle.x, at.z - middle.z).length() > Grid.SIZE * 0.5 * PlaceCover.SPREAD + 0.01:
				round_ok = false
			if absf(at.y - middle.y) > PlaceCover.FLOOR_REACH + 0.5:
				floor_ok = false
	check(round_ok, "Every piece lies in its room's round area")
	check(floor_ok, "Every piece lies near its room's floor")
	# Particles: drips in rooms with them, none for rain, none on the water room's spray once out of the nearest.
	for id: String in air.emitters:
		var kind: String = str(overlay.data["rooms"][id]["particles"]["kind"])
		check(kind != "rain", "No particles for rain (room %s)" % id)
		check(air.emitters[id].amount <= PlaceParticles.AMOUNT_MOST, "A room's dots are capped")
	check(air.emitters.size() > 0 and air.emitters.size() <= PlaceParticles.DETAIL["normal"]["rooms"], "Emitters, capped: %d" % air.emitters.size())
	# The Laptop detail: fewer rooms, fewer pieces.
	var normal_pieces: int = cover.piece_count()
	cover.detail = "near"
	air.detail = "near"
	await frames(2)
	check(cover.covered.size() <= PlaceCover.DETAIL["near"]["rooms"] and cover.piece_count() < normal_pieces,
		"Near detail covers fewer rooms with fewer pieces: %d, %d" % [cover.covered.size(), cover.piece_count()])
	check(air.emitters.size() <= PlaceParticles.DETAIL["near"]["rooms"], "Near detail: at most %d emitters" % PlaceParticles.DETAIL["near"]["rooms"])
	cover.detail = "normal"
	air.detail = "normal"
	await frames(2)
	# Discovery mode: only the rooms entered.
	var knowledge := ProfileKnowledge.new()
	knowledge.persist = false
	for id: String in ["1", "2", "6"]:
		knowledge.record_visit(map, id, "live")
	DiscoveryPolicy.of(map).configure(map, knowledge.data, true)
	await frames(3)
	var only: bool = true
	for id: String in cover.covered:
		if not id in ["1", "2", "6"]:
			only = false
	for id: String in air.emitters:
		if not id in ["1", "2", "6"]:
			only = false
	check(only and cover.covered.size() > 0 and cover.skipped.get("3", "") == "not entered", "Discovery: only rooms entered: %s" % str(cover.covered))
	DiscoveryPolicy.of(map).configure(map, knowledge.data, false)
	await frames(3)
	check(cover.covered.size() > 10, "The mode off covers them all again")
	window.details_shown = false
	await frames(2)
	check(not cover.visible and not air.visible, "Hidden in the whole-map view")
	# The place mist thins near the camera; the maze's does not.
	var mist: Node = window.maze_mist
	var place: ShaderMaterial = mist.place_instance.material_override
	var maze: ShaderMaterial = mist.mesh_instance.material_override
	check(is_equal_approx(float(place.get_shader_parameter("near_to")), MazeMist.NEAR_TO)
		and float(place.get_shader_parameter("near_least")) < 0.5, "The place mist thins near the camera")
	var maze_near: Variant = maze.get_shader_parameter("near_to")
	check(maze_near == null or float(maze_near) == 0.0, "The maze's mist does not")
	knowledge.free()
	window.queue_free()
	await frames(2)

func drawn_frost(cover: Node) -> PackedVector3Array:
	var points := PackedVector3Array()
	for child: Node in cover.get_children():
		var many := child as MultiMeshInstance3D
		if many != null and many.visible:
			var faces: PackedVector3Array = many.multimesh.mesh.get_faces()
			for k: int in range(many.multimesh.instance_count):
				var placed: Transform3D = many.transform * many.multimesh.get_instance_transform(k)
				for point: Vector3 in faces:
					points.append(placed * point)
		var one := child as MeshInstance3D
		if one != null and one.visible and one.mesh != null:
			for point: Vector3 in one.mesh.get_faces():
				points.append(one.transform * point)
	for k: int in range(0, points.size(), 3):
		points.append((points[k] + points[k + 1] + points[k + 2]) / 3.0)
	return points

class Uneven extends ShapedRooms:
	var window: MapWindow
	func surface_room(point: Vector3) -> Dictionary:
		var nearest: MapRoomView = null
		for view: MapRoomView in window.views.values():
			if view.is_inside_tree() and (nearest == null
					or point.distance_squared_to(view.global_position) < point.distance_squared_to(nearest.global_position)):
				nearest = view
		if nearest == null:
			return {}
		var floor_y: float = nearest.global_position.y + GroundField.floor_offset(nearest)
		return {"y": floor_y + 0.4 * sin(point.x * 1.5) * cos(point.z * 1.2), "room": nearest}

func frost_lies_on_the_ground() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	for y: int in range(3):
		for x: int in range(3):
			var exits: Dictionary = {}
			if x > 0: exits["west"] = "%d" % (y * 3 + x)
			if x < 2: exits["east"] = "%d" % (y * 3 + x + 2)
			if y > 0: exits["south"] = "%d" % (y * 3 + x - 2)
			if y < 2: exits["north"] = "%d" % (y * 3 + x + 4)
			var id: String = "%d" % (y * 3 + x + 1)
			add_room(map, id, Vector3i(x, y, 0), "HILLS", exits)
			overlay.set_room_entry(id, {"ground_cover": {"kind": "frost", "family": "frost"}})
	var window := MapWindow.new()
	var uneven := Uneven.new()
	uneven.window = window
	window.shaped = uneven
	root.add_child(window)
	window.configure(map, overlay, "5")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	var cover: Node = window.place_cover
	cover.detail = "normal"
	await frames(90)
	var points: PackedVector3Array = drawn_frost(cover)
	var field := FigureWalk.over_rooms(window)
	var read: int = 0
	var off: int = 0
	var worst: float = 0.0
	for point: Vector3 in points:
		var ground: float = cover.ground_at(window, field, point, point.y)
		if is_nan(ground):
			continue
		read += 1
		var away: float = absf(point.y - ground)
		worst = maxf(worst, away)
		if away > 0.1:
			off += 1
	print("Frost on uneven ground: %d points drawn, %d off the ground, worst %.2f" % [read, off, worst])
	check(read > 100, "Frost is drawn on uneven ground: %d points" % read)
	check(off <= read / 100, "Frost follows the ground, no flat piece cuts through it or hangs over it: %d of %d points off, worst %.2f" % [off, read, worst])
	window.queue_free()
	await frames(2)

func rime_follows_the_ground() -> void:
	var hills := func(x: float, z: float, _near_y: float) -> float:
		return sin(x * 0.7) * 0.6 + cos(z * 0.9) * 0.4
	var patch: Array = ["frost", Transform3D(Basis.IDENTITY.scaled(Vector3(3.0, 1.0, 3.0)), Vector3(1.0, 0.0, 2.0)), Color.WHITE]
	var drape := PlaceCover.PlaceRime.new([patch], 1.0)
	var looks: int = 1
	while not drape.read(hills, 0):
		looks += 1
	var arrays: Array = drape.arrays(0.02)
	var points: PackedVector3Array = arrays[0]
	var indices: PackedInt32Array = arrays[2]
	var unseated: int = 0
	var low: float = INF
	var high: float = -INF
	for point: Vector3 in points:
		if absf(point.y - 0.02 - float(hills.call(point.x, point.z, 0.0))) > 0.001:
			unseated += 1
		low = minf(low, point.y)
		high = maxf(high, point.y)
	var long: int = 0
	var away: int = 0
	for k: int in range(0, indices.size(), 3):
		for side: int in range(3):
			if points[indices[k + side]].distance_to(points[indices[k + (side + 1) % 3]]) > PlaceCover.PlaceRime.MAX_EDGE:
				long += 1
		if (points[indices[k + 1]] - points[indices[k]]).cross(points[indices[k + 2]] - points[indices[k]]).y >= 0.0:
			away += 1
	check(looks > 1, "A spent budget leaves the rest of a room's rime to the next frame: %d looks" % looks)
	check(points.size() > 50 and unseated == 0, "Every corner of rime sits on the ground under it: %d of %d off" % [unseated, points.size()])
	check(high - low > 0.4, "Rime rises and falls with the ground: %.2f" % (high - low))
	check(long == 0, "No piece of rime bridges a gap or a drop: %d edges too long" % long)
	check(away == 0, "Every triangle of rime faces the sky: %d face down" % away)

func rime_reaches_every_room() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	for x: int in range(3):
		var exits: Dictionary = {}
		if x > 0: exits["west"] = "%d" % x
		if x < 2: exits["east"] = "%d" % (x + 2)
		add_room(map, "%d" % (x + 1), Vector3i(x, 0, 0), "FIELD", exits)
		overlay.set_room_entry("%d" % (x + 1), {"ground_cover": {"kind": "frost", "family": "frost"}})
	var window := MapWindow.new()
	root.add_child(window)
	window.configure(map, overlay, "2")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	var cover: Node = window.place_cover
	cover.detail = "normal"
	await frames(90)
	var reached: int = 0
	var faces: PackedVector3Array = cover.rime.mesh.get_faces() if cover.rime != null and cover.rime.visible else PackedVector3Array()
	for id: String in cover.covered:
		var middle: Vector3 = window.center(id)
		for point: Vector3 in faces:
			if Vector2(point.x - middle.x, point.z - middle.z).length() < Grid.SIZE * 0.25:
				reached += 1
				break
	check(cover.covered.size() == 3 and reached == 3, "Rime reaches every covered room: %d of %d" % [reached, cover.covered.size()])
	window.queue_free()
	await frames(2)

class Late extends ShapedRooms:
	var window: MapWindow

	func surface_room(point: Vector3) -> Dictionary:
		var view: MapRoomView = window.views.get("2") as MapRoomView
		if view == null or not view.is_inside_tree():
			return {}
		var local: Vector3 = view.to_local(point)
		if maxf(absf(local.x), absf(local.z)) > Grid.SIZE * 0.5:
			return {}
		return {"y": view.global_position.y + GroundField.floor_offset(view) + 0.8, "room": view}

func rime_follows_a_late_neighbour() -> void:
	var map := MapCatalogue.new()
	var overlay := MapOverlay.new()
	add_room(map, "1", Vector3i(0, 0, 0), "FIELD", {"east": "2"})
	add_room(map, "2", Vector3i(1, 0, 0), "FIELD", {"west": "1"})
	overlay.set_room_entry("1", {"ground_cover": {"kind": "frost", "family": "frost"}})
	var window := MapWindow.new()
	var late := Late.new()
	late.window = window
	window.shaped = late
	root.add_child(window)
	window.configure(map, overlay, "1")
	await await_frames_until(func() -> bool: return window.drawn_whole())
	var cover: Node = window.place_cover
	cover.detail = "normal"
	window.discard_view("2")
	cover.forget_pieces()
	cover.rebuild()
	await frames(90)
	var edge: float = (window.center("1").x + window.center("2").x) * 0.5
	var beyond: int = 0
	for point: Vector3 in drawn_frost(cover):
		beyond += 1 if point.x > edge + 0.6 else 0
	check(beyond > 0, "Rime does not wait for a neighbour that is not being built: %d corners beyond the room's edge" % beyond)
	window.pending.append("2")
	await await_frames_until(func() -> bool: return window.views.has("2") and window.drawn_whole())
	await frames(90)
	var field := FigureWalk.over_rooms(window)
	var read: int = 0
	var off: int = 0
	for point: Vector3 in drawn_frost(cover):
		var ground: float = cover.ground_at(window, field, point, point.y)
		if point.x <= edge + 0.6 or is_nan(ground):
			continue
		read += 1
		off += 1 if absf(point.y - ground) > 0.1 else 0
	check(read > 0 and off == 0, "Rime over a neighbour built last takes its ground: %d of %d corners off" % [off, read])
	window.queue_free()
	await frames(2)
