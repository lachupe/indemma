class_name BandGrowth
extends RefCounted
## The hedge the words name, drawn as a thicket (build_prop_thicket()).

## The hedge the room's words name (data/props/rules.json "hedge", MapProps.place()), drawn as a thicket rather than lone
## leafy bushes: into `holder` (a prop standing on a closed side, its +Z into the room), `length` along the side, tall
## masses of the hedgerow (NatureKit.HEDGE_TALL and its body, 1.8 to 2.8 high) each running into the next and wandering in
## and out, a lower fringe of scrub before them into the room here and there, a mass bulging further in now and then and a
## bush or two standing out beyond, in the hedgerow's shades at the place (RoomHedges.hedge_shade()); each on the ground
## under it, bedded a little. Seeded from `key`, so it is the same in every build.
static func build_prop_thicket(view: MapRoomView, holder: Node3D, length: float, key: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = key.hash()
	var body_pool: Array[String] = NatureKit.HEDGE_WOOD if view.terrain in ["FOREST", "BRUSH"] else NatureKit.HEDGE_BODY
	var bodies: Array[String] = [NatureKit.HEDGE_TALL[rng.randi() % NatureKit.HEDGE_TALL.size()],
		body_pool[rng.randi() % body_pool.size()]]
	var first: String = NatureKit.HEDGE_SCRUB[rng.randi() % NatureKit.HEDGE_SCRUB.size()]
	var fringes: Array[String] = [first, MapRoomView.pick_varied(rng, NatureKit.HEDGE_SCRUB, first)]
	var shade: int = RoomHedges.hedge_shade(RoomBands.map_point(view, holder.position), rng)
	var shades: Array[int] = [shade, clampi(shade + (1 if rng.randf() < 0.5 else -1), 0, NatureKit.HEDGE_SHADES.size() - 1)]
	var turn := Basis(Vector3.UP, holder.rotation.y)
	var place := func(piece: String, size: Vector3, x: float, z: float, tone: int) -> void:
		var mesh: Mesh = NatureMeshes.hedge_mesh(piece)
		if mesh == null:
			return
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.scale = size / mesh.get_aabb().size.max(Vector3.ONE * 0.01)
		node.rotation.y = (PI if rng.randf() < 0.5 else 0.0) + rng.randf_range(-0.2, 0.2)
		var at: Vector3 = holder.position + turn * Vector3(x, 0.0, z)
		node.position = Vector3(x, DrawnGround.in_room(view, Vector3(at.x, 0.0, at.z)) - holder.position.y - size.y * 0.12, z)
		node.material_override = RoomHedges.hedge_material(view, mesh, shades[tone])
		holder.add_child(node)
	var along: float = -length * 0.5 + rng.randf_range(0.0, 0.4)
	var back: float = rng.randf_range(-0.4, 0.2)
	while along < length * 0.5:
		var kind: int = rng.randi() % 2
		var width: float = rng.randf_range(1.6, 2.4)
		var height: float = rng.randf_range(1.8, 2.8)
		var depth: float = rng.randf_range(1.0, 1.5)
		back = clampf(back + rng.randf_range(-0.35, 0.35), -0.6, 0.3)
		var middle: float = along + width * 0.5
		place.call(bodies[kind], Vector3(width, height / 0.88, depth), middle, back, kind)
		var roll: float = rng.randf()
		if roll < 0.2:
			# A mass bulging further into the room.
			place.call(bodies[1 - kind], Vector3(width * 0.8, height * 0.8 / 0.88, depth), middle + rng.randf_range(-0.4, 0.4),
				back + depth * 0.8, 1 - kind)
		elif roll < 0.75:
			var which: int = rng.randi() % 2
			place.call(fringes[which], Vector3(rng.randf_range(1.2, 2.0), rng.randf_range(0.9, 1.5) / 0.88, rng.randf_range(0.8, 1.2)),
				middle + rng.randf_range(-0.5, 0.5), back + depth * 0.5 + rng.randf_range(0.2, 0.5), which)
		along += width * rng.randf_range(0.62, 0.78)
	# A bush or two standing out before it.
	for i: int in range(rng.randi_range(1, 2)):
		var which: int = rng.randi() % 2
		var size: float = rng.randf_range(0.9, 1.3)
		place.call(fringes[which], Vector3(size * 1.2, size / 0.88, size), rng.randf_range(-length * 0.4, length * 0.4),
			rng.randf_range(1.6, 2.3), which)
