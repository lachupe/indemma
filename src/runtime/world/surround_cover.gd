## The tufts (or stones) the surround draws near its rooms (TODO FIX.2): their batches, one a kind, the places they
## are sorted into by tile, and the material that sinks each tuft by its distance from the focus. Owned by one
## InstanceSurround (its `tufts`), which holds the node they are drawn under. Split out of it (R6).
class_name SurroundCover
extends RefCounted

const TUFT_SHADER: Shader = preload("res://src/runtime/world/shaders/tuft.gdshader")

## The tufts on the ground near the rooms: how far out, how far apart their places are, and what share
## of those places take one (by the share of green country round the anchor).
const COVER_REACH: float = 40.0
const COVER_STEP: float = 3.2
const COVER_SHARE: float = 0.32
const TUFTS: Array[String] = ["grass", "grass_large", "grass_leafs", "fern"]
const STONES: Array[String] = ["rock_small", "rock_small_a", "rock_small_flat"]
## The tufts are drawn only round what the camera looks at (TODO FIX.2: in Bree they were 42% of the
## frame). Each is at full size within TUFT_NEAR of the focus and sinks into the ground, over TUFT_SINK, at
## a distance of its own between TUFT_NEAR and TUFT_FAR, so that the cover thins out and no ring shows
## where it ends; by the camera's own distance the same between TUFT_EYE_NEAR and TUFT_EYE_FAR, so that a
## camera pulled far back draws none. The batches hold only the tufts within reach of the focus, filled
## again when the focus has moved TUFT_STEP (fill_cover()), and each batch is left out whole past
## TUFT_EYE_FAR + 2 TUFT_FAR from the camera (visibility_range_end; the Compatibility renderer does not
## fade a visibility range, so the sinking is done in the tufts' own shader, tuft.gdshader).
const TUFT_NEAR: float = 26.0
const TUFT_FAR: float = 42.0
const TUFT_SINK: float = 6.0
const TUFT_EYE_NEAR: float = 130.0
const TUFT_EYE_FAR: float = 170.0
const TUFT_STEP: float = 4.0

var surround: InstanceSurround
## The tufts: each kind's places by tile (TILE across), as MultiMesh buffer rows, 12 floats a tuft; each
## kind's batch and its material; where the focus stood when they were last filled; and how many there are.
var _cover: Dictionary[String, Dictionary] = {}
var batches: Dictionary[String, MultiMesh] = {}
var tuft_materials: Array[ShaderMaterial] = []
var filled_at := Vector3(INF, 0.0, INF)
var tuft_count: int = 0

func _init(owner: InstanceSurround) -> void:
	surround = owner

func clear() -> void:
	_cover.clear()
	batches.clear()
	tuft_materials.clear()
	filled_at = Vector3(INF, 0.0, INF)
	tuft_count = 0

## The tufts (or stones, in a town's streets) near the rooms, one batch a kind, holding only those round the
## focus (fill_cover(), from update_view()): their places are sorted by tile here, and the batches start empty.
func add_cover(cover: Dictionary) -> void:
	for piece: String in cover:
		var places: Array = cover[piece]
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null or places.is_empty():
			continue
		var size: float = size_of(piece)
		var tiles: Dictionary[Vector2i, PackedFloat32Array] = {}
		var sized: Array[Transform3D] = []
		for place: Transform3D in places:
			var basis: Basis = place.basis.scaled(Vector3.ONE * size)
			var at: Vector3 = place.origin
			sized.append(Transform3D(basis, at))
			var tile := Vector2i(floori(at.x / InstanceSurround.TILE), floori(at.z / InstanceSurround.TILE))
			if not tiles.has(tile):
				tiles[tile] = PackedFloat32Array()
			# A row of the MultiMesh's buffer: the transform's three rows, basis then origin.
			tiles[tile].append_array(PackedFloat32Array([basis.x.x, basis.y.x, basis.z.x, at.x,
				basis.x.y, basis.y.y, basis.z.y, at.y, basis.x.z, basis.y.z, basis.z.z, at.z]))
		_cover[piece] = tiles
		tuft_count += places.size()
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		batches[piece] = batch
		var node: MultiMeshInstance3D = DrawReach.batch(batch, FarLevels.bias_of(sized))
		node.name = "Cover_" + piece
		DrawReach.none(node)
		node.layers = RenderLayers.OUTSIDE_LAYER
		# Measured from the camera to the middle of what the batch holds, which is round the focus.
		DrawReach.camera_end(node, TUFT_EYE_FAR + TUFT_FAR * 2.0, TUFT_STEP * 2.0)
		var source := mesh.surface_get_material(0) as StandardMaterial3D
		node.material_override = tuft_material(source, (surround.ground_color * Color(1.1, 1.25, 1.0)).lightened(0.35))
		surround.body.add_child(node)
	filled_at = Vector3(INF, 0.0, INF)

