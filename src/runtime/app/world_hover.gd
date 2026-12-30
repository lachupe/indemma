class_name WorldHover
extends RefCounted

const SHADER := preload("res://src/runtime/world/shaders/hover_rim.gdshader")
const CURSOR_OFFSET := Vector2(16.0, -28.0)
const EDGE_MARGIN: float = 8.0

var material: ShaderMaterial = null
var pill := PanelContainer.new()
var label := Label.new()
var _mounted: bool = false
var _signature: String = ""
var outlines := ThingOutlines.new()
var _cursor_active: bool = false
var zone: String = ""
var picks: int = 0
var _resting := RestingPick.new()
var _picked_under_card: bool = false
var _picked_looking: bool = false

static func warm_drawn() -> Array[Dictionary]:
	return [{"material": rim(), "on": [ShaderWarmup.ON_FIGURES, ShaderWarmup.ON_KITS]}]

static func rim(colour: Color = Color.WHITE, strength: float = ThingOutlines.HOVER_STRENGTH) -> ShaderMaterial:
	return MaterialLibrary.shaded_with(SHADER, {"rim_color": colour, "rim_strength": strength})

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
	if viewport == null or hud.map_large:
		clear()
		return
	if ports.ui.pickers_open() or ports.ui.profile_open():
		clear()
		return
	if not looking and DialogStack.top(viewport.get_tree()) == null and light_row(ports, hud):
		return
	if DialogStack.top(viewport.get_tree()) != null or WorldPointer.covered(viewport):
		clear()
		return
	if (room_context != null and room_context.visible) or hud.menu.any_popup_open():
		clear()
		return
	var pos: Vector2 = viewport.get_visible_rect().get_center() if looking else viewport.get_mouse_position()
	if not viewport.get_visible_rect().has_point(pos):
		clear()
		return
	var room: String = ""
	if ports.body_view != null:
		room = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
	var under_card: bool = _hover_card_visible(hud)
	if under_card != _picked_under_card or looking != _picked_looking:
		_resting.drop()
	if _resting.stands(pos, viewport, room):
		return
	pick(ports, commands, thing_card, ground_loot, hud, viewport, pos, looking)
	_resting.keep()
	_picked_under_card = under_card
	_picked_looking = looking

func light_row(ports: Contexts, hud: Hud) -> bool:
	var id: int = hud.info.hovered_person()
	if id < 0:
		return false
	var context: Dictionary = {"figure": id}
	var view: EntityView = figure_of(ports, "mob", context)
	if view == null:
		return false
	_signature = "row:%d" % id
	var person := ThingOutlines.Thing.new()
	person.figure = view
	person.colour = color_for(ports, hud, "mob", context)
	_show(person, true)
	_resting.drop()
	zone = ""
	_set_hand_cursor(false)
	pill.visible = false
	return true

func _show(thing: ThingOutlines.Thing, named: bool) -> void:
	if thing != null:
		material = rim(thing.colour)
	outlines.hover(thing, named)

func pick(ports: Contexts, commands: CommandRunner, thing_card: ThingCard, ground_loot: GroundLoot, hud: Hud, viewport: Viewport, pos: Vector2, looking: bool) -> void:
	picks += 1
	var context: Dictionary = {"point": pos}
	var kind: String = commands.object_at(pos, looking, context)
	if kind not in ["mob", "player", "door", "item"]:
		clear()
		zone = commands.zone_at(pos, looking) if kind.is_empty() else ""
		return
	zone = ""
	var colour: Color = color_for(ports, hud, kind, context)
	var text: String = describe(ports, hud, thing_card, kind, context)
	var thing: ThingOutlines.Thing = hovered_thing(ports, thing_card, ground_loot, kind, context, pos, colour)
	if thing.figure == null and thing.meshes.is_empty() and text.is_empty():
		clear()
		return
	_signature = signature_of(kind, context)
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
	_show(thing, pill.visible or _hover_card_visible(hud))

func highlight_meshes(nodes: Array[MeshInstance3D], colour: Color, text: String = "", point: Vector2 = Vector2.ZERO) -> void:
	_resting.drop()
	_signature = "custom"
	var thing := ThingOutlines.Thing.new()
	thing.meshes = nodes
	thing.colour = colour
	_show(thing, not text.is_empty())
	if not text.is_empty():
		label.text = text
		pill.position = point + CURSOR_OFFSET
		pill.visible = true
	else:
		pill.visible = false

