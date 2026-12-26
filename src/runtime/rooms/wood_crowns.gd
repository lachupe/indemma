class_name WoodCrowns
extends RefCounted
## The crowns hung over a wood's ways (a dark wood's roof, TerrainDressing.close_canopy(); a CanopyWood room's, CanopyWood.close()):
## one batch, Terrain_tree_crown, drawn with the crowns' material, so they open with the trees when the camera looks down.
## A crown is drawn only on a real tree, inside that tree's own reach and height and in its leaves' colour (trunk_under(),
## leaf_colour()): a crown over no trunk read as a flying teal disc. A dead or bare tree holds none.
##
## On the distance dial (FEAT.295) as the trees they hang among (class tree): a crown shrinks as a trunk does, about the foot it
## hangs from -- its height over the ground, in its own units, rides in the custom data's .a, and a crown hung from one trunk (a
## CanopyWood room's big trees) carries that trunk's foot across from it too (PiecePlacer.crown_custom(), DistanceDial.pivot_of(),
## palette.gdshaderinc's vertex()) -- so that far off it still sits on the shrunk trunks instead of floating over or beside them:
## trunk and crown are one piece sized together about the trunk's base (FEAT.319). A crown of a counted tree (the one a room is
## named for) is counted as its trunk is. The batch's bounds reach down to those feet, where a shrunk crown is drawn (a shader may
## only shrink inside its batch's bounds). No extra ranks: far off the trunks' extra ranks fill the wood; the crowns only stay with them.

const NAME: String = "Terrain_tree_crown"
## A crown is on a tree from this share of the tree's height up to its top, its middle within this share of the tree's reach
## (a model's outermost leaves are few: a clump past them hangs in the air) and never further than MOST_OFF from the trunk.
const LOWEST_ON: float = 0.4
const REACH_ON: float = 0.6
const MOST_OFF: float = 4.5
## Where a tree's leaves start, as a share of its model's height, and how many of its triangles are read for their colour.
const LEAVES_FROM: float = 0.45
const LEAF_SAMPLES: int = 1500
const LEAF_TEXEL: StringName = &"wood_crown_leaf_texel"
const WHITE_PIECE: StringName = &"wood_crown_white_piece"
## On the batch: the foot of the tree each crown is on.
const FEET: StringName = &"wood_crown_feet"

## Hangs the crowns of `placements` (each its middle; `grounds` the ground's height under each, in the room's space) that are on
## a real tree of `groups` (trunk_under()) as one batch of `room`, each in the colour of its tree's leaves; the others are not
## drawn, and with none on a tree there is no batch. `rng` gives one draw each, drawn or not, so what is drawn after them stays
## as it was. `shadows` false: they cast none.
static func hang(room: MapRoomView, catalogue: MapCatalogue, placements: Array[Transform3D], grounds: PackedFloat32Array,
		rng: RandomNumberGenerator, shadows: bool, groups: Dictionary[String, Array]) -> void:
	var trees: Array[Dictionary] = standing(groups)
	var kept: Array[Transform3D] = []
	var colours: Array[Color] = []
	var feet := PackedVector3Array()
	var leaves: Dictionary[String, Color] = {}
	for i: int in range(placements.size()):
		var shade: Color = TerrainPlacing.weathered(rng)
		var tree: Dictionary = trunk_under(trees, placements[i].origin)
		if tree.is_empty():
			continue
		var kind: String = tree["kind"]
		if not leaves.has(kind):
			leaves[kind] = leaf_colour(room, kind)
		kept.append(placements[i])
		colours.append(Color(leaves[kind].r * shade.r, leaves[kind].g * shade.g, leaves[kind].b * shade.b))
		feet.append(tree["foot"])
	if kept.is_empty():
		return
	var on: bool = catalogue != null and DialRanks.on_dial(room, catalogue)
	var dial: Dictionary = DistanceDial.numbers(catalogue)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.use_custom_data = on
	instances.mesh = crown_piece()
	instances.instance_count = kept.size()
	var custom: Array[Color] = []
	for i: int in range(kept.size()):
		instances.set_instance_transform(i, kept[i])
		instances.set_instance_color(i, colours[i])
		if on:
			custom.append(custom_of(dial, kept[i], feet[i], DialRanks.counted_at(room, feet[i])))
			instances.set_instance_custom_data(i, custom[i])
	var batch: MultiMeshInstance3D = DrawReach.batch(instances, FarLevels.bias_of(kept))
	batch.name = NAME
	BatchPoses.keep(batch, kept)
	batch.set_meta(FEET, feet)
	if not shadows:
		DrawReach.none(batch)
	batch.set_meta("decorative", true)
	batch.set_meta("overhead", true)
	if on:
		var stood := AABB(feet[0], Vector3.ZERO)
		for foot: Vector3 in feet:
			stood = stood.expand(foot)
		DialRanks.keep(room, batch, PackedColorArray(custom), PackedFloat32Array(), stood)
		batch.custom_aabb = instances.get_aabb().merge(stood)
	room.add_child(batch)

