class_name CaveSecretDraw
extends Node3D
## A cave's hidden ways (bake/cave_shell/secrets.py). The shell's tiles hold them as rock; each end has its own small patch, loaded and shown only
## when DiscoveryPolicy lets the character know the way, with the rock under it cut away. With Discovery off every way shows.

## The patches open at once, nearest the player, and how far they are looked for.
const MOST: int = 24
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
	var policy: DiscoveryPolicy = window.catalogue.discovery
	var state: Array = [frame, storeys, origin, inside, Vector2i(at.x / 16.0, at.z / 16.0), policy.map_revision if policy != null else -1, policy != null and policy.enabled, _built.size()]
	if state == _state:
		return
	_state = state.duplicate(true)
	var rows: Dictionary = (draw.file.frames.get(frame, {}) as Dictionary).get("secrets", {})
	var open: Array = []
	for key: String in rows:
		var row: Dictionary = rows[key]
		if int(row["storey"]) in storeys and CaveSecretFaces.known(window.catalogue, key):
			var rect: Array = row["rect"]
			var off: float = Vector2((float(rect[0]) + float(rect[2])) * 0.5 - at.x, (float(rect[1]) + float(rect[3])) * 0.5 - at.z).length()
			if off <= REACH:
				open.append([off, key])
	open.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	open = open.slice(0, MOST)
	var shown: Dictionary[String, bool] = {}
	var cuts := PackedVector4Array()
	for pick: Array in open:
		var key: String = str(pick[1])
		var id: String = "%s|%s" % [frame, key]
		shown[id] = true
		if not _built.has(id):
			if not _asked.has(id):
				_asked[id] = true
				_jobs.run(&"cave_secrets", _jobs.stamp(&"cave_secrets"), draw.file.batches_of.bind(rows[key]["block"]),
					take_up.bind(id, draw.file.look_of(frame), rows[key]))
			continue
		var node: Node3D = _built[id]
		node.position = Vector3(-origin.x * Grid.SIZE, (int(rows[key]["storey"]) - origin.z) * Grid.LEVEL_HEIGHT, origin.y * Grid.SIZE)
		var part: Node3D = node.get_node_or_null("inside") as Node3D
		if part != null:
			part.visible = inside
		var end: Node3D = node.get_node_or_null("end") as Node3D
		if end != null:
			var other: String = "%s:%s" % [rows[key]["other"], rows[key].get("back", "")]
			end.visible = inside and not (rows.has(other) and CaveSecretFaces.known(window.catalogue, other))   # taller than the rock top the map shows
		var rect: Array = rows[key]["rect"]
		var low: Vector3 = draw.to_global(node.position + Vector3(float(rect[0]), 0.0, float(rect[1])))
		var high: Vector3 = draw.to_global(node.position + Vector3(float(rect[2]), 0.0, float(rect[3])))
		cuts.append(Vector4(low.x, low.z, high.x, high.z))
	for id: String in _built:
		_built[id].visible = shown.has(id)
	draw.set_secret_cuts(cuts)

func take_up(batches: Variant, id: String, colour: String, row: Dictionary) -> void:
	if not _asked.erase(id) or not batches is Array or _draw == null:
		return
	var seen := ArrayMesh.new()
	var within := ArrayMesh.new()
	for one: Array in (batches as Array):
		var batch: int = one[0]
		var mesh: ArrayMesh = within if batch == CaveShellDraw.HIGH or batch == CaveShellDraw.DARK else seen
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, one[1])
		mesh.surface_set_material(mesh.get_surface_count() - 1, _draw.material_for(batch, colour))
	var node := Node3D.new()
	node.name = "Secret_%d" % _built.size()
	for layer: Array in [["map", seen], ["inside", within]]:
		if (layer[1] as ArrayMesh).get_surface_count() > 0:
			var part := MeshInstance3D.new()
			part.name = layer[0]
			part.mesh = layer[1]
			part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
			part.set_instance_shader_parameter(&"uncut", 1.0)
			part.set_instance_shader_parameter(&"shell_storey", float(row["storey"]))
			node.add_child(part)
	if row.has("end"):
		node.add_child(end_of(row["end"]))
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
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _draw.dark_material())
	var part := MeshInstance3D.new()
	part.name = "end"
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
