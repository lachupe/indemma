class_name WoodCrowns
extends RefCounted
const LapSpy_wood_crowns = preload("res://tools/lap_spy.gd")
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
	LapSpy_wood_crowns.lap("wood_crowns:33")
	var trees: Array[Dictionary] = standing(groups)
	LapSpy_wood_crowns.lap("wood_crowns:34")
	var hung: Dictionary[String, Array] = {}
	LapSpy_wood_crowns.lap("wood_crowns:35")
	for i: int in range(placements.size()):
		LapSpy_wood_crowns.lap("wood_crowns:36")
		var shade: Color = TerrainPlacing.weathered(rng)
		LapSpy_wood_crowns.lap("wood_crowns:37")
		var tree: Dictionary = trunk_under(trees, placements[i].origin)
		LapSpy_wood_crowns.lap("wood_crowns:38")
		if tree.is_empty():
			LapSpy_wood_crowns.lap("wood_crowns:39")
			continue
		LapSpy_wood_crowns.lap("wood_crowns:40")
		var kind: String = tree["kind"]
		LapSpy_wood_crowns.lap("wood_crowns:41")
		var mass: Mesh = TreeLeaves.leaves_of(TerrainDressing.mesh_for(kind), kind)
		LapSpy_wood_crowns.lap("wood_crowns:42")
		if mass == null or not touches(placements[i], tree["pose"], mass):
			LapSpy_wood_crowns.lap("wood_crowns:43")
			continue
		LapSpy_wood_crowns.lap("wood_crowns:44")
		if not hung.has(kind):
			LapSpy_wood_crowns.lap("wood_crowns:45")
			hung[kind] = []
		LapSpy_wood_crowns.lap("wood_crowns:46")
		hung[kind].append([placements[i], shade, tree["foot"]])
	LapSpy_wood_crowns.lap("wood_crowns:47")
	for kind: String in hung:
		LapSpy_wood_crowns.lap("wood_crowns:48")
		hang_kind(room, catalogue, kind, hung[kind], shadows)

## Whether a leaf of the tree posed `tree` is within the crown posed `crown`'s own radius: `mass` is that tree's leaf mass.
static func touches(crown: Transform3D, tree: Transform3D, mass: Mesh) -> bool:
	LapSpy_wood_crowns.lap("wood_crowns:52")
	var into: Transform3D = crown.affine_inverse() * tree
	LapSpy_wood_crowns.lap("wood_crowns:53")
	for point: Vector3 in mass.get_meta(TreeLeaves.STOOD) as PackedVector3Array:
		LapSpy_wood_crowns.lap("wood_crowns:54")
		if (into * point).length_squared() <= 1.0:
			LapSpy_wood_crowns.lap("wood_crowns:55")
			return true
	LapSpy_wood_crowns.lap("wood_crowns:56")
	return false

