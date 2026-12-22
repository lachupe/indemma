class_name ZoneDressing
extends RefCounted
## A play zone room's human-sized dressing at the zone's scale (FEAT.268; the user, 2026-11-24: "build props at the room's play
## scale, decided at bake time"). The bake writes each room's scale and how its dressing is drawn (play_zones.json, PlayZone); the
## game draws what it decided, once, as the room is built (MapWindow.make_room()), with nothing resized later.
##
## SCALED: the dressing is laid as a full-size room round the zone drawn back out to full size (RoomArea.dressing_of()), then drawn
## through ONE transform, scaled by the zone's scale about its stand point, each piece set on the floor under where it comes to stand:
##   - the room's props (MapProps' "Props"): furniture, barrels, clutter, the amounts;
##   - the terrain and feature dressing batches ("Terrain_*", FeatureDressing's, a cave's stalagmites and rubble), their extra ranks
##     with them.
## A prop on a wall (MapProps.mounted(), hung, or set WALL/HANG: a torch, a banner, a mural) and a piece against a cliff face
## (DialRanks.FIXED) is drawn at the scale where it stands, against its own wall, never pulled off it toward the stand point (the user,
## 2026-11-24: "in bake it should be still ok"). The frame stays full size: the floor, the sides and their feet, the ways up and down,
## exit posts and signs, doors, the ceiling and shell rock, a deck or a way through (frame(): the bridge's model, an arranged
## colonnade), a worked hall's colonnade, gem models. Theory mobs and the live figures take PlayScale.figure() themselves.
##
## BARE (PlayZone.BARE): no dressing at all, the place's model is the room (Durin's Bridge 34275: "There will be no dressing, this is
## the room, this is the bridge"): dressed() is false (MapTerrain lays no dressing), kept() keeps only a deck or a way through.

## The meta on a piece drawn at the zone's scale: the scale (tests read it).
const META: StringName = &"zone_scale"
## The terrain's own batches a cave lays (TerrainDressing.build_cave_details()): its stalagmites (a worked hall's colonnade: frame) and rubble.
const CAVE_BATCHES: Array[String] = ["CavePillars", "CavePillarFeet", "CavePillarHeads", "CaveFloor"]
## How near a piece's place across the ground lies to a pose of DialRanks.FIXED to count as one (they are compared before settling).
const FACE_NEAR: float = 0.01

## Whether room `id` has any dressing drawn (false: a BARE play zone).
static func dressed(catalogue: MapCatalogue, id: String) -> bool:
	return PlayZone.dressing_of(catalogue, id) != PlayZone.BARE

## The props of `items` a room keeps (MapProps.build()): all, but in a BARE play zone only a deck or a way through (the place itself),
## the rest lost to `fates` with the reason.
static func kept(catalogue: MapCatalogue, id: String, items: Array[Dictionary], fates: Dictionary) -> Array[Dictionary]:
	if dressed(catalogue, id):
		return items
	return PropFates.lose(items, fates, "the room's play zone has no dressing: the place's model is the room (FEAT.268)",
		func(item: Dictionary) -> bool: return str(PropNames.kinds().get(PropNames.kind_of(str(item["prop"])), {}).get("place", "")) != "span")

