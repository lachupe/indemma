extends RefCounted

# The one rule of a portal's model hanging over its ground, which tests/entrances_smoke.gd and tests/rules_build_smoke.gd both hold (they
# read it each their own way till 2026-11-14: entrances_smoke failed the draped ruined village at 120597 S and 87 E's tower, which
# rules_build_smoke lets by the rules below; FIX.511).

## The named residuals: building_fronts_ratchet.json `floating`, {space: the most air under it}.
const RATCHET: String = "res://tests/building_fronts_ratchet.json"
const MARGIN: float = 0.05

## How far the model of `root` hangs over the lowest ground under its box (ModelFooting.standing_ground()): its lowest point, its foot of rock
## included. 0 for a draped model (a village, a walled town: Placement.drape()), which follows the land vertex by vertex: its square box's
## lowest point against the lowest land anywhere under that box is no float (Hobbiton Hill 0.6, the land falling away at a corner past its
## round edge; the ruined village at 120597 S 2.2).
static func air(root: LocalSpaceRoot, origin: Vector3i) -> float:
	var icon: PortalIcon = root.icon
	if icon.has_meta(Placement.DRAPED):
		var air_gap: float = 0.0
		if icon.has_meta(StoneRing.META):
			var ground: Callable = LandPoints.ground_through(root.catalogue.layout, origin, root.transform)
			for piece: MeshInstance3D in icon.pieces:
				if str(piece.get_meta("label", "")) != "Border":
					continue
				var gap: float = INF
				for surface: int in piece.mesh.get_surface_count():
					for vertex: Vector3 in GpuReadback.arrays(piece.mesh, surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array:
						var at: Vector3 = icon.transform * piece.transform * vertex
						gap = minf(gap, at.y - float(ground.call(at)))
				air_gap = maxf(air_gap, gap)
		return air_gap
	var placed: Transform3D = root.transform * icon.transform
	var lowest: float = placed.origin.y + ModelFooting.bounds(icon).position.y
	for piece: MeshInstance3D in icon.pieces:
		if Placement.is_foot(piece) and piece.mesh != null:
			lowest = minf(lowest, (placed * piece.transform * piece.mesh.get_aabb()).position.y)
	for child: Node in icon.get_children():
		var foot: MeshInstance3D = child as MeshInstance3D
		if foot != null and Placement.is_foot(foot) and foot.mesh != null:
			lowest = minf(lowest, (placed * foot.transform * foot.mesh.get_aabb()).position.y)
	# The free rock in a room of water (CaveMouth.WATER, `knob_water`: ModelFooting.knob_on_land() sinks its sill KNOB_SINK under the room's
	# floor, which is the water's surface) rests on the water: measured against that water level, not the river bed under it (the
	# coordinator's call, 2026-11-16, at 116953 W and 13448 N). The one exception to the lowest ground.
	if icon.has_meta(CaveMouth.WATER) or icon.has_meta(BuildingFront.ON_WATER):     # (and a house the bake stood over the water, FIX.785)
		var water: float = ModelFooting.door_floor(root, origin)
		if not is_nan(water):
			return lowest - water
	if int((icon.get_meta(Placement.META, {}) as Dictionary).get("footing", -1)) == Placement.Footing.HANG:
		var climb: AABB = climb_of(root, origin)
		var under: AABB = placed * ModelFooting.bounds(icon)
		if climb.size.y > 0.0 and climb.position.y <= ModelFooting.door_floor(root, origin) + Placement.FOOT_LEAST \
				and Rect2(climb.position.x, climb.position.z, climb.size.x, climb.size.z).intersects(Rect2(under.position.x, under.position.z, under.size.x, under.size.z)):
			return lowest - climb.end.y
	return lowest - ModelFooting.standing_ground(root, origin).x

static func climb_of(root: LocalSpaceRoot, origin: Vector3i) -> AABB:
	var holder := root.get_parent() as Node3D
	var view := MapRoomView.new()
	holder.add_child(view)
	view.transform = RectIndex.room_transform(root.catalogue.layout, root.outside_room(), MapLayout.WORLD, origin)
	view.build_map_room(root.catalogue, root.overlay, root.outside_room())
	var climbs := AABB()
	var well: Node = view.get_node_or_null("Ground/Ascent")
	if well != null:
		for mesh: MeshInstance3D in well.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null:
				continue
			var span: AABB = holder.global_transform.affine_inverse() * mesh.global_transform * mesh.mesh.get_aabb()
			climbs = span if climbs.size == Vector3.ZERO else climbs.merge(span)
	holder.remove_child(view)
	view.free()
	return climbs

## Whether `over` units of air under the model of the space `space` is a residual the ratchet names (a stood front's back corner after the
## bake's levelling; Fable, 2026-11-12: may only fall, fixed in the bake).
static func named(space: String, over: float) -> bool:
	var known: Dictionary = (JsonFile.cached(RATCHET) as Dictionary).get("floating", {})
	return known.has(space) and over <= float(known[space]) + MARGIN