## The leafy trees of `groups`, as they stand after the keep-outs and on the ground: each one's piece, foot, reach and height.
static func standing(groups: Dictionary[String, Array]) -> Array[Dictionary]:
	var trees: Array[Dictionary] = []
	for kind: String in groups:
		if not leafy(kind):
			continue
		for pose: Transform3D in groups[kind]:
			var size: Vector3 = pose.basis.get_scale()
			trees.append({"kind": kind, "foot": pose.origin, "reach": NatureMeshes.drawn_radius_of(kind) * size.x,
				"height": NatureKit.height_of(kind) * size.y})
	return trees

## Whether `kind` is a tree with leaves: a dead or bare one has none for a crown to be part of.
static func leafy(kind: String) -> bool:
	return NatureKit.is_tree(kind) and kind != NAME.trim_prefix("Terrain_") and not "dead" in kind and not "bare" in kind

## The tree a crown with its middle at `middle` is on, the nearest of `trees` that holds it: the middle well inside the tree's own
## reach from its trunk (REACH_ON, MOST_OFF), and between LOWEST_ON of its height and its top. {} where no tree does.
static func trunk_under(trees: Array[Dictionary], middle: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var nearest: float = INF
	for tree: Dictionary in trees:
		var foot: Vector3 = tree["foot"]
		var away: float = Vector2(middle.x - foot.x, middle.z - foot.z).length()
		var up: float = middle.y - foot.y
		if away <= minf(float(tree["reach"]) * REACH_ON, MOST_OFF) and away < nearest and up >= float(tree["height"]) * LOWEST_ON and up <= float(tree["height"]):
			best = tree
			nearest = away
	return best

## The colour `kind`'s leaves are drawn in `room`: the mean of its model's upper part through the very tint, saturation and lift
## of its batch (Palette.drawn(), in sRGB as every colour of the shader; an instance's colour multiplies it as it is).
static func leaf_colour(room: MapRoomView, kind: String) -> Color:
	var batch := room.get_node_or_null("Terrain_" + kind) as MultiMeshInstance3D
	var mesh: Mesh = TerrainDressing.mesh_for(kind)
	var leaf: Array = leaf_texel(mesh)
	var material: ShaderMaterial = null
	if batch != null:
		material = (batch.material_override if batch.material_override != null else batch.multimesh.mesh.surface_get_material(int(leaf[0]))) as ShaderMaterial
	if material == null:
		return Color(leaf[1])
	var tint: Color = material.get_shader_parameter("tint")
	var saturation: float = float(material.get_shader_parameter("saturation"))
	var drawn: Color = Color(leaf[2]).lerp(leaf[1], saturation) * tint if leaf.size() == 3 else Palette.drawn(leaf[1], tint, saturation)
	var lift: float = float(material.get_shader_parameter("lift"))
	return Color(clampf(drawn.r + lift, 0.0, 1.0), clampf(drawn.g + lift, 0.0, 1.0), clampf(drawn.b + lift, 0.0, 1.0))

## [the surface of `mesh` that holds its leaves, their mean texel]: the surface with the most area above LEAVES_FROM of the mesh's
## height, read there at most LEAF_SAMPLES triangles (white for a flat surface, whose colour is in its material's tint). Once a
## mesh, kept on it; the picture comes from the imported file, not the GPU (GpuReadback.image()).
static func leaf_texel(mesh: Mesh) -> Array:
	if mesh.has_meta(LEAF_TEXEL):
		return mesh.get_meta(LEAF_TEXEL)
	if mesh.has_meta(Palette.CANOPY_CUTOUT):
		for surface: int in range(mesh.get_surface_count()):
			var own := mesh.surface_get_material(surface) as StandardMaterial3D
			if own == null or not own.has_meta(Palette.CANOPY_CUTOUT):
				continue
			var kept: Variant = TypedRead.meta(own, LEAF_TEXEL)
			var mean: PackedColorArray = kept if kept is PackedColorArray else card_average(GpuReadback.arrays(mesh, surface), own)
			if mean.size() == 2:
				mesh.set_meta(LEAF_TEXEL, [surface, mean[0], mean[1]])
				return mesh.get_meta(LEAF_TEXEL)
	var box: AABB = mesh.get_aabb()
	var from: float = box.position.y + box.size.y * LEAVES_FROM
	var found: Array = [0, Color.WHITE]
	var most: float = -1.0
	for surface: int in range(mesh.get_surface_count()):
		var arrays: Array = GpuReadback.arrays(mesh, surface)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(points.size()))
		var source := mesh.surface_get_material(surface) as StandardMaterial3D
		var image: Image = GpuReadback.image(source.albedo_texture) if source != null and source.albedo_texture != null else null
		var uvs: Variant = arrays[Mesh.ARRAY_TEX_UV]
		if image != null and image.is_compressed():
			image.decompress()
		var read: bool = image != null and not image.is_empty() and uvs is PackedVector2Array
		var sum := Vector3.ZERO
		var total: float = 0.0
		var step: int = maxi(1, order.size() / 3 / LEAF_SAMPLES) * 3
		for t: int in range(0, order.size() - 2, step):
			var a: Vector3 = points[order[t]]
			var b: Vector3 = points[order[t + 1]]
			var c: Vector3 = points[order[t + 2]]
			if (a.y + b.y + c.y) / 3.0 < from:
				continue
			var area: float = (b - a).cross(c - a).length()
			total += area
			if read:
				var uv: Vector2 = (uvs[order[t]] + uvs[order[t + 1]] + uvs[order[t + 2]]) / 3.0
				var texel: Color = image.get_pixel(clampi(int(fposmod(uv.x, 1.0) * image.get_width()), 0, image.get_width() - 1),
					clampi(int(fposmod(uv.y, 1.0) * image.get_height()), 0, image.get_height() - 1))
				sum += Vector3(texel.r, texel.g, texel.b) * area
		if total > most:
			most = total
			found = [surface, Color(sum.x / total, sum.y / total, sum.z / total) if read and total > 0.0 else Color.WHITE]
	mesh.set_meta(LEAF_TEXEL, found)
	return found

