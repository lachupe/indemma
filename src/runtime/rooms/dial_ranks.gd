class_name DialRanks
extends RefCounted
## A room's dressing by class and rank for the distance dial (FEAT.294, DistanceDial): everything TerrainDressing.lay_groups()
## draws takes a class (PiecePlacer.class_of()), and the classes that multiply far off (DistanceDial.count_far() over 1: trees,
## undergrowth, small stones) get extra ranks (extras(), through PiecePlacer.extra_ranks()): (count_far - 1) as many again as the room has of its own, placed
## through the same rules as its own (TerrainDressing.add(): the active area and its ways, the roads, a tree by its trunk; then
## lay_groups' keep-outs, DressingKeepOuts), each tested with the largest footprint it ever has (DistanceDial.peak()), from a
## draw of their own so the room's own pieces stay as they were. They fill the room more evenly than its own, which gather
## by the closed sides: from afar a wood reads closed. The shader keeps them at nothing near the figure and grows them in
## as t rises (palette.gdshaderinc); DialFollow draws only those that can show.
##
## Off the dial: miniatures and instances (they keep their own scale) and indoors. A dark wood's and a CanopyWood room's trees
## are on it (FEAT.295), their hung crowns with them (WoodCrowns). A dark wood's webs and eyes are not: a web spans the gap
## between two trunks, which stay where they stand (only their size changes), and hangs at most 3.2 over the ground, under
## the shortest shrunk trunk (9.5 x 0.35); the eyes end at 60 units.

## The meta on a batch: how many of its pieces are the room's own (the first ones); the rest are extra ranks.
const BASE: StringName = &"dial_base"
## The meta on a batch with extra ranks: the t each starts at, in the batch's order (rising).
const STARTS: StringName = &"dial_starts"
## The meta on a batch on the dial: each piece's custom data (custom_of()), which the renderer keeps out of reach of the CPU.
const CUSTOM: StringName = &"dial_custom"
## The meta on a batch with extra ranks: the box its pieces' feet stand in (its frame), which their t is taken at.
const FEET: StringName = &"dial_feet"
## The meta on a room: its batches with extra ranks (DialFollow).
const BATCHES: StringName = &"dial_batches"
## The meta on a room: the poses of what stands against a cliff face (FeatureDressing's overhangs and arches), which stays
## off the dial: shrunk about its own foot it would come off the face, and an overhang's top off its crags.
const FIXED: StringName = &"dial_fixed"
## The meta on a room: the poses (as planted, before they are settled on the ground) of what its words count (FEAT.319: the one
## tree a room is named for, CanopyWood): class COUNTED (PiecePlacer.class_of()), one at every t, no base for extra ranks. Laid by
## count() while TerrainDressing.build_details() dresses the room, which clears it first.
const COUNTED: StringName = &"dial_counted"

## The meta on a room: its LANDMARK prop (FEAT.328, PiecePlacer.landmark_of()), [a WeakRef to its holder, its scale as built, its
## height at that scale, its meshes]; DialFollow.hold_landmarks() draws it at DistanceDial.landmark_at() each frame. Laid by
## mark_landmark() when MapProps.build() has stood the room's props.
const LANDMARK: StringName = &"dial_landmark"

## The meta on a room: its props that thin out as the camera draws back (FIX.754: a scattered or littered item's spares,
## PropAmounts.DIAL_END), [[a WeakRef to its holder, its scale as built, the t it has thinned out at], ...]; DialFollow.hold_thinned()
## draws each at DistanceDial.faded_at() each frame. Laid by thin() as MapProps.build() stands them.
const THINNED: StringName = &"dial_thinned"

## Marks `holder` as `room`'s landmark (none: `room` has none), drawn as far as its room (PropDetail.keep()).
static func mark_landmark(room: Node3D, holder: Node3D) -> void:
	room.remove_meta(LANDMARK)
	if holder != null:
		room.set_meta(LANDMARK, [weakref(holder), holder.scale, MapProps.extent_of(holder).size.y * holder.scale.y,
			holder.find_children("*", "MeshInstance3D", true, false)])
		PropDetail.keep(holder)

## Marks `holder` (a prop of `room`) as thinning out at dial value `end` (THINNED).
static func thin(room: Node3D, holder: Node3D, end: float) -> void:
	var kept: Array = room.get_meta(THINNED, [])
	kept.append([weakref(holder), holder.scale, end])
	room.set_meta(THINNED, kept)

