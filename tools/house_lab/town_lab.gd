extends Node3D


const Draw = preload("res://tools/lib/house_lab_draw.gd")
const Looks = preload("res://tools/lib/house_lab_looks.gd")
const HeadlessWorld = preload("res://tools/lib/headless_world.gd")
const FAR_FACTOR: float = 0.35
const DETAILS: Array[String] = ["auto", "near", "far"]
const SWAP_MARGIN: float = 8.0
const LEGEND: String = "LMB orbit   RMB/MMB pan   wheel zoom   Tab/Shift+Tab next/previous house   F frame house   T frame town\n" \
	+ "R roofs on/off   X section   C look debug/clean/a/b/c   Z far/near scale (outer houses only)   1 entrance  2 miniature  3 placeholder\n" \
	+ "M detail auto/near/far (far model past the dial's far distance)   H hide legend"

@export var dump_path: String = ""

var dump: Dictionary = {}
var houses: Dictionary = {}
var records: Dictionary = {}
var near: Dictionary = {}
var roles: Dictionary = {}
var keys: Array[String] = []
var selected: String = ""
var far_scale: bool = false
var detail: String = "auto"
var far_from: float = 96.0
var boxes: Dictionary = {}
var drawn_far: Dictionary = {}
var roof_off: bool = false
var section: bool = false
var look: String = "debug"
var target: Vector3 = Vector3.ZERO
var bearing: float = 200.0
var pitch: float = 0.5
var distance: float = 120.0
var camera: Camera3D
var legend: Label
var list: ItemList
var status: Label
var world: Node3D


func _ready() -> void:
	var path: String = Draw.ensure_dump(dump_path if not dump_path.is_empty() else HeadlessWorld.argument("town-dump"))
	dump = Draw.load_dump(path)
	if dump.is_empty():
		return
	world = Node3D.new()
	world.name = "World"
	add_child(world)
	_light()
	Draw.build_ground(world, dump)
	houses = Draw.house_nodes(world, dump, _options())
	far_from = float(dump["far_from"])
	for entry: Variant in dump["houses"] as Array:
		var h: Dictionary = entry as Dictionary
		var key: String = str(h["key"])
		keys.append(key)
		records[key] = h
		near[key] = (houses[key] as Node3D).transform
		roles[key] = str(h["role"])
		boxes[key] = Draw.silhouette(h)
		drawn_far[key] = false
	camera = Camera3D.new()
	camera.far = 3000.0
	camera.fov = 45.0
	add_child(camera)
	camera.current = true
	_interface()
	frame_town()


func _options() -> Dictionary:
	return {"look": look, "roof_off": roof_off, "section": section}


func _house_options(key: String) -> Dictionary:
	var opts: Dictionary = _options()
	opts["far"] = drawn_far[key]
	return opts


func wants_far(key: String) -> bool:
	if detail != "auto":
		return detail == "far"
	var box: AABB = world_box(key)
	var at: Vector3 = camera.position.clamp(box.position, box.end)
	var away: float = camera.position.distance_to(at)
	return away >= far_from - (SWAP_MARGIN if bool(drawn_far[key]) else 0.0)


func update_detail() -> void:
	for key: String in keys:
		var want: bool = wants_far(key)
		if want == bool(drawn_far[key]):
			continue
		drawn_far[key] = want
		Draw.draw_role(houses[key] as Node3D, records[key] as Dictionary, str(roles[key]), _house_options(key))


func set_detail(value: String) -> void:
	detail = value
	update_detail()
	_refresh_list()


func _light() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-42.0), deg_to_rad(-38.0), 0.0)
	sun.light_energy = 1.35
	sun.light_color = Color("fff4e2")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 600.0
	add_child(sun)
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	var sky_res := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("5882b8")
	sky_mat.sky_horizon_color = Color("c8d8e6")
	sky_mat.ground_bottom_color = Color("464e3e")
	sky_mat.ground_horizon_color = Color("8c9484")
	sky_res.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky_res
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	sky.environment = env
	add_child(sky)


func _interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	legend = Label.new()
	legend.text = LEGEND
	legend.position = Vector2(8.0, 8.0)
	legend.add_theme_color_override("font_color", Color.WHITE)
	legend.add_theme_color_override("font_outline_color", Color.BLACK)
	legend.add_theme_constant_override("outline_size", 6)
	layer.add_child(legend)
	status = Label.new()
	status.position = Vector2(8.0, 70.0)
	status.add_theme_color_override("font_color", Color("ffe000"))
	status.add_theme_color_override("font_outline_color", Color.BLACK)
	status.add_theme_constant_override("outline_size", 6)
	layer.add_child(status)
	list = ItemList.new()
	list.position = Vector2(8.0, 110.0)
	list.custom_minimum_size = Vector2(230.0, 360.0)
	list.size = Vector2(230.0, 360.0)
	list.item_selected.connect(_on_list)
	layer.add_child(list)
	_refresh_list()