## The crowns `crowns` ([pose, colour, foot] each) of trees of `kind` as one batch: the tree's leaf mass in the leaf material its
## own batch is drawn with.
static func hang_kind(room: MapRoomView, catalogue: MapCatalogue, kind: String, crowns: Array, shadows: bool) -> void:
	LapSpy_wood_crowns.lap("wood_crowns:61")
	var trunks := room.get_node_or_null("Terrain_" + kind) as MultiMeshInstance3D
	LapSpy_wood_crowns.lap("wood_crowns:62")
	if trunks == null:
		LapSpy_wood_crowns.lap("wood_crowns:63")
		return
	LapSpy_wood_crowns.lap("wood_crowns:64")
	var mass: Mesh = TreeLeaves.leaves_of(TerrainDressing.mesh_for(kind), kind)
	LapSpy_wood_crowns.lap("wood_crowns:65")
	var leaf: Material = trunks.material_override
	LapSpy_wood_crowns.lap("wood_crowns:66")
	if leaf == null:
		LapSpy_wood_crowns.lap("wood_crowns:67")
		leaf = trunks.multimesh.mesh.surface_get_material(int(mass.get_meta(TreeLeaves.SURFACE)))
	LapSpy_wood_crowns.lap("wood_crowns:68")
	var on: bool = catalogue != null and DialRanks.on_dial(room, catalogue)
	LapSpy_wood_crowns.lap("wood_crowns:69")
	var dial: Dictionary = DistanceDial.numbers(catalogue)
	LapSpy_wood_crowns.lap("wood_crowns:70")
	var instances := MultiMesh.new()
	LapSpy_wood_crowns.lap("wood_crowns:71")
	instances.transform_format = MultiMesh.TRANSFORM_3D
	LapSpy_wood_crowns.lap("wood_crowns:72")
	instances.use_colors = true
	LapSpy_wood_crowns.lap("wood_crowns:73")
	instances.use_custom_data = on
	LapSpy_wood_crowns.lap("wood_crowns:74")
	instances.mesh = mass
	LapSpy_wood_crowns.lap("wood_crowns:75")
	instances.instance_count = crowns.size()
	LapSpy_wood_crowns.lap("wood_crowns:76")
	var kept: Array[Transform3D] = []
	LapSpy_wood_crowns.lap("wood_crowns:77")
	var feet := PackedVector3Array()
	LapSpy_wood_crowns.lap("wood_crowns:78")
	var custom: Array[Color] = []
	LapSpy_wood_crowns.lap("wood_crowns:79")
	for i: int in range(crowns.size()):
		LapSpy_wood_crowns.lap("wood_crowns:80")
		kept.append(crowns[i][0])
		LapSpy_wood_crowns.lap("wood_crowns:81")
		feet.append(crowns[i][2])
		LapSpy_wood_crowns.lap("wood_crowns:82")
		instances.set_instance_transform(i, kept[i])
		LapSpy_wood_crowns.lap("wood_crowns:83")
		instances.set_instance_color(i, crowns[i][1])
		LapSpy_wood_crowns.lap("wood_crowns:84")
		if on:
			LapSpy_wood_crowns.lap("wood_crowns:85")
			custom.append(custom_of(dial, kept[i], feet[i], DialRanks.counted_at(room, feet[i])))
			LapSpy_wood_crowns.lap("wood_crowns:86")
			instances.set_instance_custom_data(i, custom[i])
	LapSpy_wood_crowns.lap("wood_crowns:87")
	var batch: MultiMeshInstance3D = DrawReach.batch(instances, FarLevels.bias_of(kept))
	LapSpy_wood_crowns.lap("wood_crowns:88")
	batch.name = "%s_%s" % [NAME, kind]
	LapSpy_wood_crowns.lap("wood_crowns:89")
	batch.material_override = Palette.crowned(Palette.canopy(leaf as ShaderMaterial), mass, 0)
	LapSpy_wood_crowns.lap("wood_crowns:90")
	BatchPoses.keep(batch, kept)
	LapSpy_wood_crowns.lap("wood_crowns:91")
	batch.set_meta(FEET, feet)
	LapSpy_wood_crowns.lap("wood_crowns:92")
	if not shadows:
		LapSpy_wood_crowns.lap("wood_crowns:93")
		DrawReach.none(batch)
	LapSpy_wood_crowns.lap("wood_crowns:94")
	batch.set_meta("decorative", true)
	LapSpy_wood_crowns.lap("wood_crowns:95")
	batch.set_meta("overhead", true)
	LapSpy_wood_crowns.lap("wood_crowns:96")
	if on:
		LapSpy_wood_crowns.lap("wood_crowns:97")
		var stood := AABB(feet[0], Vector3.ZERO)
		LapSpy_wood_crowns.lap("wood_crowns:98")
		for foot: Vector3 in feet:
			LapSpy_wood_crowns.lap("wood_crowns:99")
			stood = stood.expand(foot)
		LapSpy_wood_crowns.lap("wood_crowns:100")
		DialRanks.keep(room, batch, PackedColorArray(custom), PackedFloat32Array(), stood)
		LapSpy_wood_crowns.lap("wood_crowns:101")
		batch.custom_aabb = instances.get_aabb().merge(stood)
	LapSpy_wood_crowns.lap("wood_crowns:102")
	room.add_child(batch)

## The crowns' batches of `room`.
static func batches(room: Node) -> Array[MultiMeshInstance3D]:
	LapSpy_wood_crowns.lap("wood_crowns:106")
	var found: Array[MultiMeshInstance3D] = []
	LapSpy_wood_crowns.lap("wood_crowns:107")
	for child: Node in room.get_children():
		LapSpy_wood_crowns.lap("wood_crowns:108")
		if child is MultiMeshInstance3D and str(child.name).begins_with(NAME):
			LapSpy_wood_crowns.lap("wood_crowns:109")
			found.append(child)
	LapSpy_wood_crowns.lap("wood_crowns:110")
	return found