const CARD_SAMPLES: Array[Vector3] = [Vector3(0.6, 0.2, 0.2), Vector3(0.2, 0.6, 0.2), Vector3(0.2, 0.2, 0.6)]

static func card_average(arrays: Array, source: StandardMaterial3D, atlas: Image = null) -> PackedColorArray:
	var image: Image = atlas if atlas != null else GpuReadback.image(source.albedo_texture)
	if image == null or image.is_empty() or (image.is_compressed() and image.decompress() != OK):
		return PackedColorArray()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	var total: float = 0.0
	var rgb := Color(0.0, 0.0, 0.0, 0.0)
	var grey := Color(0.0, 0.0, 0.0, 0.0)
	for t: int in range(0, order.size() - 2, 3):
		var a: int = order[t]
		var b: int = order[t + 1]
		var c: int = order[t + 2]
		if uvs[a] == uvs[b] and uvs[a] == uvs[c]:
			continue
		var area: float = (points[b] - points[a]).cross(points[c] - points[a]).length()
		for w: Vector3 in CARD_SAMPLES:
			var uv: Vector2 = uvs[a] * w.x + uvs[b] * w.y + uvs[c] * w.z
			var texel: Color = image.get_pixel(clampi(int(uv.x * image.get_width()), 0, image.get_width() - 1), clampi(int(uv.y * image.get_height()), 0, image.get_height() - 1))
			if texel.a < source.alpha_scissor_threshold:
				continue
			var tint: Color = Color.WHITE if colours.is_empty() else colours[a] * w.x + colours[b] * w.y + colours[c] * w.z
			var light: float = texel.get_luminance()
			rgb += Color(texel.r, texel.g, texel.b) * tint * area
			grey += Color(light, light, light) * tint * area
			total += area
	return PackedColorArray([rgb / total, grey / total]) if total > 0.0 else PackedColorArray()

## The crown's clump in plain white through the crowns' material, one for every room and kept on the clump: each crown's colour
## is its instance's, its tree's (hang()).
static func crown_piece() -> Mesh:
	var clump: Mesh = TerrainDressing.crown_mesh()
	if not clump.has_meta(WHITE_PIECE):
		var piece: Mesh = GpuReadback.copy(clump)
		piece.surface_set_material(0, Palette.canopy(Palette.shade(null, Color.WHITE, 1.0, 0.0, Palette.DETAIL_NONE)))
		clump.set_meta(WHITE_PIECE, piece)
	return clump.get_meta(WHITE_PIECE)

## Takes off the crowns of `room` on the tree whose foot is `foot` (a prop took the tree, PropSlots.clear_scatter()).
static func drop_on(room: MapRoomView, foot: Vector3) -> void:
	var batch := room.get_node_or_null(NAME) as MultiMeshInstance3D
	if batch == null:
		return
	var feet: PackedVector3Array = batch.get_meta(FEET, PackedVector3Array())
	var poses: Array = BatchPoses.of(batch)
	for i: int in range(mini(feet.size(), poses.size())):
		if feet[i].is_equal_approx(foot):
			poses[i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), foot)
			batch.multimesh.set_instance_transform(i, poses[i])

## The custom data of a crown posed `pose` hung from `foot` (room space; DistanceDial.pivot_of()), counted when its trunk is.
static func custom_of(dial: Dictionary, pose: Transform3D, foot: Vector3, counted: bool) -> Color:
	var pivot: Vector3 = pose.basis.inverse() * (foot - pose.origin)
	return PiecePlacer.crown_custom(dial, counted, maxf(-pivot.y, 0.0), Vector2(pivot.x, pivot.z))