func _refresh_list() -> void:
	list.clear()
	for key: String in keys:
		var h: Dictionary = records[key] as Dictionary
		var tag: String = " (outer)" if bool(h["outer"]) else ""
		list.add_item("%s  %s%s" % [key, str(roles[key]), tag])
	var at: int = keys.find(selected)
	if at >= 0:
		list.select(at)
	status.text = "house %s   roofs %s   section %s   %s   scale %s   detail %s" % [selected if not selected.is_empty() else "-",
			"off" if roof_off else "on", "on" if section else "off", look, "far" if far_scale else "near", detail]


func _on_list(index: int) -> void:
	select_house(keys[index])


func world_box(key: String) -> AABB:
	var node: Node3D = houses[key]
	return node.transform * (boxes[key] as AABB)


func select_house(key: String) -> void:
	selected = key
	_refresh_list()
	var box: AABB = world_box(key)
	target = box.get_center()
	distance = maxf(box.size.length() * 1.6, 20.0)
	_place_camera()


func frame_town() -> void:
	var box := AABB()
	var first: bool = true
	for key: String in keys:
		var b: AABB = world_box(key)
		box = b if first else box.merge(b)
		first = false
	target = box.get_center()
	distance = box.size.length() * 0.9
	pitch = 0.9
	_place_camera()


func _place_camera() -> void:
	if camera == null:
		return
	var flat := Vector3(sin(deg_to_rad(bearing)), 0.0, cos(deg_to_rad(bearing)))
	camera.position = target + flat * cos(pitch) * distance + Vector3.UP * sin(pitch) * distance
	camera.look_at(target, Vector3.UP)
	update_detail()


func redraw() -> void:
	for key: String in keys:
		Draw.draw_role(houses[key] as Node3D, records[key] as Dictionary, str(roles[key]), _house_options(key))
	_refresh_list()


func set_roof_off(value: bool) -> void:
	roof_off = value
	redraw()


func set_section(value: bool) -> void:
	section = value
	redraw()


func set_look(value: String) -> void:
	look = value
	redraw()


func set_role(key: String, role: String) -> void:
	roles[key] = role
	Draw.draw_role(houses[key] as Node3D, records[key] as Dictionary, role, _house_options(key))
	_refresh_list()


func set_far(value: bool) -> void:
	far_scale = value
	for key: String in keys:
		var h: Dictionary = records[key] as Dictionary
		if not bool(h["outer"]):
			continue
		var node: Node3D = houses[key]
		var stored: Transform3D = near[key]
		if not value:
			node.transform = stored
			continue
		node.transform = Draw.scaled(stored, Draw.door_foot(h), FAR_FACTOR)
	_refresh_list()


func _step(by: int) -> void:
	var at: int = keys.find(selected)
	select_house(keys[posmod(at + by, keys.size())])


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_LEFT:
			bearing -= motion.relative.x * 0.4
			pitch = clampf(pitch + motion.relative.y * 0.005, -1.4, 1.55)
		elif motion.button_mask & (MOUSE_BUTTON_MASK_RIGHT | MOUSE_BUTTON_MASK_MIDDLE):
			var side: Vector3 = camera.global_transform.basis.x
			var ahead: Vector3 = Vector3(side.z, 0.0, -side.x)
			target += (-side * motion.relative.x + ahead * motion.relative.y) * distance * 0.002
		_place_camera()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var button := event as InputEventMouseButton
		if button.button_index == MOUSE_BUTTON_WHEEL_UP:
			distance = maxf(distance * 0.9, 3.0)
		elif button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			distance = minf(distance * 1.1, 2500.0)
		_place_camera()
	elif event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		_key(event as InputEventKey)


func _key(event: InputEventKey) -> void:
	match event.keycode:
		KEY_R:
			set_roof_off(not roof_off)
		KEY_X:
			set_section(not section)
		KEY_C:
			set_look(Looks.next_look(look))
		KEY_Z:
			set_far(not far_scale)
		KEY_M:
			set_detail(DETAILS[(DETAILS.find(detail) + 1) % DETAILS.size()])
		KEY_TAB:
			_step(-1 if event.shift_pressed else 1)
		KEY_F:
			if not selected.is_empty():
				select_house(selected)
		KEY_T:
			frame_town()
		KEY_H:
			legend.visible = not legend.visible
		KEY_1, KEY_2, KEY_3:
			if not selected.is_empty():
				set_role(selected, Draw.ROLES[event.keycode - KEY_1])
