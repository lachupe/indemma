class_name SideKitDraw
extends RefCounted
## SideDraw's kit branch (FEAT.67 P2.2 S3.3 B1, B2): the kit modules the bake laid on the world's land (bake/side_pieces/side_kits.py: a cave's rock walls, buildings' and dressed stone walls, corner posts), drawn
## from the header's `kits` table (SidePieces.kit_meshes, kit_looks), never from a stand-in. The bake decided and placed every module; this only draws.
##
## - A module's mesh is the kit's own file, read once by the kits' reader (CaveKit.loaded(), KitLoad); its mirrored copy (":m") is a copy of the
##   mesh turned end to end with its faces wound again, never a negative scale (a MultiMesh turns those inside out).
## - Its transform: the bake's yaw, scaled along x by its footprint over the module's width, in height by its height over the module's, across
##   by the table's depth (0: as along). Not the stand-ins' fit (the THIN trap: a wall would be as deep as long).
## - A wall look's piece ("kit:look/<look>/<piece>", no file) is built by WallPieces.mesh() and drawn in WallPieces.material(); a wall kit's own colours (`own`)
##   are its tint times the shade times the look's tint (see material_of()).
## - Its material: the module's rock through the palette (Palette.shade() of its rock surface, as MapRoomView.shaded_material()), in the look the
##   rgb names (the room's palette and saturation, Palette.for_room()) at the shade its blue names (Palette.WALL_SHADES). No instance colours.
## - One MultiMesh per edge, mesh, look and shade, under a node for the edge, so that an edge fades whole: the user, 2026-11-08 (Q3), bake-drawn
##   cave and house walls between the camera and the player fade as room walls do, by the rule the rooms' walls follow (Chamber.fades()).

## How far from the focus an edge's walls are looked at for the fade (units); past it none stands tall enough on the screen to fade.
const FADE_REACH: float = 48.0
const EDGE_PREFIX: String = "Kit_"

const BUILT_META: StringName = &"side_kit_built_meshes"
var _built: Dictionary = {}
var _looks_done: bool = false
var _meshes: Dictionary[String, Mesh] = {}
var _materials: Dictionary[String, ShaderMaterial] = {}
## The room the body stands in, as SideDraw last gave it (follow_inside()): a building model's kit walls show while it is one of the building's.
var here: String = ""

## One per SideDraw: it keeps the kit meshes and materials it made (instance caches, not static: ARCH.27).

## Whether the file's mesh `mesh_name` is a kit module ("kit:<pack>/<file>").
static func is_kit(mesh_name: String) -> bool:
	return mesh_name.begins_with("kit:")

func use(pieces: SidePieces) -> void:
	_built = built_meshes(pieces) if pieces != null else {}
	_looks_done = false

func mesh_of(mesh_name: String, facts: Dictionary) -> Mesh:
	if facts.has("look"):
		return ModelMeshes.keep(_built, mesh_name, make_mesh.bind(mesh_name, facts))
	return ModelMeshes.keep(_meshes, mesh_name, make_mesh.bind(mesh_name, facts))

static func built_meshes(pieces: SidePieces) -> Dictionary:
	if not pieces.has_meta(BUILT_META):
		pieces.set_meta(BUILT_META, {})
	return pieces.get_meta(BUILT_META)

func build_looks(pieces: SidePieces, until: int) -> void:
	if pieces == null or _looks_done:
		return
	for mesh_name: String in pieces.kit_meshes:
		var facts: Dictionary = pieces.kit_meshes[mesh_name]
		if facts.has("look") and not _built.has(mesh_name):
			ModelMeshes.keep(_built, mesh_name, make_mesh.bind(mesh_name, facts))
			if Time.get_ticks_usec() >= until:
				return
	_looks_done = true

static func make_mesh(mesh_name: String, facts: Dictionary) -> Mesh:
	var base_name: String = mesh_name.trim_suffix(":m")
	var base: Mesh
	if bool(facts.get("box", false)) and facts.has("look"):
		base = plain_box(WallPieces.mesh(str(facts.get("piece", "")), str(facts["look"])))   # a wall look's parapet: a box of its piece's stone (FIX.554)
	elif facts.has("look"):
		base = WallPieces.mesh(str(facts.get("piece", "")), str(facts["look"]))   # a wall look's piece (B2): built here, no file
	elif bool(facts.get("box", false)):
		base = plain_box(CaveKit.loaded(CaveKit.DRAWN_KEY + base_name.get_slice(":", 1), str(facts.get("path", ""))))   # a plank door's plain wall (S3.4 D1)
	else:
		base = CaveKit.loaded(CaveKit.DRAWN_KEY + base_name.substr(4), str(facts.get("path", "")))
	return mirrored(base) if base != null and bool(facts.get("mirror", false)) else base