## Draws `view`'s dressing at its play zone's scale (nothing in a room with none, or BARE). Once, after MapProps.build().
static func lay(view: MapRoomView) -> void:
	var record: Dictionary = view.play_zone
	if record.is_empty() or PlayZone.dressing_in(record) == PlayZone.BARE:
		return
	var s: float = PlayZone.scale_in(record)
	if s >= 1.0:
		return
	var stand: Vector3 = PlayZone.stand_of(record)
	var ground: Callable = Placement.view_ground(view)
	var props := view.get_node_or_null("Props") as Node3D
	if props != null:
		for child: Node in props.get_children():
			var holder := child as Node3D
			if holder == null or frame(holder):
				continue
			var pose: Transform3D = props.transform * holder.transform
			pose = prop_pose(holder, pose, s, stand, ground)
			holder.transform = props.transform.affine_inverse() * pose
			holder.set_meta(META, s)
	var faces: Array = view.get_meta(DialRanks.FIXED, [])
	for child: Node in view.get_children():
		var batch := child as MultiMeshInstance3D
		if batch == null or batch.multimesh == null or not scaled_batch(view, str(batch.name)):
			continue
		var poses: Array = BatchPoses.of(batch)
		var count: int = mini(poses.size(), batch.multimesh.instance_count)
		var moved: Array = []
		for i: int in range(count):
			var local: Transform3D = poses[i]
			var pose: Transform3D = batch.transform * local
			pose = in_place(pose, s, ground) if at_face(faces, pose.origin) else drawn(pose, s, stand, ground)
			local = batch.transform.affine_inverse() * pose
			batch.multimesh.set_instance_transform(i, local)
			moved.append(local)
		if not poses.is_empty():
			BatchPoses.keep(batch, moved)
		if batch.has_meta(DialRanks.FEET):
			var feet := AABB()
			for i: int in range(moved.size()):
				feet = AABB((moved[i] as Transform3D).origin, Vector3.ZERO) if i == 0 else feet.expand((moved[i] as Transform3D).origin)
			batch.set_meta(DialRanks.FEET, feet)
		batch.set_meta(META, s)
	for batch: DrawnBatch in view.dressing.batches:
		var feet := AABB()
		for i: int in range(batch.count()):
			var pose: Transform3D = batch.pose(i)
			pose = in_place(pose, s, ground) if at_face(faces, pose.origin) else drawn(pose, s, stand, ground)
			batch.move(i, pose)
			feet = AABB(pose.origin, Vector3.ZERO) if i == 0 else feet.expand(pose.origin)
		batch.feet = feet
	# The landmark is drawn by the dial at a share of its size as built (DialRanks.size_landmark()): as built is now the zone's.
	var mark: Array = view.get_meta(DialRanks.LANDMARK, [])
	if not mark.is_empty() and (mark[0] as WeakRef).get_ref() != null:
		DialRanks.mark_landmark(view, (mark[0] as WeakRef).get_ref() as Node3D)

## Whether a view's batch named `label` is the room's dressing drawn at the zone's scale (not a worked hall's colonnade).
static func scaled_batch(view: MapRoomView, label: String) -> bool:
	if label.begins_with("Terrain_") or label.begins_with(FeatureDressing.BATCH_PREFIX):
		return true
	return label in CAVE_BATCHES and not (label.begins_with("CavePillar") and view.masonry == "worked")

## The meta MapProps keeps on a prop holder: whether a hand may drag it (false: a deck, a way through, an arranged set, wall art).
const MOVABLE: StringName = &"movable"
## The meta PropWallArt keeps on a piece of wall art.
const ART: StringName = &"art"

## Whether a prop is the room's frame, drawn full size: a deck or a way through, an arranged colonnade (MapProps' unmovable), not wall art.
static func frame(holder: Node3D) -> bool:
	return not bool(holder.get_meta(MOVABLE, true)) and not holder.has_meta(ART)

## Whether a prop is on a wall: mounted off the floor (MapProps.mounted()), hung, wall art, or set WALL or HANG.
static func on_wall(holder: Node3D) -> bool:
	var footing: int = int((holder.get_meta(Placement.META, {}) as Dictionary).get("footing", -1))
	return MapProps.mounted(holder) or holder.has_meta("hung") or holder.has_meta(ART) or footing in [Placement.Footing.WALL, Placement.Footing.HANG]

## Whether a piece at `at` is one standing against a cliff face (DialRanks.FIXED's poses).
static func at_face(faces: Array, at: Vector3) -> bool:
	for pose: Variant in faces:
		var there: Vector3 = (pose as Transform3D).origin
		if Vector2(there.x - at.x, there.z - at.z).length() < FACE_NEAR:
			return true
	return false

static func prop_pose(holder: Node3D, pose: Transform3D, s: float, stand: Vector3, ground: Callable) -> Transform3D:
	if s >= 1.0 or frame(holder):
		return pose
	return in_place(pose, s, ground) if on_wall(holder) else drawn(pose, s, stand, ground)

## A pose of the full-size room drawn through the zone's transform: across the ground `s` of the way from the stand point, `s` its
## size, its height over the floor `s` of what it was, on the floor where it now stands.
static func drawn(pose: Transform3D, s: float, stand: Vector3, ground: Callable) -> Transform3D:
	var from: Vector3 = pose.origin
	var to := Vector3(stand.x + (from.x - stand.x) * s, 0.0, stand.z + (from.z - stand.z) * s)
	to.y = float(ground.call(to)) + (from.y - float(ground.call(Vector3(from.x, 0.0, from.z)))) * s
	return Transform3D(pose.basis * s, to)

## A pose drawn at the zone's scale where it stands (a prop on a wall, a piece at a face): `s` its size and its height over the floor.
static func in_place(pose: Transform3D, s: float, ground: Callable) -> Transform3D:
	var at: Vector3 = pose.origin
	var floor_y: float = float(ground.call(Vector3(at.x, 0.0, at.z)))
	return Transform3D(pose.basis * s, Vector3(at.x, floor_y + (at.y - floor_y) * s, at.z))
