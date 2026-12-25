extends "res://tools/see_through_probe.gd"

const STATES: Array[String] = ["all", "no_land", "no_floor"]

func measure_room() -> void:
	if HeadlessWorld.flag("counts"):
		await settle(2.0)
		var terrain: Node = app.world_terrain
		print("FC counts room=%s held_drawn=%s cuts_floors=%d stats=%s" % [room, terrain.held_floors_drawn(), terrain.cuts_of(&"floors").size(), str(terrain.stats)])
		return
	_out = HeadlessWorld.argument("shot", "")
	if _out.is_empty():
		print("FC no --shot=DIR")
		return
	_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if _env == null:
		make_tools()
	if not _calibrated:
		_calibrated = true
		await calibration()
	var dir: String = "%s/%s" % [_out, room]
	DirAccess.make_dir_recursive_absolute(dir)
	set_canvas(false)
	await settle(2.0)
	collect()
	report_owner()
	for kind: String in ["sky", "horizon"]:
		hide_class(kind, true)
	_play_size = (app.rig.camera as Camera3D).size
	var meta: Array = []
	var pitches: Array = HeadlessWorld.argument("pitches", "80").split(",", false)
	var yaws: Array = HeadlessWorld.argument("yaws", "0,90").split(",", false)
	for pitch: String in pitches:
		for yaw: String in yaws:
			var pose := {"mode": "orbit", "zoom": float(HeadlessWorld.argument("zoom", "0.5")), "pitch": float(pitch), "yaw": float(yaw)}
			await place_pose(pose)
			for state: String in STATES:
				hide_class("land", state == "no_land")
				hide_class("room_ground", state == "no_floor")
				var name: String = "p%s_y%s_%s" % [pitch, yaw, state]
				var info: Dictionary = await capture_pose(dir, name)
				info["pose"] = pose
				info["state"] = state
				meta.append(info)
			hide_class("land", false)
			hide_class("room_ground", false)
	for kind: String in ["sky", "horizon"]:
		hide_class(kind, false)
	set_canvas(true)
	var origin: Vector3i = app.window.origin
	var document: Dictionary = {"room": room, "poses": meta, "origin": [origin.x, origin.y], "bake": BakeFolder.folder(),
		"cell": app.catalogue.layout.cell_of(room), "rect": var_to_str(app.catalogue.layout.rect_of(room))}
	var file := FileAccess.open("%s/meta.json" % dir, FileAccess.WRITE)
	file.store_string(JSON.stringify(document))
	file.close()
	print("FC floor_layers room=%s captures=%d dir=%s" % [room, meta.size(), dir])

func report_owner() -> void:
	var layout: MapLayout = app.catalogue.layout
	var terrain: Node = app.world_terrain
	var base: GroundRaster.Base = terrain.takeup.base
	var cell: Vector3i = layout.cell_of(room)
	var per: int = GroundRaster.MASK_TEXELS
	var stride: int = base.width * per
	var marks: Array[int] = []
	for b: int in range(per):
		for a: int in range(per):
			var i: int = (cell.x - base.west) * per + a
			var j: int = (base.north - cell.y) * per + b
			marks.append(base.mask[j * stride + i] if i >= 0 and j >= 0 and j * stride + i < base.mask.size() else -1)
	var owned: int = -1
	if terrain.owned_image != null:
		var image: Image = terrain.owned_image
		var col: int = cell.x - terrain.surface.west
		var row: int = terrain.surface.north - cell.y
		if col >= 0 and row >= 0 and col < image.get_width() and row < image.get_height():
			owned = int(image.get_data()[row * image.get_width() + col])
	var held: Dictionary[String, bool] = terrain.held_rooms()
	print("FC owner room=%s cell=%s layout_owns=%s owned_byte=%d mask=%s held=%s land_draws=%s floor_drawn=%s rect=%s cuts_floors=%s stats=%s" % [room,
		str(cell), str(layout.ground.owns(Vector2i(cell.x, cell.y))), owned, str(marks), str(held.has(room)), str(layout.ground.land_draws(room)),
		str(app.window.floor_drawn(room)), str(layout.rect_of(room)), str(terrain.cuts_of(&"floors")), str(terrain.stats)])