## A unit box, its foot at 0 and its middle over the origin, in the rock of kit file `file` (its ROCK_MATERIALS surface, as material_of() reads it):
## a plain wall of the kit's stone, sized by the piece (the table's width and height 1, depth its own; bake/side_pieces/side_kits.py BOX). Null where the file
## is not installed.
static func plain_box(file: Mesh) -> Mesh:
	if file == null:
		return null
	var rock: Material = file.surface_get_material(0)
	var rock_surface: int = 0
	for surface: int in range(file.get_surface_count()):
		var candidate := file.surface_get_material(surface) as StandardMaterial3D
		if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
			rock = candidate
			rock_surface = surface
			break
	# The kit's texture is an atlas of swatches: every corner of the box takes the middle of the wall's own swatch (the mean of its rock
	# surface's UVs), so the box is the wall's stone, even (a BoxMesh's own UVs drew a patchwork of the atlas, or half of each face dark).
	var spot := Vector2(0.5, 0.5)
	var arrays: Array = GpuReadback.arrays(file, rock_surface)
	if not arrays.is_empty() and arrays[Mesh.ARRAY_TEX_UV] is PackedVector2Array and not (arrays[Mesh.ARRAY_TEX_UV] as PackedVector2Array).is_empty():
		var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
		spot = Vector2.ZERO
		for uv: Vector2 in uvs:
			spot += uv
		spot /= float(uvs.size())
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for axis: int in range(3):
		for sign_value: float in [-1.0, 1.0]:
			var normal := Vector3.ZERO
			normal[axis] = sign_value
			var u := Vector3.ZERO
			u[(axis + 1) % 3] = 1.0
			var v := Vector3.ZERO
			v[(axis + 2) % 3] = 1.0
			if axis == 0:
				u = Vector3(0, 0, 1)
				v = Vector3(0, 1, 0)
			elif axis == 2:
				u = Vector3(1, 0, 0)
				v = Vector3(0, 1, 0)
			if normal.dot(u.cross(v)) < 0.0:
				u = -u
			var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
			var points: Array[Vector3] = []
			for c: Vector2 in corners:
				points.append(normal * 0.5 + u * (c.x - 0.5) + v * (c.y - 0.5) + Vector3(0, 0.5, 0))
			for k: int in [0, 2, 1, 0, 3, 2]:   # clockwise seen from outside: the front face
				tool.set_normal(normal)
				tool.set_uv(spot)
				tool.add_vertex(points[k])
	tool.generate_tangents()
	var made: ArrayMesh = GpuReadback.made(tool)
	made.surface_set_material(0, rock)
	return made