## Fills the batches with the tufts within reach of the focus: TUFT_FAR and the sinking, and TUFT_STEP more,
## so that until the focus has moved that far every tuft the shader leaves standing is in them.
func fill_cover(focus: Vector3) -> void:
	filled_at = focus
	var reach: float = TUFT_FAR + TUFT_SINK + TUFT_STEP
	var at := Vector2(focus.x, focus.z)
	var low := Vector2i(floori((at.x - reach) / InstanceSurround.TILE), floori((at.y - reach) / InstanceSurround.TILE))
	var high := Vector2i(floori((at.x + reach) / InstanceSurround.TILE), floori((at.y + reach) / InstanceSurround.TILE))
	for piece: String in _cover:
		var tiles: Dictionary = _cover[piece]
		var drawn := PackedFloat32Array()
		for row: int in range(low.y, high.y + 1):
			for column: int in range(low.x, high.x + 1):
				var tile := Vector2i(column, row)
				if not tiles.has(tile):
					continue
				var box := Rect2(Vector2(tile) * InstanceSurround.TILE, Vector2(InstanceSurround.TILE, InstanceSurround.TILE))
				if SurroundMesh.signed_distance(at, box) > reach:
					continue
				var rows: PackedFloat32Array = tiles[tile]
				var corner := Vector2(maxf(absf(box.position.x - at.x), absf(box.end.x - at.x)),
					maxf(absf(box.position.y - at.y), absf(box.end.y - at.y)))
				if corner.length() <= reach:
					drawn.append_array(rows)
					continue
				for index: int in range(0, rows.size(), 12):
					if Vector2(rows[index + 3] - at.x, rows[index + 11] - at.y).length() <= reach:
						drawn.append_array(rows.slice(index, index + 12))
		var batch: MultiMesh = batches[piece]
		batch.instance_count = drawn.size() / 12
		if not drawn.is_empty():
			batch.buffer = drawn

## How many tufts the batches hold now, and how many were made.
func tufts_drawn() -> int:
	var count: int = 0
	for batch: MultiMesh in batches.values():
		count += batch.instance_count
	return count

func tufts_made() -> int:
	return tuft_count

static func size_of(piece: String) -> float:
	return NatureKit.scale_for(piece, 0.7 if piece in TUFTS else 0.35)

func tuft_material(source: StandardMaterial3D, tint: Color) -> Material:
	var material: ShaderMaterial = tuft_shading(source, tint, filled_at if is_finite(filled_at.x) else Vector3.ZERO)
	tuft_materials.append(material)
	return material

static func tuft_shading(source: StandardMaterial3D, tint: Color, focus: Vector3) -> ShaderMaterial:
	var plant: bool = PlantColours.natural(source)
	var base: ShaderMaterial = Palette.shade(source, tint * Palette.COUNTRY if plant else tint, Palette.SATURATION if plant else 0.45)
	var material := ShaderMaterial.new()
	material.shader = TUFT_SHADER
	for uniform: Dictionary in base.shader.get_shader_uniform_list():
		var value: Variant = base.get_shader_parameter(str(uniform["name"]))
		if value != null:
			material.set_shader_parameter(str(uniform["name"]), value)
	material.set_shader_parameter("tuft_reach", Vector4(TUFT_NEAR, TUFT_FAR, TUFT_SINK, 0.0))
	material.set_shader_parameter("tuft_eye", Vector2(TUFT_EYE_NEAR, TUFT_EYE_FAR))
	material.set_shader_parameter("tuft_focus", focus)
	return material

static func warm_drawn() -> Array[Dictionary]:
	var drawn: Array[Dictionary] = []
	for piece: String in TUFTS + STONES:
		var mesh: Mesh = NatureMeshes.mesh(piece)
		if mesh == null:
			continue
		var batch := MultiMesh.new()
		batch.transform_format = MultiMesh.TRANSFORM_3D
		batch.mesh = mesh
		var node: MultiMeshInstance3D = DrawReach.batch(batch, size_of(piece))
		node.material_override = tuft_shading(mesh.surface_get_material(0) as StandardMaterial3D, Color.WHITE, Vector3.ZERO)
		drawn.append({"piece": node})
	return drawn
