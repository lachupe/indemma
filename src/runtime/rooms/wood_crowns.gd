class_name WoodCrowns
extends RefCounted
## The crowns hung over a wood's ways (a dark wood's roof, TerrainDressing.close_canopy(); a CanopyWood room's, CanopyWood.close()):
## each is the leaf mass of the very tree it hangs on (TreeLeaves, FIX.398) in that tree's own leaf material, so it opens with the
## trees when the camera looks down; one batch a kind of tree, Terrain_tree_crown_<kind> (batches()).
## A crown is drawn only on a real tree, inside that tree's own reach and height (trunk_under()) and with leaves of that tree
## within its own radius (touches()): a crown over no trunk read as a flying teal disc. A dead or bare tree holds none.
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
const LEAF_TEXEL: StringName = &"wood_crown_leaf_texel"
## On the batch: the foot of the tree each crown is on.
const FEET: StringName = &"wood_crown_feet"

## Hangs the crowns of `placements` (each its middle; `grounds` the ground's height under each, in the room's space) that are on
## a real tree of `groups` (trunk_under(), touches()), one batch of `room` for each kind of tree; the others are not drawn, and
## with none on a tree there is no batch. `rng` gives one draw each, drawn or not, so what is drawn after them stays as it was.
## `shadows` false: they cast none.
static func hang(room: MapRoomView, catalogue: MapCatalogue, placements: Array[Transform3D], grounds: PackedFloat32Array,
		rng: RandomNumberGenerator, shadows: bool, groups: Dictionary[String, Array]) -> void:
	var trees: Array[Dictionary] = standing(groups)
	var hung: Dictionary[String, Array] = {}
	for i: int in range(placements.size()):
		var shade: Color = TerrainPlacing.weathered(rng)
		var tree: Dictionary = trunk_under(trees, placements[i].origin)
		if tree.is_empty():
			continue
		var kind: String = tree["kind"]
		var mass: Mesh = TreeLeaves.leaves_of(TerrainDressing.mesh_for(kind), kind)
		if mass == null or not touches(placements[i], tree["pose"], mass):
			continue
		if not hung.has(kind):
			hung[kind] = []
		hung[kind].append([placements[i], shade, tree["foot"]])
	for kind: String in hung:
		hang_kind(room, catalogue, kind, hung[kind], shadows)

## Whether a leaf of the tree posed `tree` is within the crown posed `crown`'s own radius: `mass` is that tree's leaf mass.
static func touches(crown: Transform3D, tree: Transform3D, mass: Mesh) -> bool:
	var into: Transform3D = crown.affine_inverse() * tree
	for point: Vector3 in mass.get_meta(TreeLeaves.STOOD) as PackedVector3Array:
		if (into * point).length_squared() <= 1.0:
			return true
	return false

## The crowns `crowns` ([pose, colour, foot] each) of trees of `kind` as one batch: the tree's leaf mass in the leaf material its
## own batch is drawn with.
static func hang_kind(room: MapRoomView, catalogue: MapCatalogue, kind: String, crowns: Array, shadows: bool) -> void:
	var trunks := room.get_node_or_null("Terrain_" + kind) as MultiMeshInstance3D
	if trunks == null:
		return
	var mass: Mesh = TreeLeaves.leaves_of(TerrainDressing.mesh_for(kind), kind)
	var leaf: Material = trunks.material_override
	if leaf == null:
		leaf = trunks.multimesh.mesh.surface_get_material(int(mass.get_meta(TreeLeaves.SURFACE)))
	var on: bool = catalogue != null and DialRanks.on_dial(room, catalogue)
	var dial: Dictionary = DistanceDial.numbers(catalogue)
	var instances := MultiMesh.new()
	instances.transform_format = MultiMesh.TRANSFORM_3D
	instances.use_colors = true
	instances.use_custom_data = on
	instances.mesh = mass
	instances.instance_count = crowns.size()
	var kept: Array[Transform3D] = []
	var feet := PackedVector3Array()
	var custom: Array[Color] = []
	for i: int in range(crowns.size()):
		kept.append(crowns[i][0])
		feet.append(crowns[i][2])
		instances.set_instance_transform(i, kept[i])
		instances.set_instance_color(i, crowns[i][1])
		if on:
			custom.append(custom_of(dial, kept[i], feet[i], DialRanks.counted_at(room, feet[i])))
			instances.set_instance_custom_data(i, custom[i])
	var batch: MultiMeshInstance3D = DrawReach.batch(instances, FarLevels.bias_of(kept))
	batch.name = "%s_%s" % [NAME, kind]
	batch.material_override = Palette.crowned(Palette.canopy(leaf as ShaderMaterial), mass, 0)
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

## The crowns' batches of `room`.
static func batches(room: Node) -> Array[MultiMeshInstance3D]:
	var found: Array[MultiMeshInstance3D] = []
	for child: Node in room.get_children():
		if child is MultiMeshInstance3D and str(child.name).begins_with(NAME):
			found.append(child)
	return found

## The leafy trees of `groups`, as they stand after the keep-outs and on the ground: each one's piece, pose, foot, reach and height.
static func standing(groups: Dictionary[String, Array]) -> Array[Dictionary]:
	var trees: Array[Dictionary] = []
	for kind: String in groups:
		if not leafy(kind):
			continue
		for pose: Transform3D in groups[kind]:
			var size: Vector3 = pose.basis.get_scale()
			trees.append({"kind": kind, "pose": pose, "foot": pose.origin, "reach": NatureMeshes.drawn_radius_of(kind) * size.x,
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

## Takes off the crowns of `room` on the tree whose foot is `foot` (a prop took the tree, PropSlots.clear_scatter()).
static func drop_on(room: MapRoomView, foot: Vector3) -> void:
	for batch: MultiMeshInstance3D in batches(room):
		var feet: PackedVector3Array = batch.get_meta(FEET, PackedVector3Array())
		var poses: Array = BatchPoses.of(batch)
		var dropped: Dictionary[int, Transform3D] = {}
		for i: int in range(mini(feet.size(), poses.size())):
			if feet[i].is_equal_approx(foot):
				dropped[i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), foot)
		BatchPoses.move(batch, dropped)

## The custom data of a crown posed `pose` hung from `foot` (room space; DistanceDial.pivot_of()), counted when its trunk is.
static func custom_of(dial: Dictionary, pose: Transform3D, foot: Vector3, counted: bool) -> Color:
	var pivot: Vector3 = pose.basis.inverse() * (foot - pose.origin)
	return PiecePlacer.crown_custom(dial, counted, maxf(-pivot.y, 0.0), Vector2(pivot.x, pivot.z))
