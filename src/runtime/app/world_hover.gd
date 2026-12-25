class_name WorldHover
extends RefCounted

const SHADER := preload("res://src/runtime/world/shaders/hover_rim.gdshader")
const CURSOR_OFFSET := Vector2(16.0, -28.0)
const EDGE_MARGIN: float = 8.0
const REPICK_MSEC: int = 100

var material: ShaderMaterial = null
var pill := PanelContainer.new()
var label := Label.new()
var _mounted: bool = false
var _signature: String = ""
var _meshes: Array[MeshInstance3D] = []
var _saved: Array = []
var _hover_marks: BodyMarks = null
var _cursor_active: bool = false
var zone: String = ""
var picks: int = 0
var _kept: bool = false
var _picked_msec: int = 0
var _picked_point := Vector2.ZERO
var _picked_rect := Rect2()
var _picked_camera: int = 0
var _picked_view := Transform3D.IDENTITY
var _picked_lens := Projection.IDENTITY
var _picked_room: String = ""
var _picked_under_card: bool = false

static func warm_drawn() -> Array[Dictionary]:
	return [{"material": rim(), "on": [ShaderWarmup.ON_FIGURES, ShaderWarmup.ON_KITS]}]

static func rim() -> ShaderMaterial:
	return MaterialLibrary.shaded_with(SHADER, {"rim_color": Color.WHITE})

func _init() -> void:
	HeldNodes.own(self)
	material = rim()
	pill.name = "WorldHoverPill"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.top_level = true
	pill.visible = false
	label.name = "WorldHoverText"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", HudStyle.TINY_SIZE)
	pill.add_child(label)

func attach(hud: Hud) -> void:
	if _mounted or hud == null:
		return
	_mounted = true
	pill.add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_dense", HudStyle.ROUND, 8.0, 2.0))
	label.add_theme_color_override("font_color", HudStyle.ink(hud.info if hud.info != null else null, &"text"))
	hud.top.add_child(pill)
	HudStyle.on_theme(pill, func() -> void:
		pill.add_theme_stylebox_override("panel", HudStyle.soft_panel(&"surface_dense", HudStyle.ROUND, 8.0, 2.0))
		label.add_theme_color_override("font_color", HudStyle.ink(pill, &"text")))

static func _hover_card_visible(hud: Hud) -> bool:
	if hud == null or hud.popup_layer == null:
		return false
	for child: Node in hud.popup_layer.get_children():
		if child is HoverCard and (child as HoverCard).card.visible:
			return true
	return false

func update(ports: Contexts, commands: CommandRunner, thing_card: ThingCard, ground_loot: GroundLoot, room_context: PopupMenu, looking: bool) -> void:
	if ports == null or ports.ui == null or ports.ui.hud == null or commands == null:
		clear()
		return
	var hud: Hud = ports.ui.hud
	attach(hud)
	var viewport: Viewport = ports.ui.viewport()
	if viewport == null or looking or hud.map_large:
		clear()
		return
	if ports.ui.pickers_open() or ports.ui.profile_open():
		clear()
		return
	if DialogStack.top(viewport.get_tree()) != null or CommandRunner.over_gui(viewport):
		clear()
		return
	if (room_context != null and room_context.visible) or hud.menu.any_popup_open():
		clear()
		return
	var pos: Vector2 = viewport.get_mouse_position()
	if not viewport.get_visible_rect().has_point(pos):
		clear()
		return
	var camera: Camera3D = viewport.get_camera_3d()
	var camera_id: int = 0
	var view := Transform3D.IDENTITY
	var lens := Projection.IDENTITY
	if camera != null:
		camera_id = camera.get_instance_id()
		view = camera.get_camera_transform()
		lens = camera.get_camera_projection()
	var rect: Rect2 = viewport.get_visible_rect()
	var room: String = ""
	if ports.body_view != null:
		room = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
	var under_card: bool = _hover_card_visible(hud)
	var now: int = Time.get_ticks_msec()
	if _kept and now - _picked_msec < REPICK_MSEC and pos == _picked_point and rect == _picked_rect and camera_id == _picked_camera \
			and view.is_equal_approx(_picked_view) and lens == _picked_lens and room == _picked_room and under_card == _picked_under_card:
		return
	pick(ports, commands, thing_card, ground_loot, hud, viewport, pos)
	_kept = true
	_picked_msec = now
	_picked_point = pos
	_picked_rect = rect
	_picked_camera = camera_id
	_picked_view = view
	_picked_lens = lens
	_picked_room = room
	_picked_under_card = under_card

