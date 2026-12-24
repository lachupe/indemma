extends SceneTree

# What a room builds, whole, as text: every node under its view in the order it stands (class, name, place, mesh,
# material, a batch's instances, its metas) and what the view keeps of its sides. For telling two builds of the code
# apart, or two ways of building one room (TODO P.13 stage 2: a room built in steps with its bands and floor made on a
# worker against the same room built at once; tests/reach_preload_smoke.gd uses fingerprint()). tools/room_signatures.gd
# signs the walls' MeshInstance3Ds alone; this also covers the MultiMesh batches (the bands, the terrain's dressing),
# the floor, the props and the lamps.
#
#   ./run.sh --headless --script tools/room_fingerprint.gd -- --map=$(tools/store_paths.py map) --out=/tmp/rooms.json \
#       [--around=1917,117184,90,4951] [--reach=4] [--against=/tmp/before.json] [--reverse] [--steps] [--kit] [--flat]
#       [--rooms=8467,8469]
#
# --rooms builds exactly those rooms, on the game's own layers (no fixture layer, no sample): a ticket's rooms before and
# after a package (tools/land_package.sh, FIX.791 step 5: a pass needs its room changed).
#
# The sample: tools/room_signatures.gd's (every sized room, the rooms of their spaces, 400 at random) and the rooms
# within --reach cells of each room of --around (open country, where the bands are). Each room is built alone, as
# MapWindow.make_room() builds it (build_map_room(), MapProps, BridgeAbutment, the rock's layer). --against compares with a file written
# before and says which rooms differ and their first differing line; exit 1 if any does. --reverse builds the sample
# last to first: against a file written first to last it shows what follows the order of the builds (nothing should).
# --steps builds each room in steps, its plan made on a worker thread (RoomPlans); --kit at once with the kit's table
# shared as a window shares it: against a file written without either, a room built in steps is a room built at once.
# --flat tells a side's border pieces one line a piece, sorted, after the rest of the room, whether each is a node or an
# instance of a side's batch (BarrierBatch): against a --flat file of a build that drew them one node each, the batches
# draw the same pieces in the same place, mesh, colour and lift (FEAT.91 package 2).
#
# Headless, a MultiMesh's transforms and a mesh's arrays cannot be read back, so a batch is told by the placements
# kept beside it (meta "placements") and a mesh made in code by its bounds.