## Draws `room`'s thinning props (THINNED) at dial value `t_of`.call(their position) (DistanceDial.faded_at()): sized down to
## nothing and then hidden, shown again whole as the camera comes back.
static func size_thinned(room: Node3D, dial: Dictionary, t_of: Callable) -> void:
	for mark: Array in room.get_meta(THINNED, []):
		var holder := (mark[0] as WeakRef).get_ref() as Node3D
		if holder == null or not holder.is_inside_tree():
			continue
		var factor: float = DistanceDial.faded_at(dial, float(t_of.call(holder.global_position)), float(mark[2]))
		var wanted: Vector3 = (mark[1] as Vector3) * maxf(factor, 0.001)
		if not holder.scale.is_equal_approx(wanted):
			holder.scale = wanted
		holder.visible = factor > 0.001

## Draws `room`'s landmark at `factor` of its size as built (DialRanks.LANDMARK), its meshes' detail kept for that size
## (lod_bias: FarLevels.bias_of()'s rule, never under 1).
static func size_landmark(room: Node3D, factor: float) -> void:
	var mark: Array = room.get_meta(LANDMARK)
	var holder := (mark[0] as WeakRef).get_ref() as Node3D
	var wanted: Vector3 = (mark[1] as Vector3) * factor
	if holder == null or holder.scale.is_equal_approx(wanted):
		return
	holder.scale = wanted
	for piece: Variant in mark[3]:
		if is_instance_valid(piece):
			DrawReach.levels(piece as GeometryInstance3D, maxf(factor, 1.0))

## Marks `poses` of `room` as what its words count (COUNTED).
static func count(room: Node3D, poses: Array) -> void:
	var kept: Array = room.get_meta(COUNTED, [])
	kept.append_array(poses)
	room.set_meta(COUNTED, kept)

## Whether a piece of `room` standing at `point` (settled or not: only its place across the ground is compared) is one it counts.
static func counted_at(room: Node3D, point: Vector3) -> bool:
	for pose: Transform3D in room.get_meta(COUNTED, []):
		if Vector2(pose.origin.x - point.x, pose.origin.z - point.z).length() < 0.01:
			return true
	return false

## The share of its reach a piece of `kind` standing at `point` takes of `room`'s floor (PropSlots.occupied(), clear_scatter()): the
## named tree only its trunk (TerrainDressing.TRUNK_SHARE, as it was stood), so a prop may stand under its crown and none clears it
## for its crown's reach, leaving its crowns hung over nothing (FEAT.319); everything else its whole reach.
static func floor_share(room: Node3D, kind: String, point: Vector3) -> float:
	return TerrainDressing.TRUNK_SHARE if NatureKit.is_tree(kind) and counted_at(room, point) else 1.0

## Whether `room` is on the dial: outdoors on the world's grid, not a miniature's nor an instance's (those keep their scale).
static func on_dial(room: MapRoomView, catalogue: MapCatalogue) -> bool:
	return DistanceDial.on(DistanceDial.numbers(catalogue)) and not room.miniature and catalogue.layout != null \
		and catalogue.layout.frame_of(room.id) == MapLayout.WORLD and room.terrain != "INDOORS"