func pick(ports: Contexts, commands: CommandRunner, thing_card: ThingCard, ground_loot: GroundLoot, hud: Hud, viewport: Viewport, pos: Vector2) -> void:
	picks += 1
	var context: Dictionary = {"point": pos}
	var kind: String = commands.object_at(pos, false, context)
	if kind not in ["mob", "player", "door", "item"]:
		clear()
		zone = commands.zone_at(pos, false) if kind.is_empty() else ""
		return
	zone = ""
	var colour: Color = color_for(ports, hud, kind, context)
	var text: String = describe(ports, hud, thing_card, kind, context)
	var sig: String = signature_of(kind, context)
	var marks: BodyMarks = collect_marks(ports, kind, context)
	var empty_meshes: Array[MeshInstance3D] = []
	var targets: Array[MeshInstance3D] = empty_meshes if marks != null else collect_meshes(ports, thing_card, ground_loot, kind, context, pos)
	if marks == null and targets.is_empty() and text.is_empty():
		clear()
		return
	if sig != _signature:
		restore_meshes()
		_signature = sig
		material.set_shader_parameter("rim_color", colour)
		if marks != null:
			_hover_marks = marks
			marks.set_hover(material)
		else:
			apply_meshes(targets)
	else:
		material.set_shader_parameter("rim_color", colour)
	_set_hand_cursor(true)
	if not text.is_empty() and not _hover_card_visible(hud):
		label.text = text
		pill.reset_size()
		var bounds: Rect2 = viewport.get_visible_rect()
		var extent: Vector2 = pill.get_combined_minimum_size()
		var corner := Vector2(
			clampf(pos.x + CURSOR_OFFSET.x, bounds.position.x + EDGE_MARGIN, maxf(bounds.position.x + EDGE_MARGIN, bounds.end.x - EDGE_MARGIN - extent.x)),
			clampf(pos.y + CURSOR_OFFSET.y, bounds.position.y + EDGE_MARGIN, maxf(bounds.position.y + EDGE_MARGIN, bounds.end.y - EDGE_MARGIN - extent.y)))
		pill.position = corner
		pill.size = extent
		pill.visible = true
	else:
		pill.visible = false

func highlight_meshes(nodes: Array[MeshInstance3D], colour: Color, text: String = "", point: Vector2 = Vector2.ZERO) -> void:
	restore_meshes()
	_kept = false
	_signature = "custom"
	material.set_shader_parameter("rim_color", colour)
	apply_meshes(nodes)
	if not text.is_empty():
		label.text = text
		pill.position = point + CURSOR_OFFSET
		pill.visible = true
	else:
		pill.visible = false

func clear() -> void:
	_kept = false
	zone = ""
	restore_meshes()
	_signature = ""
	pill.visible = false
	_set_hand_cursor(false)

func _set_hand_cursor(on: bool) -> void:
	if _cursor_active == on:
		return
	_cursor_active = on
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.cursor_set_shape(DisplayServer.CURSOR_POINTING_HAND if on else DisplayServer.CURSOR_ARROW)

func apply_meshes(nodes: Array[MeshInstance3D]) -> void:
	for mesh: MeshInstance3D in nodes:
		if not is_instance_valid(mesh):
			continue
		if mesh.material_overlay == material:
			continue
		_meshes.append(mesh)
		_saved.append(mesh.material_overlay)
		BodyMarks.set_prop_overlay(mesh, material)

func restore_meshes() -> void:
	if _hover_marks != null:
		_hover_marks.set_hover(null)
		_hover_marks = null
	for i: int in range(_meshes.size()):
		var mesh: MeshInstance3D = _meshes[i]
		if is_instance_valid(mesh):
			var raw_prior: Variant = _saved[i]
			var prior: Material = raw_prior if raw_prior is Material else null
			BodyMarks.set_prop_overlay(mesh, prior if is_instance_valid(prior) else null)
	_meshes.clear()
	_saved.clear()

static func collect_marks(ports: Contexts, kind: String, context: Dictionary) -> BodyMarks:
	if kind not in ["mob", "player"] or ports.session == null or ports.session.occupants == null:
		return null
	var view: EntityView = ports.session.occupants.view_of(TypedRead.int_of(context, "figure", -1))
	return view.marks if view != null and is_instance_valid(view) else null

static func signature_of(kind: String, context: Dictionary) -> String:
	match kind:
		"mob", "player":
			return kind + ":" + str(context.get("figure", -1))
		"door":
			return "door:" + str(context.get("dir", ""))
		"item":
			if context.has("thing"):
				return "thing:" + str(context["thing"])
			var row: Dictionary = TypedRead.dict(context, "loot")
			return "loot:" + str(row.get("target", context.get("item", "")))
	return ""