const MapReportTool = preload("res://tools/map_report.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const RoomSignatures = preload("res://tools/room_signatures.gd")
const SpaceRoots = preload("res://tools/lib/space_roots.gd")
const RoomAround = preload("res://tools/lib/room_around.gd")
const HAND: String = "res://data/fixtures/hobbiton_hand.json"
const FORMAT_KEY: String = "_format"
const FORMAT: String = "views+entrances+around-1"
const LONGEST: int = 600

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var only: PackedStringArray = HeadlessWorld.argument("rooms").split(",", false)
	var loaded: Dictionary = MapReportTool.load_map(HeadlessWorld.argument("map"), HeadlessWorld.layers("" if not only.is_empty() else HAND))
	if loaded.has("error"):
		push_error("The map does not load: %s" % loaded["error"])
		quit(1)
		return
	var catalogue: MapCatalogue = loaded["catalogue"]
	var overlay: MapOverlay = loaded["overlay"]
	var ids: Array[String] = []
	if only.is_empty():
		ids = RoomSignatures.sample(catalogue)
	else:
		for id: String in only:
			ids.append(id)
	var layout: MapLayout = catalogue.layout
	var reach: float = float(HeadlessWorld.argument("reach", "4"))
	for around: String in ("" if not only.is_empty() else HeadlessWorld.argument("around", "1917,117184,90,4951,2661")).split(",", false):
		if not catalogue.rooms.has(around):
			continue
		for id: String in RectIndex.near_point(layout, layout.centre_of(around), reach, layout.frame_of(around), layout.storey_of(around)):
			if not ids.has(id):
				ids.append(id)
	# Built last to first: what a room builds must not follow which rooms were built before it in the process.
	if HeadlessWorld.flag("reverse"):
		ids.reverse()
	var buildings := BuildingIndex.new()
	buildings.configure(catalogue)
	var around_rooms := RoomAround.new(catalogue, overlay, (loaded["result"] as BakedMapLoad.Loaded).surface)
	var prints: Dictionary = {}
	var began: int = Time.get_ticks_msec()
	# --steps: each room built in steps as the window builds a room out of sight (RoomPlans: its bands' bodies and its
	# floor's arrays on a worker thread, laid when made); --kit: at once, with a window's shared table of the kit.
	var steps: bool = HeadlessWorld.flag("steps")
	var flat: bool = HeadlessWorld.flag("flat")
	var plans: RoomPlans = RoomPlans.new() if steps or HeadlessWorld.flag("kit") else null
	var main_usec: int = 0
	var entrance_usec: int = 0
	var around_usec: int = 0
	var roots_built: int = 0
	for id: String in ids:
		if not catalogue.drawn(id):
			continue
		var from: int = Time.get_ticks_usec()
		var view := MapRoomView.new()
		view.miniature = layout.realised(id)
		view.plans = plans
		root.add_child(view)
		RoomPlans.build(plans if steps else null, view, false, view.build_map_room.bind(catalogue, overlay, id, buildings),
			func() -> void:
				RoomMaterials.dress(view, catalogue, overlay)
				MapProps.build(view, catalogue, overlay)
				BridgeAbutment.build(view, catalogue)
				view.mark_rock())
		main_usec += Time.get_ticks_usec() - from
		var rounds: int = 0
		while steps and view.plan_pending and rounds < 8:
			rounds += 1
			plans.queue.drain()
			from = Time.get_ticks_usec()
			plans.poll(1 << 20)
			plans.finish_ready()
			main_usec += Time.get_ticks_usec() - from
		if view.plan_pending:
			push_error("Room %s still waits for its plan" % id)
		from = Time.get_ticks_usec()
		var entrance_lines: Array[String] = entrances(root, catalogue, overlay, buildings, id)
		entrance_usec += Time.get_ticks_usec() - from
		roots_built += entrance_lines.filter(func(line: String) -> bool: return line.begins_with("entrance ")).size()
		from = Time.get_ticks_usec()
		var around_lines: Array[String] = around(around_rooms, id)
		around_usec += Time.get_ticks_usec() - from
		prints[id] = fingerprint(view, flat, entrance_lines + around_lines)
		view.free()
	var rooms: int = maxi(prints.size(), 1)
	print("Room fingerprints: %d rooms in %d ms, %d entrance roots in %.2f ms a room, what lies round it in %.2f" % [
		prints.size(), Time.get_ticks_msec() - began, roots_built, entrance_usec / 1000.0 / rooms, around_usec / 1000.0 / rooms])
	if plans != null:
		print("Built in steps: %d rooms handed to a worker, %d laid from its plan, %d finished at once, %d bands sent back for a piece of the kit, %d made on the main thread after all, the main thread's part %.2f ms a room" % [
			plans.started, plans.laid, plans.finished_at_once, plans.missed_bands, plans.bands_at_once, main_usec / 1000.0 / maxi(prints.size(), 1)])
	prints[FORMAT_KEY] = FORMAT
	var out: String = HeadlessWorld.argument("out")
	if not out.is_empty():
		var file := FileAccess.open(out, FileAccess.WRITE)
		file.store_string(JSON.stringify(prints, "\t", true))
		file.close()
	var against: String = HeadlessWorld.argument("against")
	if against.is_empty():
		quit(0)
		return
	var before: Variant = JSON.parse_string(FileAccess.get_file_as_string(against))
	if not before is Dictionary:
		push_error("The file to compare with does not read: " + against)
		quit(1)
		return
	if (before as Dictionary).get(FORMAT_KEY, "") != FORMAT:
		push_error("The file to compare with is a print of another format (%s, this is %s): no word" % [(before as Dictionary).get(FORMAT_KEY, "none"), FORMAT])
		quit(1)
		return
	var differing: int = 0
	for id: String in prints:
		if id == FORMAT_KEY or not (before as Dictionary).has(id):
			continue
		var was: Array = before[id]
		var now: Array = prints[id]
		if was == now:
			continue
		differing += 1
		if differing <= 12:
			for index: int in range(maxi(was.size(), now.size())):
				var a: String = str(was[index]) if index < was.size() else "(none)"
				var b: String = str(now[index]) if index < now.size() else "(none)"
				if a != b:
					print("DIFFERS room %s line %d of %d/%d\n  before: %s\n  now:    %s" % [id, index, was.size(), now.size(), a.left(400), b.left(400)])
					break
	print("Room fingerprints against %s: %d of %d rooms differ" % [against, differing, prints.size() - 1])
	quit(1 if differing > 0 else 0)

## A room as built, as lines of text: what the view keeps of its sides, then every node under it, depth first in the
## order it stands.
static func fingerprint(view: MapRoomView, flat: bool = false, other_lines: Array[String] = []) -> Array[String]:
	var lines: Array[String] = []
	lines.append("room %s terrain %s sky %s indoor %s bridge %s aloft %s frontage %d" % [view.id, view.terrain, view.sky, view.indoor,
		view.bridge, view.aloft, view.frontage])
	lines.append("sides kinds %s caves %s open %s mouths %s wide %s buildings %s doors %s away %s climbs %s faces %s" % [
		view.boundary_styles, view.cave_sides, view.open_sides, view.mouth_sides, view.wide_sides, view.building_sides, view.doors,
		view.doors_away, view.climb_sides, view.door_faces])
	var depths: PackedStringArray = []
	for depth: float in view.band_depths:
		depths.append("%.4f" % depth)
	var ends: PackedStringArray = []
	for end: Vector2 in view.band_ends:
		ends.append("%.4f:%.4f" % [end.x, end.y])
	lines.append("bands depths %s ends %s" % [",".join(depths), ",".join(ends)])
	lines.append("ways %s paths %s kept_clear %s" % [view.vertical_exits, view.paths, view.kept_clear])
	var anchors: Array = view.anchors.keys()
	anchors.sort()
	for key: Variant in anchors:
		lines.append("anchor %s %s" % [key, told(view.anchors[key])])
	for meta: String in sorted_metas(view):
		lines.append("meta %s %s" % [meta, told(view.get_meta(meta))])
	if flat:
		var told_pieces: Array[String] = []
		walk(view, view, "", lines, told_pieces)
		told_pieces.sort()
		lines.append_array(told_pieces)
	else:
		walk(view, view, "", lines)
	lines.append_array(other_lines)
	return lines

static func entrances(parent: Node, catalogue: MapCatalogue, overlay: MapOverlay, index: BuildingIndex, room: String) -> Array[String]:
	var lines: Array[String] = []
	for entry: Dictionary in SpaceRoots.wanted(catalogue, room):
		var made: LocalSpaceRoot = SpaceRoots.build(parent, catalogue, overlay, index, room, entry)
		lines.append("entrance %s from %s" % [entry["key"], room])
		lines.append_array(root_lines(made))
		made.free()
	return lines

static func around(rooms: RoomAround, id: String) -> Array[String]:
	var lines: Array[String] = []
	var rows: Dictionary[String, Variant] = rooms.rows_of(id)
	for part: String in rows:
		var words: String = told(rows[part])
		lines.append("around %s %s" % [part, words if words.length() <= LONGEST else words.sha256_text().left(16)])
	return lines

static func root_lines(made: LocalSpaceRoot) -> Array[String]:
	var lines: Array[String] = ["%s %s %s" % [made.name, made.display, place(made.transform)]]
	for meta: String in sorted_metas(made):
		lines.append("meta %s %s" % [meta, told(made.get_meta(meta))])
	walk(null, made, "", lines)
	return lines

## By their text: StringNames sort by where they are kept, which follows what the process named first.
static func sorted_metas(node: Object) -> Array:
	var names: Array = []
	for meta: StringName in node.get_meta_list():
		names.append(str(meta))
	names.sort()
	return names

## `pieces` (--flat, FEAT.91 package 2): a side's border pieces are told into it one line a piece (pieces_of()), whether each is
## a node of its own or an instance of a side's batch (BarrierBatch), and are left out of the walk; fingerprint() appends them
## sorted after the rest of the room. A build of a side piece by piece and a build of it in batches then print the same where
## they draw the same.
static func walk(view: MapRoomView, node: Node, path: String, lines: Array[String], pieces: Variant = null) -> void:
	var index: int = 0
	for child: Node in node.get_children():
		if pieces != null and BarrierFacts.of(child) != null and (child is MeshInstance3D or child is MultiMeshInstance3D):
			(pieces as Array[String]).append_array(pieces_of(child as GeometryInstance3D, path))
			continue
		# A name the engine gave (a node added with none) holds a counter of the process: its place among its
		# siblings tells it instead.
		var name: String = str(child.name)
		if name.begins_with("@") or name.begins_with("_"):
			name = "#%d" % index
		var here: String = path + "/" + name
		var words: PackedStringArray = [here, child.get_class()]
		var spatial := child as Node3D
		if spatial != null:
			words.append(place(spatial.transform))
			words.append("shown" if spatial.visible or spatial.is_in_group(InsideOnly.LEAVES) else "hidden")
		var mesh_view := child as MeshInstance3D
		if mesh_view != null:
			words.append("mesh " + mesh_words(mesh_view.mesh))
			words.append("material " + material_words(mesh_view.material_override))
			words.append("shadow %d layers %d" % [mesh_view.cast_shadow, mesh_view.layers])
		var batch := child as MultiMeshInstance3D
		if batch != null and batch.multimesh != null:
			words.append("batch of %d mesh %s colours %s" % [batch.multimesh.instance_count, mesh_words(batch.multimesh.mesh),
				batch.multimesh.use_colors])
			words.append("material " + material_words(batch.material_override))
			words.append("shadow %d layers %d" % [batch.cast_shadow, batch.layers])
		var label := child as Label3D
		if label != null:
			words.append("text %s size %d pixel %.5f colour %s" % [label.text.c_escape(), label.font_size, label.pixel_size,
				label.modulate.to_html()])
		var light := child as Light3D
		if light != null:
			words.append("light %s energy %.3f" % [light.light_color.to_html(), light.light_energy])
		for meta: String in sorted_metas(child):
			words.append("meta %s=%s" % [meta, told(child.get_meta(meta))])
		var groups: Array = []
		for group: StringName in child.get_groups():
			# (the probes' own mark of a barrier side, FEAT.91 package 1, draws nothing)
			if not str(group).begins_with("_") and group != RoomBorders.BARRIER:
				groups.append(str(group))
		if not groups.is_empty():
			groups.sort()
			words.append("groups %s" % ",".join(PackedStringArray(groups)))
		lines.append(" ".join(words))
		walk(view, child, here, lines, pieces)
		index += 1

## A side's border piece (a node of its own) or each instance of a batch of them (BarrierBatch: meta "placements",
## "colours", "lifts"), one line each (--flat): where it stands under `path`, its mesh, its material with the batch's
## colour taken into the tint as the palette's shader takes it (palette.gdshaderinc), its lift and its metas.
static func pieces_of(node: GeometryInstance3D, path: String) -> Array[String]:
	var made: Array[String] = []
	var shadow: String = "shadow %d twin %s layers %d shown %s" % [node.cast_shadow, node.has_node(NodePath(DrawReach.TREE_SHADOW_TWIN)),
		node.layers, node.visible]
	var metas: String = "accent %s side %s door %s" % [BarrierFacts.accent_of(node), BarrierFacts.side_of(node),
		BarrierFacts.of(node) != null and BarrierFacts.of(node).door]
	var single := node as MeshInstance3D
	if single != null:
		var placed: Dictionary = single.get_meta(Placement.META, {})
		made.append("piece %s %s mesh %s at %s material %s lift %.4f %s" % [path, metas, mesh_words(single.mesh),
			place(single.transform), material_words(single.material_override), float(placed.get("lift", 0.0)), shadow])
		return made
	var batch := node as MultiMeshInstance3D
	var placements: Array = BatchPoses.of(batch)
	var colours: PackedColorArray = batch.get_meta("colours", PackedColorArray())
	var lifts: PackedFloat32Array = BarrierFacts.of(batch).lifts if BarrierFacts.of(batch) != null else PackedFloat32Array()
	var base := batch.material_override as ShaderMaterial
	for i: int in range(placements.size()):
		var own: ShaderMaterial = base.duplicate() as ShaderMaterial
		var tint: Color = base.get_shader_parameter("tint")
		var colour: Color = colours[i] if i < colours.size() else Color.WHITE
		own.set_shader_parameter("tint", Color(tint.r * colour.r, tint.g * colour.g, tint.b * colour.b, tint.a * colour.a))
		made.append("piece %s %s mesh %s at %s material %s lift %.4f %s" % [path, metas, mesh_words(batch.multimesh.mesh),
			place(batch.transform * (placements[i] as Transform3D)), material_words(own), lifts[i] if i < lifts.size() else 0.0, shadow])
	return made

static func place(at: Transform3D) -> String:
	var numbers: PackedStringArray = []
	for axis: Vector3 in [at.basis.x, at.basis.y, at.basis.z, at.origin]:
		numbers.append("%.4f,%.4f,%.4f" % [axis.x, axis.y, axis.z])
	return " ".join(numbers).replace("-0.0000", "0.0000")

static func mesh_words(mesh: Mesh) -> String:
	if mesh == null:
		return "-"
	if not mesh.resource_path.is_empty():
		return mesh.resource_path
	var box: AABB = mesh.get_aabb()
	var materials: PackedStringArray = []
	for surface: int in range(mesh.get_surface_count()):
		materials.append(material_words(mesh.surface_get_material(surface)))
	return "%s[%d surfaces, %.4f,%.4f,%.4f + %.4f,%.4f,%.4f, %s]" % [mesh.get_class(), mesh.get_surface_count(), box.position.x,
		box.position.y, box.position.z, box.size.x, box.size.y, box.size.z, ";".join(materials)]

## A material by what it is drawn with, not by which object it is: its shader and every parameter set on it, or a
## plain material's colour.
static func material_words(material: Material) -> String:
	if material == null:
		return "-"
	var shaded := material as ShaderMaterial
	if shaded != null:
		var words: PackedStringArray = [str(shaded.shader.resource_path) if shaded.shader != null else "no shader"]
		var names: Array = []
		for property: Dictionary in shaded.get_property_list():
			var name: String = str(property["name"])
			if name.begins_with("shader_parameter/"):
				names.append(name)
		names.sort()
		for name: String in names:
			var value: Variant = shaded.get(name)
			if value != null:
				words.append("%s=%s" % [name.trim_prefix("shader_parameter/"), told(value)])
		if shaded.next_pass != null:
			words.append("next " + material_words(shaded.next_pass))
		return "{" + " ".join(words) + "}"
	var plain := material as BaseMaterial3D
	if plain != null:
		return "{plain %s rough %.3f alpha %d}" % [plain.albedo_color.to_html(), plain.roughness, plain.transparency]
	return material.get_class()

## A value as text that does not change from run to run: objects by what they are, numbers rounded.
static func told(value: Variant) -> String:
	match typeof(value):
		TYPE_OBJECT:
			if value == null or not is_instance_valid(value):
				return "null"
			if value is Material:
				return material_words(value as Material)
			if value is Mesh:
				return mesh_words(value as Mesh)
			if value is Texture:
				return "texture " + str((value as Texture).resource_path)
			if value is Node:
				return "node " + (value as Node).get_class()
			return (value as Object).get_class()
		TYPE_FLOAT:
			return "%.4f" % float(value)
		TYPE_VECTOR2:
			return "(%.4f,%.4f)" % [value.x, value.y]
		TYPE_VECTOR3:
			return "(%.4f,%.4f,%.4f)" % [value.x, value.y, value.z]
		TYPE_VECTOR4:
			return "(%.4f,%.4f,%.4f,%.4f)" % [value.x, value.y, value.z, value.w]
		TYPE_COLOR:
			return "#" + (value as Color).to_html()
		TYPE_TRANSFORM3D:
			return place(value)
		TYPE_RECT2:
			return "[%.4f,%.4f %.4f,%.4f]" % [value.position.x, value.position.y, value.size.x, value.size.y]
		TYPE_ARRAY, TYPE_PACKED_FLOAT32_ARRAY, TYPE_PACKED_VECTOR2_ARRAY, TYPE_PACKED_VECTOR3_ARRAY, TYPE_PACKED_COLOR_ARRAY, \
				TYPE_PACKED_VECTOR4_ARRAY, TYPE_PACKED_FLOAT64_ARRAY:
			var parts: PackedStringArray = []
			for item: Variant in value:
				parts.append(told(item))
			var joined: String = ",".join(parts)
			# A long list (a batch's placements, a relief) by its length and hash: the lines stay readable.
			return "[%s]" % joined if joined.length() <= 600 else "[%d: %s]" % [parts.size(), joined.sha256_text().left(16)]
		TYPE_DICTIONARY:
			var keys: Array = (value as Dictionary).keys()
			keys.sort_custom(func(a: Variant, b: Variant) -> bool: return str(a) < str(b))
			var parts: PackedStringArray = []
			for key: Variant in keys:
				parts.append("%s:%s" % [key, told(value[key])])
			return "{%s}" % ",".join(parts)
	return str(value)