func clear() -> void:
	_resting.drop()
	zone = ""
	_show(null, false)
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

static func figure_of(ports: Contexts, kind: String, context: Dictionary) -> EntityView:
	if kind not in ["mob", "player"] or ports.session == null or ports.session.occupants == null:
		return null
	var view: EntityView = ports.session.occupants.view_of(TypedRead.int_of(context, "figure", -1))
	return view if view != null and is_instance_valid(view) else null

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

static func door_meshes(ports: Contexts, direction: String) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	var room: String = ports.body_view.body_room if not ports.body_view.body_room.is_empty() else ports.body_view.current
	var map_win: MapWindow = ports.map.window() if ports.map != null else null
	var room_view: MapRoomView = map_win.view_of(room) if map_win != null and not room.is_empty() else null
	if room_view != null:
		out.append_array(WayLid.door_parts(room_view, direction))
	return out

static func hovered_thing(ports: Contexts, thing_card: ThingCard, ground_loot: GroundLoot, kind: String, context: Dictionary, point: Vector2, colour: Color) -> ThingOutlines.Thing:
	var thing := ThingOutlines.Thing.new()
	thing.colour = colour
	match kind:
		"mob", "player":
			thing.figure = figure_of(ports, kind, context)
		"door":
			thing.meshes = door_meshes(ports, TypedRead.text(context, "dir"))
		"item":
			var containers: ThingCard.ContainerViewScript = thing_card.containers if thing_card != null else null
			if context.has("thing") and containers != null:
				return ThingOutlines.thing_of(containers.drawn_thing(TypedRead.int_of(context, "thing", -1)), colour)
			if context.has("fallen") and containers != null:
				return ThingOutlines.thing_of(containers.fallen_at(point), colour)
			if ground_loot != null and ground_loot.view != null:
				var loot: Dictionary = ground_loot.loot_at(point)
				if loot.is_empty():
					return thing
				var herb: bool = TypedRead.text(loot, "marker") == "herbs" or TypedRead.flag(TypedRead.dict(loot, "row"), "herb")
				append_meshes(ground_loot.view.herbs if herb else ground_loot.view.pile, thing.meshes)
				var icon: Variant = loot.get("icon")
				if icon is Node:
					thing.words.append((icon as Node).get_node("Name"))
	return thing

static func append_meshes(root: Node, into: Array[MeshInstance3D]) -> void:
	if root == null or not is_instance_valid(root) or root.is_queued_for_deletion():
		return
	if root is MeshInstance3D:
		into.append(root)
	for child: Node in root.get_children():
		append_meshes(child, into)

static func describe(ports: Contexts, hud: Hud, thing_card: ThingCard, kind: String, context: Dictionary) -> String:
	match kind:
		"mob", "player":
			var id: int = TypedRead.int_of(context, "figure", -1)
			var who: Dictionary = ports.session.room_chars.occupants.get(id, {}) if ports.session != null and ports.session.room_chars != null else {}
			var title: String = RoomChars.bare_name(who)
			if title.is_empty():
				title = TypedRead.text(context, kind)
			return "%s · L examine · R target · 2×L label" % title if not title.is_empty() else ""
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
			var note: String = ""
			if context.has("fallen"):
				return "%s · L examine · R examine" % TypedRead.text(context, "fallen")
			if context.has("loot"):
				var row: Dictionary = TypedRead.dict(context, "loot")
				if not TypedRead.text(row, "name").is_empty():
					named = TypedRead.text(row, "name")
				elif named.is_empty():
					named = "On the ground"
				note = ItemNotes.note_for(named)
			elif context.has("thing") and thing_card != null and thing_card.containers != null and thing_card.containers.contents != null:
				var idx: int = TypedRead.int_of(context, "thing", -1)
				var raw_obj: Variant = thing_card.containers.contents.call("object_at", idx)
				var obj: Dictionary = TypedRead.dict_of(raw_obj)
				var raw_name: String = GroundItems.shown_name(obj)
				if not raw_name.is_empty():
					named = raw_name
				note = ItemNotes.note_for_object(obj)
			else:
				note = ItemNotes.note_for(named)
			if named.is_empty():
				return ""
			var head: String = "%s (%s)" % [named, note] if not note.is_empty() else named
			return "%s · L card · 2×L take · R examine" % head
	return ""