static func color_for(ports: Contexts, hud: Hud, kind: String, context: Dictionary) -> Color:
	var owner_control: Control = hud.info if hud != null else null
	match kind:
		"mob":
			var id: int = TypedRead.int_of(context, "figure", -1)
			var mob: Dictionary = ports.session.room_chars.occupants.get(id, {}) if ports.session != null and ports.session.room_chars != null else {}
			if RoomChars.fights_you(mob) or RoomChars.in_combat(mob) or TypedRead.text(mob, "type") == RoomChars.TYPE_ENEMY or TypedRead.flag(mob, "other_side", false):
				return HudStyle.ink(owner_control, &"danger")
			if not TypedRead.text(mob, "role").is_empty():
				return HudStyle.ink(owner_control, &"accent")
			return HudStyle.ink(owner_control, &"warning")
		"player":
			return HudStyle.ink(owner_control, &"accent")
		"door":
			return HudStyle.ink(owner_control, &"focus")
		"item":
			return HudStyle.ink(owner_control, &"title")
	return HudStyle.ink(owner_control, &"focus")

static func collect_meshes(ports: Contexts, thing_card: ThingCard, ground_loot: GroundLoot, kind: String, context: Dictionary, point: Vector2) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	match kind:
		"door":
			var dir: String = TypedRead.text(context, "dir")
			var room: String = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
			var map_win: MapWindow = ports.map.window() if ports.map != null else null
			var room_view: MapRoomView = map_win.view_of(room) if map_win != null and not room.is_empty() else null
			if room_view != null:
				for leaf: MeshInstance3D in WayLid.door_leaves(room_view, dir):
					out.append(leaf)
				for frame_mesh: MeshInstance3D in WayObject.meshes_at(room_view, dir):
					out.append(frame_mesh)
		"item":
			if context.has("thing") and thing_card != null and thing_card.containers != null:
				var cview: Node = thing_card.containers
				if cview.has_method("node_of"):
					var node_var: Variant = cview.call("node_of", TypedRead.int_of(context, "thing", -1))
					if node_var is Node:
						var node: Node = node_var
						append_meshes(node, out)
			elif ground_loot != null:
				var loot: Dictionary = ground_loot.loot_at(point)
				var raw_icon: Variant = loot.get("icon")
				if raw_icon is Node:
					var icon_node: Node = raw_icon
					append_meshes(icon_node, out)
	return out

static func append_meshes(root: Node, into: Array[MeshInstance3D]) -> void:
	if root == null or not is_instance_valid(root):
		return
	if root is MeshInstance3D:
		into.append(root)
	for found: Node in root.find_children("*", "MeshInstance3D", true, false):
		if found is MeshInstance3D:
			into.append(found)

static func describe(ports: Contexts, hud: Hud, thing_card: ThingCard, kind: String, context: Dictionary) -> String:
	match kind:
		"mob", "player":
			var id: int = TypedRead.int_of(context, "figure", -1)
			var who: Dictionary = ports.session.room_chars.occupants.get(id, {}) if ports.session != null and ports.session.room_chars != null else {}
			var title: String = RoomChars.bare_name(who)
			if title.is_empty():
				title = TypedRead.text(context, kind)
			return "%s · L select · 2×L target · R examine" % title if not title.is_empty() else ""
		"door":
			var dir: String = TypedRead.text(context, "dir")
			var door_word: String = TypedRead.text(context, "door", DoorRow.ANY_DOOR)
			var state: String = "closed"
			if hud != null and hud.doors != null:
				for one: Dictionary in hud.doors.doors():
					if TypedRead.text(one, "dir") == dir:
						state = hud.doors.state_of(one)
						break
			return "%s (%s · %s) · 2×L toggle · R menu" % [door_word, dir, state]
		"item":
			var named: String = TypedRead.text(context, "item")
			if context.has("loot"):
				var row: Dictionary = TypedRead.dict(context, "loot")
				if not TypedRead.text(row, "name").is_empty():
					named = TypedRead.text(row, "name")
				elif named.is_empty():
					named = "On the ground"
			elif context.has("thing") and thing_card != null and thing_card.containers != null and thing_card.containers.contents != null:
				var idx: int = TypedRead.int_of(context, "thing", -1)
				var raw_obj: Variant = thing_card.containers.contents.call("object_at", idx)
				var obj: Dictionary = TypedRead.dict_of(raw_obj)
				var raw_name: String = GroundItems.shown_name(obj)
				if not raw_name.is_empty():
					named = raw_name
			return "%s · L card · 2×L take · R examine" % named if not named.is_empty() else ""
	return ""
