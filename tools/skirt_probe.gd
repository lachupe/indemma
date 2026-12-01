extends "res://tools/lib/tool_base.gd"

# What the soil skirt makes of a room's floor's edge (SoilSkirt, R.3 P3), against the ground audit's reading of it
# (tools/terrain_faults_probe.gd, check b): the room put in the window, settled, then for each side its step, the land's
# and the cliff's stretches, and at the audit's nine points the floor's height, what is across and what the skirt's boxes
# cover there; then the skirt's own points along that side. Headless.
#
#   ./run.sh --headless --script tools/skirt_probe.gd -- --map=$(tools/store_paths.py map) --room=8349:2,5940 (a room, and a side of it)

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const Audit = preload("res://tools/terrain_faults_probe.gd")
const FiguresProbe = preload("res://tools/figures_ground_probe.gd")

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var app: Node3D = load("res://scenes/world.tscn").instantiate()
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	await process_frame
	app.startup_watch.begin_load(HeadlessWorld.require(), HeadlessWorld.OVERLAY)
	if not await await_until(func() -> bool: return not app.loading, 300.0, "the map load"):
		return
	app.window.radius = 3
	for spec: String in HeadlessWorld.argument("room").split(",", false):
		var id: String = spec.get_slice(":", 0)
		var only: int = int(spec.get_slice(":", 1)) if ":" in spec else -1
		await probe(app, id, only)
	end_test(0)