## The leafy trees of `groups`, as they stand after the keep-outs and on the ground: each one's piece, pose, foot, reach and height.
static func standing(groups: Dictionary[String, Array]) -> Array[Dictionary]:
	LapSpy_wood_crowns.lap("wood_crowns:114")
	var trees: Array[Dictionary] = []
	LapSpy_wood_crowns.lap("wood_crowns:115")
	for kind: String in groups:
		LapSpy_wood_crowns.lap("wood_crowns:116")
		if not leafy(kind):
			LapSpy_wood_crowns.lap("wood_crowns:117")
			continue
		LapSpy_wood_crowns.lap("wood_crowns:118")
		for pose: Transform3D in groups[kind]:
			LapSpy_wood_crowns.lap("wood_crowns:119")
			var size: Vector3 = pose.basis.get_scale()
			LapSpy_wood_crowns.lap("wood_crowns:120")
			trees.append({"kind": kind, "pose": pose, "foot": pose.origin, "reach": NatureMeshes.drawn_radius_of(kind) * size.x,
				"height": NatureKit.height_of(kind) * size.y})
	LapSpy_wood_crowns.lap("wood_crowns:122")
	return trees

## Whether `kind` is a tree with leaves: a dead or bare one has none for a crown to be part of.
static func leafy(kind: String) -> bool:
	LapSpy_wood_crowns.lap("wood_crowns:126")
	return NatureKit.is_tree(kind) and kind != NAME.trim_prefix("Terrain_") and not "dead" in kind and not "bare" in kind

## The tree a crown with its middle at `middle` is on, the nearest of `trees` that holds it: the middle well inside the tree's own
## reach from its trunk (REACH_ON, MOST_OFF), and between LOWEST_ON of its height and its top. {} where no tree does.
static func trunk_under(trees: Array[Dictionary], middle: Vector3) -> Dictionary:
	LapSpy_wood_crowns.lap("wood_crowns:131")
	var best: Dictionary = {}
	LapSpy_wood_crowns.lap("wood_crowns:132")
	var nearest: float = INF
	LapSpy_wood_crowns.lap("wood_crowns:133")
	for tree: Dictionary in trees:
		LapSpy_wood_crowns.lap("wood_crowns:134")
		var foot: Vector3 = tree["foot"]
		LapSpy_wood_crowns.lap("wood_crowns:135")
		var away: float = Vector2(middle.x - foot.x, middle.z - foot.z).length()
		LapSpy_wood_crowns.lap("wood_crowns:136")
		var up: float = middle.y - foot.y
		LapSpy_wood_crowns.lap("wood_crowns:137")
		if away <= minf(float(tree["reach"]) * REACH_ON, MOST_OFF) and away < nearest and up >= float(tree["height"]) * LOWEST_ON and up <= float(tree["height"]):
			LapSpy_wood_crowns.lap("wood_crowns:138")
			best = tree
			LapSpy_wood_crowns.lap("wood_crowns:139")
			nearest = away
	LapSpy_wood_crowns.lap("wood_crowns:140")
	return best

const CARD_SAMPLES: Array[Vector3] = [Vector3(0.6, 0.2, 0.2), Vector3(0.2, 0.6, 0.2), Vector3(0.2, 0.2, 0.6)]

