extends "res://tools/lib/tool_base.gd"

# What a sample of rooms of the real map build on their sides, written as JSON, so that two builds of
# the code can be compared: before and after a change to how sides are built (tests/segments_smoke.gd
# reads the file with --against=). Per room: its wall pieces (every mesh under its sides' shells, with
# its transform in the room and its material) and its openings and doors, and a hash of the lot.
#
# The sample: every room a hand sized, every room of a space that holds one, and 400 more at random
# (seeded), on the shipped layers with a hand's Hobbiton over them (LAYERS: the committed fixture
# data/fixtures/hobbiton_hand.json, whose ten sized rooms are the rooms a hand sized; never the user's live
# overlay).
#
#   ./run.sh --headless --script tools/room_signatures.gd -- --map=/path/to/arda.xml --out=/tmp/sides.json

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
## The overlay laid over the shipped layers for the sample: the fixture with the rooms a hand sized. The shipped
## layers size no room, so without it the sample has no side built in pieces of a sized room and
## tests/segments_smoke.gd checks less (47 sides in pieces with it, 39 without; 2026-10-01).
const HAND: String = "res://data/fixtures/hobbiton_hand.json"

func run() -> void:
	var map_path: String = HeadlessWorld.argument("map")
	var out: String = HeadlessWorld.argument("out")
	var loaded: Dictionary = MapReportTool.load_map(map_path, HeadlessWorld.layers(HAND))
	if loaded.has("error"):
		push_error("The map does not load: %s" % loaded["error"])
		end_test(1)
		return
	var signatures: Dictionary = collect(loaded["catalogue"], loaded["overlay"], self)
	var file := FileAccess.open(out, FileAccess.WRITE)
	file.store_string(JSON.stringify(signatures, "\t", true))
	file.close()
	print("Room signatures: %d rooms written to %s" % [signatures.size(), out])
	end_test(0)

## The rooms signed: every sized room, every room of a space that holds one, 400 more at random.
static func sample(catalogue: MapCatalogue) -> Array[String]:
	var layout: MapLayout = catalogue.layout
	var every: Array = catalogue.rooms.keys()
	every.sort()
	var chosen: Array[String] = []
	var frames: Dictionary[StringName, bool] = {}
	for id: String in every:
		if layout.size_of(id) != Vector2i.ONE:
			chosen.append(id)
			frames[layout.frame_of(id)] = true
	frames.erase(MapLayout.WORLD)
	for id: String in every:
		if frames.has(layout.frame_of(id)) and not chosen.has(id):
			chosen.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2718
	var wanted: int = chosen.size() + 400
	while chosen.size() < wanted:
		var id: String = every[rng.randi_range(0, every.size() - 1)]
		if not chosen.has(id) and catalogue.drawn(id):
			chosen.append(id)
	return chosen

## Every sampled room built alone and signed (signature_of()), by id.
static func collect(catalogue: MapCatalogue, overlay: MapOverlay, tree: SceneTree) -> Dictionary:
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var signatures: Dictionary = {}
	for id: String in sample(catalogue):
		if not catalogue.drawn(id):
			continue
		var view := MapRoomView.new()
		tree.root.add_child(view)
		view.build_map_room(catalogue, overlay, id, buildings)
		signatures[id] = signature_of(view, catalogue.layout.size_of(id) != Vector2i.ONE)
		view.free()
	return signatures

## What one room built on its sides: per side the wall pieces (meshes under the side's shell, their place
## in the room, their mesh and material), whether it is open, its kind, its door; the count of pieces and
## openings; and a hash of it all.
static func signature_of(view: MapRoomView, sized: bool) -> Dictionary:
	var lines: Array[String] = []
	var pieces: int = 0
	var openings: int = 0
	for side: int in range(4):
		lines.append("side %d %s open %s door %s" % [side, view.boundary_styles[side], view.open_sides[side], Grid.SIDES[side] in view.doors])
		if view.open_sides[side]:
			openings += 1
		for child: Node in view.wall_shells[side].find_children("*", "MeshInstance3D", true, false):
			var mesh_view := child as MeshInstance3D
			var placed: Transform3D = view.global_transform.affine_inverse() * mesh_view.global_transform
			lines.append("%d|%s|%s|%s" % [side, describe_mesh(mesh_view.mesh), rounded(placed), describe_material(mesh_view.material_override)])
			pieces += 1
	# The floor (R2e): where its roads leave and how wide, its grain's origin and scale, the sides the land
	# lies across; and where the exits' markers stand.
	for child: Node in RoomGroundFrame.ground_node(view).get_children():
		var floor_view := child as MeshInstance3D
		if floor_view == null or not str(floor_view.name).begins_with("TerrainSurface"):
			continue
		var shaded := floor_view.material_override as ShaderMaterial
		if shaded == null:
			continue
		var words: Array[String] = []
		for name: String in ["map_origin", "room_scale", "road_widths", "edge_widths", "road_offsets", "land_sides"]:
			var value: Variant = shaded.get_shader_parameter(name)
			words.append("%s=%s" % [name, str(value) if value != null else "-"])
		lines.append("floor|" + " ".join(words))
	if view.floor_undrawn:
		var kept: Array[String] = []
		for name: String in ["map_origin", "room_scale", "road_widths", "edge_widths", "road_offsets", "land_sides"]:
			var value: Variant = view.floor_inputs.get(name)
			kept.append("%s=%s" % [name, str(value) if value != null else "-"])
		lines.append("floor|" + " ".join(kept))
	for child: Node in view.get_children():
		if str(child.name).begins_with("ExitWarning_") or str(child.name).begins_with("ExitManner_"):
			var labels: Array[Node] = child.find_children("*", "Label3D", true, false)
			var at: Vector3 = (labels.front() as Node3D).position if not labels.is_empty() else (child as Node3D).position
			lines.append("marker|%s|%.3f,%.3f,%.3f" % [child.name, at.x, at.y, at.z])
	return {"sized": sized, "pieces": pieces, "openings": openings, "hash": "\n".join(lines).sha256_text(), "lines": lines}

static func rounded(placed: Transform3D) -> String:
	var numbers: Array[String] = []
	for axis: Vector3 in [placed.basis.x, placed.basis.y, placed.basis.z, placed.origin]:
		numbers.append("%.3f,%.3f,%.3f" % [axis.x, axis.y, axis.z])
	return " ".join(numbers).replace("-0.000", "0.000")

static func describe_mesh(mesh: Mesh) -> String:
	if mesh == null:
		return "-"
	return mesh.resource_path if not mesh.resource_path.is_empty() else "%s:%s" % [mesh.get_class(), mesh.get_aabb()]

static func describe_material(material: Material) -> String:
	var shaded := material as ShaderMaterial
	if shaded != null:
		var words: Array[String] = [str(shaded.shader.resource_path)]
		for name: String in ["tint", "saturation", "lift"]:
			words.append(str(shaded.get_shader_parameter(name)))
		return ",".join(words)
	var plain := material as StandardMaterial3D
	return str(plain.albedo_color) if plain != null else "-"
