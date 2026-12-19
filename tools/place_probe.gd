extends "res://tools/lib/tool_base.gd"

# What stands at a few rooms against the ground under it (the placement work, 2026-10-18): for each room asked, every mesh
# of its room view, of the portal roots and of the roofs within RADIUS of its middle, with its lowest point and the ground
# (GroundHeight.at()) under its box: floating (its lowest point over the highest ground under it) and sunk (its top under it).
#
#   ./run.sh --headless --script tools/place_probe.gd -- --map=/path/to/adra.xml --rooms=7623,8344 [--all]

const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
var RADIUS: float = 12.0

var app: MapExplorer

func _initialize() -> void: call_deferred("run")

func run() -> void:
	var map_path: String = HeadlessWorld.require()
	var rooms: PackedStringArray = []
	var every: bool = false
	rooms = HeadlessWorld.list("rooms", rooms)
	RADIUS = float(HeadlessWorld.argument("radius", str(RADIUS)))
	every = every or HeadlessWorld.flag("all")
	app = HeadlessWorld.open_world(self, "place_probe")
	if app == null:
		return
	app.auto_load = false
	app.persist_settings = false
	root.add_child(app)
	current_scene = app
	app.initial_reference = "local:" + rooms[0]
	app.startup_watch.begin_load(map_path, HeadlessWorld.OVERLAY)
	await await_until(func() -> bool: return not app.loading, 240.0)
	for room: String in rooms:
		app.navigator.request_room(room, true)
		await await_frames_until(func() -> bool: return app.window.drawn_whole())
		for frame: int in range(20):
			await process_frame
		report(room, every)
	end_test(0)