## `source` turned end to end (x to -x), its triangles wound the other way so that its faces still face out.
static func mirrored(source: Mesh) -> Mesh:
	var made := ArrayMesh.new()
	for surface: int in range(source.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(source, surface)
		if arrays.is_empty():
			continue
		var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i: int in range(vertices.size()):
			vertices[i].x = -vertices[i].x
		arrays[Mesh.ARRAY_VERTEX] = vertices
		if arrays[Mesh.ARRAY_NORMAL] is PackedVector3Array:
			var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i: int in range(normals.size()):
				normals[i].x = -normals[i].x
			arrays[Mesh.ARRAY_NORMAL] = normals
		if arrays[Mesh.ARRAY_TANGENT] is PackedFloat32Array:
			var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]
			for i: int in range(0, tangents.size(), 4):
				tangents[i] = -tangents[i]
				tangents[i + 3] = -tangents[i + 3]
			arrays[Mesh.ARRAY_TANGENT] = tangents
		# Every triangle wound again, indexed or not: a mesh built in code (WallPieces: rough stone, earth, cloth) has no index, and its
		# mirrored copy stood inside out, its fronts culled and its back-to-back faces fighting (FIX.516, the flicker in Hallway 5091).
		var index: PackedInt32Array
		if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array and not (arrays[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			index = arrays[Mesh.ARRAY_INDEX]
		else:
			index = PackedInt32Array()
			index.resize(vertices.size())
			for i: int in range(vertices.size()):
				index[i] = i
		for i: int in range(0, index.size() - 2, 3):
			var keep: int = index[i + 1]
			index[i + 1] = index[i + 2]
			index[i + 2] = keep
		arrays[Mesh.ARRAY_INDEX] = index
		GpuReadback.add_surface(made, Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(made.get_surface_count() - 1, source.surface_get_material(surface))
	made.resource_name = source.resource_name
	for key: StringName in source.get_meta_list():
		if not GpuReadback.own_meta(key) and key != FarLevels.MADE:
			made.set_meta(key, source.get_meta(key))
	return made

func material_of(mesh: Mesh, mesh_name: String, look: Array, shade: int, facts: Dictionary = {}) -> ShaderMaterial:
	var key: String = "%s|%s|%d" % [mesh_name.trim_suffix(":m"), str(look), shade]
	return ModelMeshes.keep(_materials, key, _make_material.bind(mesh, look, shade, facts)) as ShaderMaterial

func _make_material(mesh: Mesh, look: Array, shade: int, facts: Dictionary) -> ShaderMaterial:
	KitLoad.note_stand_ins(KitLoad.paths_of(mesh))
	var patch: Dictionary = {}
	if look.size() > 0 and not str(look[0]).is_empty():
		patch["palette"] = str(look[0])
	if look.size() > 1 and float(look[1]) >= 0.0:
		patch["saturation"] = float(look[1])
	var colours: Array = Palette.for_room(patch)
	var step: Color = Palette.WALL_SHADES[clampi(shade, 0, Palette.WALL_SHADES.size() - 1)]
	var tone: Color = Color.WHITE
	if look.size() > 3 and look[3] is Array and (look[3] as Array).size() >= 3:
		var rgb: Array = look[3]
		tone = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
	var made: ShaderMaterial
	if facts.has("look") and not WallPieces.is_model(mesh):
		made = WallPieces.material(str(facts["look"]), (colours[0] as Color) * step, float(colours[1]))
	else:
		var own: bool = facts.get("own") is Array and (facts["own"] as Array).size() >= 3
		var tint: Color = colours[0]
		var saturation: float = float(colours[1])
		if own:
			var rgb: Array = facts["own"]
			tint = Color(float(rgb[0]), float(rgb[1]), float(rgb[2]))
			saturation = 1.0
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		for surface: int in range(mesh.get_surface_count()):
			var candidate := mesh.surface_get_material(surface) as StandardMaterial3D
			if candidate != null and candidate.resource_name in Palette.ROCK_MATERIALS:
				source = candidate
				break
		made = Palette.with_relief(Palette.shade(source, tint * step * tone, saturation))
	return made

## Builds the kit modules among `pieces`' records `span` (first, count) of tile `tile` under `node` (the tile's node, in tile space), those `drawn` lets through (the edge drawn
## and lit: SideDraw.poses_of()'s test); returns [instances, layers].
func build(pieces: SidePieces, tile: Vector2i, span: Vector2i, node: Node3D, drawn: Callable, frame: int = -1) -> Vector2i:
	var by_edge: Dictionary = {}   # edge key -> {group key -> [mesh name, look, shade, transforms]}
	var lines: Dictionary = {}     # edge key -> [sum of the walls' places, count, normal]
	for at: int in range(span.x, span.x + span.y):
		var mesh_name: String = pieces.meshes[pieces.data[at * SidePieces.RECORD]]
		if not is_kit(mesh_name) or not drawn.call(pieces.data.decode_u32(at * SidePieces.RECORD + 17)):
			continue
		if pieces.shell_wall(at) or pieces.shell_gap(pieces.data.decode_u32(at * SidePieces.RECORD + 17), frame):   # FEAT.212 POC: the cave shell is this side
			continue
		var facts: Dictionary = pieces.kit_meshes.get(mesh_name, {})
		var one: Dictionary = pieces.piece(tile, at)
		var colour: Color = one["colour"]
		var look_index: int = (colour.r8 << 8) | colour.g8
		var look: Array = pieces.kit_looks[look_index] if look_index < pieces.kit_looks.size() else []
		var along: float = float(one["w"]) / maxf(float(facts.get("width", 4.0)), 0.001)
		var depth: float = float(facts.get("depth", 0.0))
		var basis := Basis(Vector3.UP, float(one["yaw"])) * Basis.from_scale(Vector3(along,
			float(one["h"]) / maxf(float(facts.get("height", 4.0)), 0.001), depth if depth > 0.0 else along))
		var local := Vector3(float(one["x"]) - tile.x * SidePieces.TILE, float(one["z"]), -(float(one["y"]) - tile.y * SidePieces.TILE))
		var edge: String = one["edge"]
		var group: String = "%s|%d|%d" % [mesh_name, look_index, colour.b8]
		if not by_edge.has(edge):
			by_edge[edge] = {}
		if not (by_edge[edge] as Dictionary).has(group):
			by_edge[edge][group] = [mesh_name, look, colour.b8, []]
		(by_edge[edge][group][3] as Array).append(Transform3D(basis, local))
		if one["role"] in ["kit_wall", "kit_plain"]:   # the wall's line at its foot: where the edge's walls fade (a plank door's plain wall too)
			# At the foot, not the tile's level: a storey's tile stands a storey off its walls' floor (FEAT.67 S4 B2: a cellar's walls stood a storey
			# under that level and looked too short on the screen to fade, Chamber.fades()).
			var line: Array = lines.get(edge, [Vector3.ZERO, 0, basis.z.normalized(), basis.x.normalized(), INF, -INF])
			var run: float = local.dot(line[3] as Vector3)
			var half: float = float(one["w"]) * 0.5
			lines[edge] = [(line[0] as Vector3) + local, int(line[1]) + 1, line[2], line[3], minf(float(line[4]), run - half), maxf(float(line[5]), run + half)]
	var made := Vector2i.ZERO
	for edge: String in by_edge:
		var holder := Node3D.new()
		holder.name = EDGE_PREFIX + edge.replace(":", "_").replace("|", "__")
		holder.set_meta("rooms", PackedStringArray(Array(edge.split("|", false)).map(func(face: String) -> String: return face.get_slice(":", 0))))
		if pieces.inside_only.has(edge):   # MAPEDIT.971: a building model's kit wall, seen from inside only (inside_shows())
			holder.set_meta(InsideOnly.META, PackedStringArray(pieces.inside_only[edge] as Array))
			holder.visible = inside_shows(holder, here)
		if lines.has(edge):   # no wall's line (a palisade ring's posts and gate, S3.4 D2b): nothing to fade by
			var line: Array = lines[edge]
			var middle: Vector3 = (line[0] as Vector3) / maxf(float(line[1]), 1.0)
			var run: Vector3 = line[3]
			var foot: Vector3 = middle - run * middle.dot(run)
			holder.set_meta("plane_center", middle)
			holder.set_meta("plane_normal", line[2])
			holder.set_meta("plane_span", [foot + run * float(line[4]), foot + run * float(line[5])])
		for group: String in by_edge[edge]:
			var row: Array = by_edge[edge][group]
			var facts: Dictionary = pieces.kit_meshes.get(str(row[0]), {})
			var shape: Mesh = mesh_of(str(row[0]), facts)
			if shape == null:
				continue
			var list: Array = row[3]
			var multi := MultiMesh.new()
			multi.transform_format = MultiMesh.TRANSFORM_3D
			multi.mesh = shape
			multi.instance_count = list.size()
			for k: int in range(list.size()):
				multi.set_instance_transform(k, list[k])
			var layer := MultiMeshInstance3D.new()
			layer.name = "Side_" + str(row[0]).replace(":", "_").replace("/", "_")
			layer.multimesh = multi
			DrawReach.far(layer, FarLevels.bias_of(list), FarLevels.plan_of(list))
			var material: ShaderMaterial = material_of(shape, str(row[0]), row[1], int(row[2]), facts)
			layer.material_override = material
			layer.set_meta("opaque_material", material)
			DrawReach.cast(layer)
			layer.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			for name_part: String in FADE_OVER:
				if str(row[0]).contains(name_part):
					layer.set_meta("fades_over", true)
					BatchPoses.keep(layer, list)
			holder.add_child(layer)
			made += Vector2i(list.size(), 1)
		node.add_child(holder)
	return made

## Whether kit edge node `holder` shows with the body in room `room`: always, but a building model's kit wall (meta "inside_only": the building's
## rooms) only while `room` is one of them, the moment the model is taken off (MapRoof.take_off(); the user, 2026-11-17, MAPEDIT.971-975: "no
## walls in this room" inside a Dunland hut; 2026-11-11: no walls round a hut seen from outside).
static func inside_shows(holder: Node, room: String) -> bool:
	return InsideOnly.shows(holder, room)

## Shows or hides the inside-only kit walls of the tiles `built` (SideDraw's) for the body in room `room` (inside_shows()); called on a room change only.
static func follow_inside(built: Dictionary, room: String) -> void:
	for tile: Variant in built:
		for holder: Node in (built[tile] as Node).get_children():
			if holder.has_meta(InsideOnly.META):
				(holder as Node3D).visible = inside_shows(holder, room)

## Models a body may stand inside (a ring's gate tower over its gate rooms, FIX.540; MAPEDIT.485's shots: "its roof is opaque and hides the
## character"): faded as a wall is (Chamber.translucent_copy()) while the room the body stands in lies within their bounds (fade_over()).
const FADE_OVER: PackedStringArray = ["Tharbad_Gate_Tower"]

## Fades the FADE_OVER layers of the tiles `built` (SideDraw's) whose bounds hold `subject` (global: the middle of the room the body stands in),
## and puts the rest back.
static func fade_over(built: Dictionary, subject: Vector3) -> void:
	for tile: Variant in built:
		var node: Node3D = built[tile]
		if not node.visible:
			continue
		for holder: Node in node.get_children():
			for child: Node in holder.get_children():
				if not child.has_meta("fades_over"):
					continue
				var layer := child as MultiMeshInstance3D
				var inside: bool = false
				var multi: MultiMesh = layer.multimesh if layer != null else null
				var box: AABB = multi.mesh.get_aabb() if multi != null and multi.mesh != null else AABB()
				for pose: Transform3D in BatchPoses.of(layer):
					var at: Vector3 = (layer.global_transform * pose).affine_inverse() * subject
					if at.x >= box.position.x and at.x <= box.end.x and at.z >= box.position.z and at.z <= box.end.z and at.y <= box.end.y:
						inside = true
						break
				if inside == bool(layer.get_meta("over_faded", false)):
					continue
				layer.set_meta("over_faded", inside)
				var opaque: Material = layer.get_meta("opaque_material") as Material
				if opaque != null:
					layer.material_override = Chamber.translucent_copy(opaque) if inside else opaque

## Counts `holder`'s rooms in or out of `rooms` ({room: kit walls of it faded}, WallFade.kit_faded_rooms) as its walls fade or come back;
## true where a room came in or went out (a lid over a room whose wall faded fades too: WindowRoofs.walls_faded(), MAPEDIT.789).
static func count_faded(holder: Node, faded: bool, rooms: Dictionary) -> bool:
	var changed: bool = false
	for id: String in holder.get_meta("rooms", PackedStringArray()):
		var n: int = int(rooms.get(id, 0)) + (1 if faded else -1)
		if n > 0:
			rooms[id] = n
		else:
			rooms.erase(id)
		changed = changed or (n == 1 and faded) or (n <= 0 and not faded)
	return changed

static func fade(built: Dictionary, camera: Camera3D, subject: Vector3, transparent: bool, rooms: Dictionary = {}, layout: MapLayout = null) -> bool:
	var changed: bool = false
	for tile: Variant in built:
		var node: Node3D = built[tile]
		if not node.visible:
			continue
		for child: Node in node.get_children():
			var holder := child as Node3D
			if holder == null or not holder.has_meta("plane_span"):
				continue
			var at: Vector3 = holder.to_global(holder.get_meta("plane_center"))
			var was: bool = bool(holder.get_meta("faded", false))
			var faded: bool = false
			if holder.visible and Vector2(at.x - subject.x, at.z - subject.z).length() <= FADE_REACH:
				var span: Array = holder.get_meta("plane_span")
				faded = Chamber.fades(camera, holder.to_global(span[0]), holder.to_global(span[1]), holder.get_meta("plane_normal"), subject,
					transparent, drawn_scale(holder, layout))
			if faded == was:
				continue
			holder.set_meta("faded", faded)
			changed = count_faded(holder, faded, rooms) or changed
			for layer: Node in holder.get_children():
				var mesh := layer as GeometryInstance3D
				if mesh != null and mesh.has_meta("fades_over"):
					continue
				var opaque: Material = Chamber.opaque_of(mesh) if mesh != null else null
				if opaque != null:
					mesh.material_override = Chamber.translucent_copy(opaque) if faded else opaque
	return changed

static func drawn_scale(holder: Node3D, layout: MapLayout) -> float:
	if holder.has_meta("drawn_scale"):
		return float(holder.get_meta("drawn_scale"))
	if layout == null:
		return 1.0
	var scale: float = 1.0
	for id: String in holder.get_meta("rooms", PackedStringArray()):
		if layout.rooms.has(id):
			scale = minf(scale, MapLayout.room_scale(layout, id))
	holder.set_meta("drawn_scale", scale)
	return scale
