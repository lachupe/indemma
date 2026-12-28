class_name CaveSecretDraw
extends Node3D
## A cave's hidden ways (bake/cave_shell/secrets.py). The shell's tiles hold them as rock; each end has its own small patch, loaded and shown only
## when DiscoveryPolicy lets the character know the way, with the rock under it cut away. With Discovery off every way shows. Ways whose patches
## lie over each other have a joint one, shown in place of theirs once all of them are known (drawn()).

## The patches open at once, nearest the player, and how far they are looked for.
const MOST: int = 32
const REACH: float = 120.0
const TAKEN_A_FRAME: int = 2

var _draw: CaveShellDraw = null
var _built: Dictionary[String, Node3D] = {}
var _asked: Dictionary[String, bool] = {}
var _jobs := JobQueue.new()
var _state: Array = []

## Shows the ends of `frame`'s hidden ways the character may know, and cuts the rock they replace.
func follow(draw: CaveShellDraw, frame: String, storeys: Array[int], origin: Vector3i, inside: bool, at: Vector3, window: MapWindow) -> void:
	_draw = draw
	_jobs.poll(TAKEN_A_FRAME)
	if draw.file == null or window == null or window.catalogue == null:
		return
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(window.catalogue)
	var state: Array = [frame, storeys, origin, inside, Vector2i(at.x / 16.0, at.z / 16.0), policy.map_revision, policy.enabled, _built.size()]
	if state == _state:
		return
	_state = state.duplicate(true)
	var rows: Dictionary = (draw.file.frames.get(frame, {}) as Dictionary).get("secrets", {})
	var open: Array = []
	for key: String in drawn(rows, func(way: String) -> bool: return CaveSecretFaces.known(window.catalogue, way)):
		var row: Dictionary = rows[key]
		if int(row["storey"]) in storeys:
			var rect: Array = row["rect"]
			var off: float = Vector2((float(rect[0]) + float(rect[2])) * 0.5 - at.x, (float(rect[1]) + float(rect[3])) * 0.5 - at.z).length()
			if off <= REACH:
				open.append([off, key])
	open.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	open = open.slice(0, MOST)
	var shown: Dictionary[String, bool] = {}
	var cuts := PackedVector4Array()
	var cut_storeys := PackedFloat32Array()
	var built := func(key: String) -> bool: return _built.has("%s|%s" % [frame, key])
	var standing: Array[String] = []
	for pick: Array in open:
		var key: String = str(pick[1])
		var id: String = "%s|%s" % [frame, key]
		if not _built.has(id) and not _asked.has(id):
			_asked[id] = true
			_jobs.run(&"cave_secrets", _jobs.stamp(&"cave_secrets"), CaveShellMeshes.batches_of.bind(draw.file, rows[key]["block"]),
				take_up.bind(id, draw.file.look_of(frame), rows[key], ends_of(rows, key)))
		standing.append_array(standing_for(rows, key, built))
	for key: String in standing.slice(0, MOST):
		var id: String = "%s|%s" % [frame, key]
		shown[id] = true
		var node: Node3D = _built[id]
		node.position = Vector3(-origin.x * Grid.SIZE, (int(rows[key]["storey"]) - origin.z) * Grid.LEVEL_HEIGHT, origin.y * Grid.SIZE)
		var part: Node3D = node.get_node_or_null("inside") as Node3D
		if part != null:
			part.visible = inside
		for end: Node in node.get_children():
			if end.has_meta(&"back"):
				var other: String = end.get_meta(&"back")
				(end as Node3D).visible = inside and not (rows.has(other) and CaveSecretFaces.known(window.catalogue, other))
		var rect: Array = rows[key]["rect"]
		var low: Vector3 = draw.to_global(node.position + Vector3(float(rect[0]), 0.0, float(rect[1])))
		var high: Vector3 = draw.to_global(node.position + Vector3(float(rect[2]), 0.0, float(rect[3])))
		cuts.append(Vector4(low.x, low.z, high.x, high.z))
		cut_storeys.append(float(rows[key]["storey"]))
	for id: String in _built:
		_built[id].visible = shown.has(id)
	draw.set_secret_cuts(cuts, cut_storeys)