func probe(app: Node3D, id: String, only: int) -> void:
	app.navigator.request_room(id, true)
	await FiguresProbe.settle(self, app)
	var catalogue: MapCatalogue = app.catalogue
	var layout: MapLayout = catalogue.layout
	var view: MapRoomView = app.window.view_of(id)
	if view == null:
		print("no view of ", id)
		return
	var all: Array = []
	for other: MapRoomView in app.window.views.values():
		if other != null and other.is_visible_in_tree():
			all.append(other)
	var index: Dictionary = Audit.ground_index(all)
	var land: LandHeight = app.walker.land_height()
	print("room %s %s terrain %s miniature %s frame %s storey %d floor %.2f relief %d edge %d" % [id, catalogue.rooms[id].get("name", ""),
		view.terrain, view.miniature, layout.frame_of(id), layout.storey_of(id), view.global_position.y,
		(view.ground_facts.relief as PackedFloat32Array).size(), (view.ground_facts.land_edge as PackedFloat32Array).size()])
	print("land spans ", view.ground_facts.land_spans, "  cliff ", RoomFaces.cliff_facts(view, catalogue).slice(0, 2))
	var skirt: MeshInstance3D = view.get_node_or_null("Ground/" + SoilSkirt.NAME) as MeshInstance3D
	var boxes: Array[AABB] = []
	if skirt != null and skirt.mesh is SkirtMesh:
		for box: AABB in (skirt.mesh as SkirtMesh).boxes:
			boxes.append(skirt.global_transform * box)
	print("skirt boxes: ", boxes.size())
	var ctx: Dictionary = SoilSkirt.context(view, catalogue, app.overlay)
	var samples: Array[Dictionary] = SoilSkirt.outline(ctx)
	var place: Transform3D = RoomGroundFrame.ground_node(view).global_transform
	var debug: String = HeadlessWorld.argument("debug")
	if not debug.is_empty():
		var q := Vector2(0.0, -8.05)
		var spot: Vector3 = (ctx["place"] as Transform3D) * Vector3(q.x, 0.0, q.y)
		var cell := Vector3i(roundi(spot.x / Grid.SIZE), roundi(-spot.z / Grid.SIZE), 0)
		print("debug spot %s cell %s world rooms %s %s cell_of %s frame %s storey %d drawn %s bridge %s" % [spot, cell,
			layout.rooms_at(MapLayout.WORLD, cell), debug, layout.cell_of(debug), layout.frame_of(debug), layout.storey_of(debug),
			catalogue.drawn(debug), SoilSkirt.bridge(catalogue, app.overlay, debug)])
		print("debug ground ", SoilSkirt.room_ground(ctx, debug, spot), " place ", RectIndex.room_transform(layout, debug, MapLayout.WORLD, Vector3i.ZERO).origin)
	for side: int in range(4):
		if only >= 0 and side != only:
			continue
		var lows: Array[String] = []
		if side < view.wall_groups.size() and view.wall_groups[side] != null:
			for piece: Node in view.wall_groups[side].find_children("*", "MeshInstance3D", true, false):
				var shape := piece as MeshInstance3D
				if shape.mesh != null and shape.is_visible_in_tree():
					var box: AABB = shape.global_transform * shape.mesh.get_aabb()
					lows.append("%s %.2f..%.2f s%.2f" % [shape.name, box.position.y, box.end.y, shape.scale.y])
		print("side %d wall pieces: %s" % [side, lows])
		print("side %d step %s beside %s" % [side, view.side_steps[side] if side < view.side_steps.size() else {}, layout.beside(id, side)])
		var outward: Vector3 = view.normals[side]
		var tangent := Vector3(-outward.z, 0.0, outward.x)
		for k: int in range(9):
			var along: float = -7.5 + 15.0 * k / 8.0
			var line: Vector3 = place * (outward * 8.0 + tangent * along)
			var inner: Vector3 = place * (outward * 7.95 + tangent * along)
			var outer: Vector3 = place * (outward * 8.05 + tangent * along)
			var own: float = Audit.floor_height(index, view, Vector2(inner.x, inner.z))
			var others: Array = Audit.other_floors(index, layout, view, Vector2(outer.x, outer.z), own)
			var land_h: float = Audit.land_mesh(land, Vector2(outer.x, outer.z)) if land != null else NAN
			var cover: String = ""
			for box: AABB in boxes:
				var grown: AABB = box.grow(0.35)
				if line.x >= grown.position.x and line.x <= grown.end.x and line.z >= grown.position.z and line.z <= grown.end.z:
					cover += " [%.2f..%.2f]" % [box.position.y, box.end.y]
			var across_text: String = ""
			for pair: Array in others:
				across_text += " %s=%.2f" % [(pair[0] as MapRoomView).id, float(pair[1])]
			# What a piece standing on the line here stands on (MapRoomView.foot_ground()), just out over the line.
			view._catalogue = catalogue
			view._overlay = app.overlay
			view.soil = {}
			view.segment = Transform3D.IDENTITY
			var ground_at: Vector3 = RoomGroundFrame.ground_node(view).transform * (outward * 8.3 + tangent * along)
			var foot: float = view.global_position.y + RoomGroundFrame.foot_ground(view, ground_at)
			var on: Vector3 = outward * 8.0 + tangent * along
			var lowest_own: float = RoomGroundFrame.lowest_ground(view, on, CaveKit.SEGMENT * 0.5, tangent, outward)
			var lowest_across: float = RoomGroundFrame.lowest_ground(view, on, CaveKit.SEGMENT * 0.5, tangent, outward, true)
			print("    lowest own %.2f across %.2f (view-local), view scale %s ground %s" % [lowest_own, lowest_across, view.global_transform.basis.get_scale(), RoomGroundFrame.ground_node(view).transform.basis.get_scale()])
			view._catalogue = null
			view._overlay = null
			view.soil = {}
			print("  b %+.2f own %.2f across%s land %.2f foot %.2f cover%s" % [along, own, across_text, land_h, foot, cover])
		for sample: Dictionary in samples:
			if not (sample["sides"] as Array).has(side):
				continue
			var q: Vector2 = sample["q"]
			if bool(sample["skip"]):
				print("    s (%.2f, %.2f) cut %d skip" % [q.x, q.y, sample["cut"]])
				continue
			print("    s (%.2f, %.2f) cut %d top %.2f across %.2f" % [q.x, q.y, sample["cut"], SoilSkirt.world_y(ctx, q, float(sample["top"])), float(sample["across"])])