func report(room: String, every: bool) -> void:
	var window: MapWindow = app.window
	var layout: MapLayout = app.catalogue.layout
	var middle: Vector3 = RectIndex.room_transform(layout, room, window.active_frame, window.origin).origin
	print("== %s %s middle %s floor %.2f at() %.2f" % [room, app.catalogue.rooms[room].get("name", ""), middle,
		layout.ground.room_floor(room), layout.ground.at_local(Vector2(middle.x, middle.z), window.origin)])
	for near: String in window.views:
		var v: MapRoomView = window.views[near]
		if v == null or not is_instance_valid(v):
			continue
		var c: Vector3 = v.global_position
		if Vector2(c.x - middle.x, c.z - middle.z).length() <= RADIUS:
			var cell: Vector3i = layout.cell_of(near)
			print("  view %s %s surfaced %s holds %s owns %s built %s fixed %s indoor %s y %.2f" % [near, v.terrain, v.surfaced, layout.ground.land_holds(near),
				layout.ground.owns(Vector2i(cell.x, cell.y)), GroundHeight.built_floor(layout, near), layout.ground.is_fixed(near), v.indoor, c.y])
	for near: String in window.views:
		var v: MapRoomView = window.views[near]
		if v == null or not is_instance_valid(v) or Vector2(v.global_position.x - middle.x, v.global_position.z - middle.z).length() > RADIUS:
			continue
		var props: Node = v.get_node_or_null("Props")
		if props == null:
			continue
		for holder: Node in props.get_children():
			if holder is Node3D:
				var h: Node3D = holder
				var g: Vector3 = h.global_position
				var placed: Transform3D = RectIndex.room_transform(layout, near)
				var w: Vector3 = placed * Vector3(h.position.x, 0.0, h.position.z)
				print("    world %s at %.2f placed.y %.2f origin %s view.basis %s placed.basis %s" % [w, layout.ground.at(w.x, w.z), placed.origin.y, window.origin, v.transform.basis, placed.basis])
				print("  prop %s/%s local %s in_room %.2f global %s at() %.2f parent %s" % [near, h.name, h.position, DrawnGround.in_room(v, h.position), g,
					layout.ground.at_local(Vector2(g.x, g.z), window.origin), props.get("position")])
	var own: MapRoomView = window.views.get(room) as MapRoomView
	if own != null and own.get_node_or_null("Props") != null:
		for holder: Node in own.get_node("Props").get_children():
			if str(holder.name).begins_with("mural") or holder.has_meta("fresco"):
				var h: Node3D = holder
				print("  art %s local %s yaw %.1f metas %s" % [h.name, h.position, rad_to_deg(h.rotation.y), h.get_meta_list()])
		for side: int in range(4):
			print("  side %d stretches %s" % [side, PropWallArt.wall_stretches(own, side).map(func(d: Dictionary) -> String: return "%s face %.2f" % [d["kind"], d["face"]])])
	if own != null:
		var borders: Array[Node] = own.find_children("*", "MeshInstance3D", true, false).filter(func(n: Node) -> bool: return BarrierFacts.of(n) != null)
		var worst: float = 0.0
		for n: Node in borders:
			var m: MeshInstance3D = n
			var g: Vector3 = m.global_position
			worst = maxf(worst, absf(g.y - float((m.get_meta(Placement.META) as Dictionary).get("lift", 0.0)) - layout.ground.at_local(Vector2(g.x, g.z), window.origin)))
		print("  border pieces %d, worst off at() %.3f" % [borders.size(), worst])
	# The models at the ways into spaces near the room (LocalSpaceRoot's icon): where the root and the icon stand off the room's middle, which
	# way the icon's door faces (-Z), and what ModelFooting and CaveMouth noted on it (mouth_front, inset, footing, entrance_look, mouth_value).
	for node: Node in window.find_children("Space_*", "", true, false):
		var space_root: LocalSpaceRoot = node as LocalSpaceRoot
		if space_root == null or space_root.icon == null:
			continue
		var at: Vector3 = space_root.icon.global_position
		if Vector2(at.x - middle.x, at.z - middle.z).length() > RADIUS:
			continue
		var metas: Dictionary = {}
		for key: StringName in space_root.icon.get_meta_list():
			metas[key] = space_root.icon.get_meta(key)
		print("  space %s root off %s icon off %s door faces %s icon local %s metas %s" % [space_root.space, space_root.global_position - middle, at - middle,
			-space_root.icon.global_transform.basis.z.normalized(), space_root.icon.position, metas])
	var tops: Array[Node] = []
	tops.append_array(window.get_children())
	var lines: Array[String] = []
	for top: Node in tops:
		for node: Node in top.find_children("*", "MeshInstance3D", true, false):
			var mesh: MeshInstance3D = node
			if mesh.mesh == null or not mesh.is_visible_in_tree():
				continue
			var box: AABB = mesh.global_transform * mesh.mesh.get_aabb()
			var centre: Vector3 = box.get_center()
			if Vector2(centre.x - middle.x, centre.z - middle.z).length() > RADIUS:
				continue
			var low: float = INF
			var high: float = -INF
			for i: int in range(3):
				for j: int in range(3):
					var h: float = layout.ground.at_local(Vector2(lerpf(box.position.x, box.end.x, i / 2.0), lerpf(box.position.z, box.end.z, j / 2.0)), window.origin)
					low = minf(low, h)
					high = maxf(high, h)
			var air: float = box.position.y - high
			var sunk: float = low - box.end.y
			var path: String = str(window.get_path_to(mesh))
			if every or air > 0.3 or sunk > 0.0:
				lines.append("  %s base %.2f top %.2f ground %.2f..%.2f air %.2f%s size %s off %s" % [path.right(110), box.position.y, box.end.y, low, high, air,
					" SUNK %.2f" % sunk if sunk > 0.0 else "", box.size, Vector2(centre.x - middle.x, centre.z - middle.z)])
	lines.sort()
	for line: String in lines.slice(0, int(HeadlessWorld.argument("lines", "120"))):
		print(line)
	print("  (%d lines)" % lines.size())