## The patches of `rows` that show the ways `known`(way) says: a joint one in place of its ways' own, the one of the most ways first
## (bake/cave_shell/secrets.py drawn()).
static func drawn(rows: Dictionary, known: Callable) -> Array[String]:
	var keys: Array = rows.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return ways_of(rows, a).size() > ways_of(rows, b).size())
	var out: Array[String] = []
	var held: Dictionary[String, bool] = {}
	for key: String in keys:
		var ways: Array = ways_of(rows, key)
		if ways.all(func(way: String) -> bool: return not held.has(way) and bool(known.call(way))):
			out.append(key)
			for way: String in ways:
				held[way] = true
	return out

## The patches that stand for the drawn patch `key`: itself once `built`(key) says so, until then those of its ways that are, so an opening
## already shown stays open while the joint patch loads.
static func standing_for(rows: Dictionary, key: String, built: Callable) -> Array[String]:
	if bool(built.call(key)):
		return [key] as Array[String]
	var whole: Array = ways_of(rows, key)
	var made: Dictionary = {}
	for other: String in rows:
		if bool(built.call(other)) and ways_of(rows, other).all(func(way: String) -> bool: return whole.has(way)):
			made[other] = rows[other]
	return drawn(made, func(_way: String) -> bool: return true)

static func ways_of(rows: Dictionary, key: String) -> Array:
	return (rows[key] as Dictionary).get("ways", [key])

## [[the other end's key, its `end`]] of the patch's ways that end at another room's rock.
static func ends_of(rows: Dictionary, key: String) -> Array:
	var out: Array = []
	for way: String in ways_of(rows, key):
		var row: Dictionary = rows.get(way, {})
		if row.has("end"):
			out.append(["%s:%s" % [row["other"], row.get("back", "")], row["end"]])
	return out

func take_up(batches: Variant, id: String, colour: String, row: Dictionary, ends: Array) -> void:
	if not _asked.erase(id) or not batches is Array or _draw == null:
		return
	var meshes: Array = CaveShellMeshes.meshes_of(batches)
	_draw.dress(meshes, colour)
	var node := Node3D.new()
	node.name = "Secret_%d" % _built.size()
	for layer: Array in [["map", meshes[0][0]], ["inside", meshes[1][0]]]:
		if (layer[1] as ArrayMesh).get_surface_count() > 0:
			var part := MeshInstance3D.new()
			part.name = layer[0]
			part.mesh = layer[1]
			part.layers |= RenderLayers.PAINTED_ROCK_LAYER
			DrawReach.none(part)
			part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			part.set_instance_shader_parameter(&"uncut", 1.0)
			part.set_instance_shader_parameter(&"shell_storey", float(row["storey"]))
			node.add_child(part)
	for held: Array in ends:
		var end: MeshInstance3D = end_of(held[1])
		end.set_meta(&"back", held[0])
		node.add_child(end)
	_built[id] = node
	add_child(node)
	_state = []

## The dark back of a way whose other half is still rock: seen from either side.
func end_of(end: Array) -> MeshInstance3D:
	var a := Vector3(end[0], end[4], end[1])
	var b := Vector3(end[2], end[4], end[3])
	var up := Vector3.UP * (float(end[5]) - float(end[4]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = PackedVector3Array([a, a + up, b, b, a + up, b + up, a, b, a + up, b, b + up, a + up])
	var mesh := ArrayMesh.new()
	GpuReadback.add_held(mesh, Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _draw.dark_material())
	var part := MeshInstance3D.new()
	part.name = "end"
	part.mesh = mesh
	DrawReach.none(part)
	return part

## The frame cache let `frame` go.
func forget(frame: String) -> void:
	for id: String in _asked.keys():
		if id.get_slice("|", 0) == frame:
			_asked.erase(id)
	for id: String in _built.keys():
		if id.get_slice("|", 0) == frame:
			_built[id].queue_free()
			_built.erase(id)
	_state = []

func _exit_tree() -> void:
	_jobs.drain(false)