## The extra ranks of the room's own pieces in `groups`, before the keep-outs: [the extras as groups of their own (the same
## kinds, each in the order they grow in), the t each pose starts at (Transform3D -> float)]. Main thread, inside
## TerrainDressing.build_details() (add() keeps off the roads of the room it dresses). The ranks are PiecePlacer's
## (extra_ranks(), class_of()); this draws the darts: a point over the room, a model among the room's own of the class.
static func extras(groups: Dictionary[String, Array], room: MapRoomView, catalogue: MapCatalogue) -> Array:
	var dial: Dictionary = DistanceDial.numbers(catalogue)
	var placed: Dictionary[String, Array] = {}
	var starts: Dictionary = {}
	var models: Dictionary[int, Array] = {}
	var taken: Dictionary[int, PiecePlacer.Crowd] = {}
	var counted: Array = room.get_meta(COUNTED, [])
	for kind: String in groups:
		for pose: Transform3D in groups[kind]:
			var kind_class: int = PiecePlacer.class_of(dial, kind, pose, false, counted)
			if not PiecePlacer.multiplies(dial, kind_class):
				continue
			if not models.has(kind_class):
				models[kind_class] = []
				taken[kind_class] = PiecePlacer.Crowd.new()
			if not SideDressing.spilled(kind):   # a wood's spill (FEAT.306) is no base for extra ranks, only kept clear
				models[kind_class].append([kind, pose])
			taken[kind_class].add(pose.origin, PiecePlacer.footprint(kind, pose.basis.get_scale().x))
	var rng := RandomNumberGenerator.new()
	rng.seed = (OverlayKeys.stable_key(catalogue, room.id) + ":dial-ranks-v2").hash()
	var jitter: Vector2 = PiecePlacer.size_jitter(dial)
	# A far rank (its start past area_start) may stand on the active area and its ways, all but their core (FEAT.303): from afar a
	# wood reads closed, and it has shrunk to nothing before the figure arrives. Roads never.
	var far_area: ActiveArea = RoomArea.dressing_of(room).core()
	for kind_class: int in models:
		var own: Array = models[kind_class]
		var reach: float = float(DistanceDial.class_numbers(dial, kind_class).get("reach", 7.0))
		var dart: Callable = func(_slot: int, _attempt: int, _start: float) -> Array:
			var point := Vector3(rng.randf_range(-reach, reach), 0.0, rng.randf_range(-reach, reach))
			var model: Array = own[rng.randi() % own.size()]
			var kind: String = model[0]
			var size: Vector3 = (model[1] as Transform3D).basis.get_scale() * rng.randf_range(jitter.x, jitter.y)
			var yaw: float = rng.randf_range(0.0, TAU)
			return [kind, point, PiecePlacer.footprint(kind, size.x), size, yaw]
		var take: Callable = func(d: Array, start: float, foot: float) -> int:
			var kind: String = d[0]
			var point: Vector3 = d[1]
			if RoomExits.in_stairwell(room, point, 0.3):
				return PiecePlacer.AGAIN
			if not SideDressing.keeps(kind, point):
				return PiecePlacer.DROP       # the wood's thinning toward open ground (FEAT.306) takes the slot, not moves it
			if TerrainDressing.add(placed, kind, point, d[3], float(d[4]), foot, far_area if start >= DistanceDial.area_start(dial) else null):
				starts[placed[kind][-1]] = start
				return PiecePlacer.TAKEN
			return PiecePlacer.AGAIN
		PiecePlacer.extra_ranks(dial, kind_class, own.size(), "", taken[kind_class], dart, take)
	return [placed, starts]

## Keeps on `batch` of `room` its pieces' custom data and, where it has extra ranks, for DialFollow's counts: the t each starts
## at (`ranks`, rising in its order), the box their feet stand in, and the batch on the room's list.
static func keep(room: Node3D, batch: MultiMeshInstance3D, custom: Array[Color], ranks: PackedFloat32Array) -> void:
	batch.set_meta(CUSTOM, PackedColorArray(custom))
	if ranks.is_empty():
		return
	batch.set_meta(STARTS, ranks)
	var feet := AABB()
	var poses: Array = BatchPoses.of(batch)
	for i: int in range(poses.size()):
		var at: Vector3 = (poses[i] as Transform3D).origin
		feet = AABB(at, Vector3.ZERO) if i == 0 else feet.expand(at)
	batch.set_meta(FEET, feet)
	var kept: Array = room.get_meta(BATCHES, [])
	kept.append(weakref(batch))
	room.set_meta(BATCHES, kept)

## The custom data of piece `i` of `batch` (all zero, off, for a batch not on the dial).
static func custom_at(batch: MultiMeshInstance3D, i: int) -> Color:
	var held: PackedColorArray = batch.get_meta(CUSTOM, PackedColorArray())
	return held[i] if i < held.size() else Color(0, 0, 0, 0)

## Whether a batch drawn with `mesh` and `material` reads its instances' custom data: every surface goes through the palette's
## vertex() (palette.gdshaderinc). A piece drawn otherwise (the fallback sphere of a checkout without the pack) stays off:
## its extra ranks would stand at full size near the figure.
static func palette_drawn(mesh: Mesh, material: Material) -> bool:
	if material != null:
		return material is ShaderMaterial and Palette.is_palette((material as ShaderMaterial).shader)
	for surface: int in range(mesh.get_surface_count()):
		var own := mesh.surface_get_material(surface) as ShaderMaterial
		if own == null or not Palette.is_palette(own.shader):
			return false
	return mesh.get_surface_count() > 0