static func card_average(arrays: Array, source: StandardMaterial3D, atlas: Image = null) -> PackedColorArray:
	LapSpy_wood_crowns.lap("wood_crowns:145")
	var image: Image = atlas if atlas != null else GpuReadback.image(source.albedo_texture)
	LapSpy_wood_crowns.lap("wood_crowns:146")
	if image == null or image.is_empty() or (image.is_compressed() and image.decompress() != OK):
		LapSpy_wood_crowns.lap("wood_crowns:147")
		return PackedColorArray()
	LapSpy_wood_crowns.lap("wood_crowns:148")
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	LapSpy_wood_crowns.lap("wood_crowns:149")
	var order: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	LapSpy_wood_crowns.lap("wood_crowns:150")
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	LapSpy_wood_crowns.lap("wood_crowns:151")
	var colours: PackedColorArray = arrays[Mesh.ARRAY_COLOR] if arrays[Mesh.ARRAY_COLOR] is PackedColorArray else PackedColorArray()
	LapSpy_wood_crowns.lap("wood_crowns:152")
	var total: float = 0.0
	LapSpy_wood_crowns.lap("wood_crowns:153")
	var rgb := Color(0.0, 0.0, 0.0, 0.0)
	LapSpy_wood_crowns.lap("wood_crowns:154")
	var grey := Color(0.0, 0.0, 0.0, 0.0)
	LapSpy_wood_crowns.lap("wood_crowns:155")
	for t: int in range(0, order.size() - 2, 3):
		LapSpy_wood_crowns.lap("wood_crowns:156")
		var a: int = order[t]
		LapSpy_wood_crowns.lap("wood_crowns:157")
		var b: int = order[t + 1]
		LapSpy_wood_crowns.lap("wood_crowns:158")
		var c: int = order[t + 2]
		LapSpy_wood_crowns.lap("wood_crowns:159")
		if uvs[a] == uvs[b] and uvs[a] == uvs[c]:
			LapSpy_wood_crowns.lap("wood_crowns:160")
			continue
		LapSpy_wood_crowns.lap("wood_crowns:161")
		var area: float = (points[b] - points[a]).cross(points[c] - points[a]).length()
		LapSpy_wood_crowns.lap("wood_crowns:162")
		for w: Vector3 in CARD_SAMPLES:
			LapSpy_wood_crowns.lap("wood_crowns:163")
			var uv: Vector2 = uvs[a] * w.x + uvs[b] * w.y + uvs[c] * w.z
			LapSpy_wood_crowns.lap("wood_crowns:164")
			var texel: Color = image.get_pixel(clampi(int(uv.x * image.get_width()), 0, image.get_width() - 1), clampi(int(uv.y * image.get_height()), 0, image.get_height() - 1))
			LapSpy_wood_crowns.lap("wood_crowns:165")
			if texel.a < source.alpha_scissor_threshold:
				LapSpy_wood_crowns.lap("wood_crowns:166")
				continue
			LapSpy_wood_crowns.lap("wood_crowns:167")
			var tint: Color = Color.WHITE if colours.is_empty() else colours[a] * w.x + colours[b] * w.y + colours[c] * w.z
			LapSpy_wood_crowns.lap("wood_crowns:168")
			var light: float = texel.get_luminance()
			LapSpy_wood_crowns.lap("wood_crowns:169")
			rgb += Color(texel.r, texel.g, texel.b) * tint * area
			LapSpy_wood_crowns.lap("wood_crowns:170")
			grey += Color(light, light, light) * tint * area
			LapSpy_wood_crowns.lap("wood_crowns:171")
			total += area
	LapSpy_wood_crowns.lap("wood_crowns:172")
	return PackedColorArray([rgb / total, grey / total]) if total > 0.0 else PackedColorArray()

## Takes off the crowns of `room` on the tree whose foot is `foot` (a prop took the tree, PropSlots.clear_scatter()).
static func drop_on(room: MapRoomView, foot: Vector3) -> void:
	LapSpy_wood_crowns.lap("wood_crowns:176")
	for batch: MultiMeshInstance3D in batches(room):
		LapSpy_wood_crowns.lap("wood_crowns:177")
		var feet: PackedVector3Array = batch.get_meta(FEET, PackedVector3Array())
		LapSpy_wood_crowns.lap("wood_crowns:178")
		var poses: Array = BatchPoses.of(batch)
		LapSpy_wood_crowns.lap("wood_crowns:179")
		var dropped: Dictionary[int, Transform3D] = {}
		LapSpy_wood_crowns.lap("wood_crowns:180")
		for i: int in range(mini(feet.size(), poses.size())):
			LapSpy_wood_crowns.lap("wood_crowns:181")
			if feet[i].is_equal_approx(foot):
				LapSpy_wood_crowns.lap("wood_crowns:182")
				dropped[i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), foot)
		LapSpy_wood_crowns.lap("wood_crowns:183")
		BatchPoses.move(batch, dropped)

## The custom data of a crown posed `pose` hung from `foot` (room space; DistanceDial.pivot_of()), counted when its trunk is.
static func custom_of(dial: Dictionary, pose: Transform3D, foot: Vector3, counted: bool) -> Color:
	LapSpy_wood_crowns.lap("wood_crowns:187")
	var pivot: Vector3 = pose.basis.inverse() * (foot - pose.origin)
	LapSpy_wood_crowns.lap("wood_crowns:188")
	return PiecePlacer.crown_custom(dial, counted, maxf(-pivot.y, 0.0), Vector2(pivot.x, pivot.z))
