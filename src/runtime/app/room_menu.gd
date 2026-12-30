class_name RoomMenu
extends RefCounted

# The explorer's (src/runtime/app/map_explorer.gd) room menu: the room under the pointer, on the map, through the eyes or
# on the minimap, its name and Go to this room, the context providers' items, the minimap's
# own View and Map sections (FEAT.59), and where each item chosen goes. Moved out of the explorer as it was (docs/current/architecture.md, "Split files").
# The room it was opened for is its own (room_id); the popup is the explorer's node in the tree, which the tests read
# (`room_context`), handed in. It reads the explorer through its ports (ARCH.17), never the explorer itself.

## The explorer's ports (Contexts): the map, the body's view and eyes, the figures, the HUD and the context providers.
var ports: Contexts
## The room menu itself, the explorer's node (MapExplorer.room_context).
var popup: PopupMenu
## The room the menu was opened for, "" for none.
var room_id: String = ""
## The peers it calls, set by the explorer as it makes them (ExplorerRoot.wire_controllers()).
var commands: CommandRunner
var walker: Walker
var navigator: Navigator
var camera_controller: CameraController
var land_zones: ZoneController
var open_details: Callable
var search: LineEdit
var _place_actions: Dictionary[int, Dictionary] = {}

func _init(explorer_ports: Contexts, menu: PopupMenu) -> void:
	ports = explorer_ports
	popup = menu

## The menu put away and its room forgotten (a map loading).
func close() -> void:
	popup.hide()
	room_id = ""
	_place_actions.clear()

## The camera the world is seen through: the map's, or the character's eyes.
func eye() -> Camera3D:
	return ports.body.fps.camera if ports.body.first_person() else ports.body.rig.camera

## Whether the room menu was opened from the minimap rather than the map (go_to_context_room()).
var context_from_minimap: bool = false
## The registry's top-level path of the minimap's sections, and the room menu's ids from which they stand.
const MINIMAP: String = "Minimap"
const MINIMAP_IDS: int = 1000
const WALK_TO_ROOM: int = 1
const ROOM_DETAILS: int = 2
const COPY_ROOM_ID: int = 3
const LOOK_FOR_TRACKS: int = 4
const PLACE_CARD: int = 5
var _minimap_actions: Array = []
var _submenu_actions: Array = []
var _view_submenu: PopupMenu = null

## The figure under the pointer, or -1 (Room.Chars' id).
func figure_at(point: Vector2) -> int:
	if ports.session.occupants == null or ports.ui.hud == null:
		return -1
	var id: int = ports.session.occupants.figure_at(point, eye())
	return id if id >= 0 and ports.session.room_chars.occupants.has(id) else -1

func room_at_screen(point: Vector2) -> String:
	var catalogue: MapCatalogue = ports.map.catalogue()
	var window: MapWindow = ports.map.window()
	var current: String = ports.body_view.current
	if ports.map.loading() or catalogue == null or current.is_empty(): return ""
	# All visible rooms share the current logical level. Picking the floor plane
	# also covers distant MultiMesh cells without thousands of collision bodies.
	# Through the camera the world is seen through: the map's, or the character's eyes.
	var camera: Camera3D = eye()
	var origin: Vector3 = camera.project_ray_origin(point)
	var direction: Vector3 = camera.project_ray_normal(point)
	# The drawn ground the ray meets (ground_hit(), R.3 P1): the room it is that room's, where it is a room's.
	# The layout's pick at that point, not the ground's own room: the spaces drawn in the frame are asked first there (a
	# miniature gives the room drawn at the point, a portal's model its entrance room: local_spaces_smoke's tower), and a
	# deck over a river, the bridge's room sharing the river's cell, is told apart by preferring the ground's room.
	var drawn: Dictionary = ground_hit(origin, direction)
	if not drawn.is_empty():
		var at: Vector3 = drawn["point"]
		if window.is_inside_tree():
			at = window.global_transform.affine_inverse() * at
		var under: String = str(drawn.get("room", ""))
		var chosen: String = RectIndex.pick(catalogue.layout, window.active_frame, at, window.origin,
			under if not under.is_empty() else current)
		# Nothing drawn at the point the ground was met (a cell no room stands in): nothing is picked. The land's floor below
		# (ray_floor()) stands off the drawn ground and named the room beside it (117063 at zoom 400 picked 117178 across its
		# north edge on full5's land, local_spaces_smoke@full, 2026-10-20).
		return chosen if catalogue.mapped(chosen) else ""
	# Elsewhere -- the land, a room not built in detail -- the current room's floor first, then the land under the point
	# on the same storey (the world surface), until the ray settles on it, and the room the layout draws there.
	var hit: Vector3 = GroundHeight.floor_ray(catalogue.layout, window.active_frame, origin, direction, window.origin, current)
	if hit == Vector3.INF: return ""
	# The room drawn there, which the layout knows: the current room first where rooms share a cell.
	var picked: String = RectIndex.pick(catalogue.layout, window.active_frame, hit, window.origin, current)
	return picked if catalogue.mapped(picked) else ""

## How many times ground_hit() moves the ray's point onto the ground under it, and how near it must come.
const GROUND_STEPS: int = 8
const GROUND_SETTLED: float = 0.02

## Where a ray from a camera (world space) meets the ground as it is drawn (GroundField.surface(), R.3 P1): from the
## floor of the room the eye is on, the ray's point at the height of the ground looked for is moved onto the drawn
## ground under it, that ground's height being the next one looked for (the y hint), until it settles -- over a slope,
## a raised room's ramp, a room a storey off the eye's. {point, room} of the room whose drawn ground it is ("" on the
## land), {} where the ray never comes down to it. The click's floor was the current room's floor plane, then the land's
## cell heights plus the rooms' raises (GroundHeight.floor_ray()), which over a hill room or a raised room's ramp stood up
## to a few units off the ground drawn, and picked the room beside or behind.
func ground_hit(origin: Vector3, direction: Vector3) -> Dictionary:
	var current: String = ports.body_view.current
	var window: MapWindow = ports.map.window()
	if absf(direction.y) < 0.00001 or current.is_empty() or not window.views.has(current):
		return {}
	# The land as drawn now, not as the last walk stood on it (Walker.drawn_field(), FIX.92).
	var field: GroundField = walker.drawn_field()
	var middle: Vector3 = window.center(current)
	var level: float = (window.global_transform * middle).y if window.is_inside_tree() else middle.y
	var found: Dictionary = {}
	for attempt: int in range(GROUND_STEPS):
		var distance: float = (level - origin.y) / direction.y
		if distance < 0.0:
			return found
		var at: Vector3 = origin + direction * distance
		var surface: Dictionary = field.surface(at.x, at.z, level, false)
		var ground: float = TypedRead.num(surface, "ground_y", NAN)
		if is_nan(ground):
			return found
		found = {"point": Vector3(at.x, ground, at.z), "room": str(surface.get("room", "")),
			"deck": str(surface.get("kind", "")) == GroundField.DECK}
		if absf(ground - level) < GROUND_SETTLED:
			break
		# Half way on a steep slope, where the full step would swing to and fro across it.
		level = ground if attempt < 3 else lerpf(level, ground, 0.5)
	return found

func show_room_context(point: Vector2) -> void:
	if click_world(point):
		return
	point = aimed(point)
	room_id = room_at_screen(point)
	if room_id.is_empty(): return
	context_from_minimap = false
	start_room_menu(room_id)
	## Hook: context_providers add their items, each group under a separator.
	## An entry ["-"] is a separator, ["-", label] one with that label as a heading (a container's
	## name); a group that begins with one needs no other.
	for provider: Object in ports.ui.context_providers:
		var entries: Array = provider.call("context_items", point, room_id)
		if entries.is_empty():
			continue
		if TypedRead.arr_of(entries[0]).is_empty() or str(entries[0][0]) != "-":
			popup.add_separator()
		for entry: Array in entries:
			if entry.is_empty() or str(entry[0]) == "-":
				popup.add_separator(str(entry[1]) if entry.size() > 1 else "")
				continue
			popup.add_item(str(entry[0]), TypedRead.int_val(entry[1]))
			if entry.size() > 2 and TypedRead.flag_of(entry[2]):
				popup.set_item_disabled(popup.item_count - 1, true)
	pop_room_menu(point)

func click_world(point: Vector2) -> bool:
	if ports.ui.hud != null and not ports.ui.hud.gate.in_game:
		return true
	return commands.right_click(aimed(point))

func aimed(point: Vector2) -> Vector2:
	return ports.ui.viewport().get_visible_rect().get_center() if ports.body.look.looking else point

func show_minimap_context(id: String, point: Vector2) -> void:
	var catalogue: MapCatalogue = ports.map.catalogue()
	var room: bool = not ports.map.loading() and catalogue != null and catalogue.room_table.has(id) \
		and catalogue.mapped(id)
	context_from_minimap = true
	if room:
		room_id = id
		start_room_menu(id)
		var blocked: bool = BakedRooms.deathtrap(catalogue, id)
		popup.add_item("Walk to this room", WALK_TO_ROOM)
		popup.set_item_disabled(popup.item_count - 1, blocked)
		popup.add_item("Room details", ROOM_DETAILS)
		popup.add_item("Copy room #%s" % id, COPY_ROOM_ID)
	else:
		room_id = ""
		_place_actions.clear()
		search.release_focus()
		popup.clear()
	add_minimap_sections()
	if popup.item_count > 0:
		pop_room_menu(point)

func add_minimap_sections() -> void:
	_minimap_actions.clear()
	_submenu_actions.clear()
	if _view_submenu == null or not is_instance_valid(_view_submenu):
		_view_submenu = PopupMenu.new()
		_view_submenu.name = "ViewSubmenu"
		_view_submenu.id_pressed.connect(_on_view_submenu_item)
	if _view_submenu.get_parent() != popup:
		popup.add_child(_view_submenu)
	_view_submenu.clear()
	var registry: MenuRegistry = ports.ui.hud.menu.registry
	var menu: PopupMenu = popup
	for section: MenuRegistry.Entry in registry.entries(MINIMAP):
		if section.kind != MenuRegistry.Kind.SUBMENU:
			continue
		if section.label == "View":
			if menu.item_count > 0:
				menu.add_separator("")
			for entry: MenuRegistry.Entry in registry.entries(section.child_path()):
				match entry.kind:
					MenuRegistry.Kind.SEPARATOR, MenuRegistry.Kind.SUBMENU, MenuRegistry.Kind.PROVIDER:
						continue
					_:
						var words: String = ports.ui.hud.menu.text_of(entry)
						var sub_id: int = _submenu_actions.size()
						if entry.kind == MenuRegistry.Kind.CHECK or entry.kind == MenuRegistry.Kind.RADIO:
							_view_submenu.add_check_item(words, sub_id)
							_view_submenu.set_item_checked(_view_submenu.item_count - 1, entry.is_ticked())
						else:
							_view_submenu.add_item(words, sub_id)
						_view_submenu.set_item_disabled(_view_submenu.item_count - 1, not entry.is_enabled())
						_submenu_actions.append(entry.id)
			menu.add_submenu_node_item(section.label, _view_submenu)
			continue
		menu.add_separator(section.label)
		for entry: MenuRegistry.Entry in registry.entries(section.child_path()):
			match entry.kind:
				MenuRegistry.Kind.SEPARATOR, MenuRegistry.Kind.SUBMENU:
					continue
				MenuRegistry.Kind.PROVIDER:
					var listed: Array = entry.provider.call() if entry.provider.is_valid() and entry.is_enabled() else []
					for pair: Array in listed:
						menu.add_item("%s: %s" % [entry.label, str(pair[0])], MINIMAP_IDS + _minimap_actions.size())
						_minimap_actions.append(pair[1])
				_:
					var words: String = ports.ui.hud.menu.text_of(entry)
					var id: int = MINIMAP_IDS + _minimap_actions.size()
					if entry.kind == MenuRegistry.Kind.CHECK or entry.kind == MenuRegistry.Kind.RADIO:
						menu.add_check_item(words, id)
						menu.set_item_checked(menu.item_count - 1, entry.is_ticked())
					else:
						menu.add_item(words, id)
					menu.set_item_disabled(menu.item_count - 1, not entry.is_enabled())
					_minimap_actions.append(entry.id)

func _on_view_submenu_item(id: int) -> void:
	popup.hide()
	if id >= 0 and id < _submenu_actions.size():
		ports.ui.hud.menu.registry.run(StringName(TypedRead.text_of(_submenu_actions[id])))

func start_room_menu(id: String) -> void:
	search.release_focus()
	popup.clear()
	_place_actions.clear()
	var catalogue: MapCatalogue = ports.map.catalogue()
	popup.add_separator(catalogue.room_table.name_of(id).left(70))
	popup.add_item("DEATHTRAP — entry blocked" if BakedRooms.deathtrap(catalogue, id) else "Go to this room", 0)
	popup.set_item_disabled(1, BakedRooms.deathtrap(catalogue, id))
	if id == ports.body_view.body_room and ports.session.gate != null and ports.session.gate.driving():
		popup.add_item("Look for tracks", LOOK_FOR_TRACKS)
	if land_zones != null and catalogue != null:
		var choices := land_zones.context_places(catalogue, id)
		for slug: String in choices:
			var dir: String = choices[slug]
			var label: String = "Place: " + land_zones.places.title_of(slug)
			if not dir.is_empty() and choices.size() > 1:
				label += " (%s)" % dir
			var action: int = PLACE_CARD + _place_actions.size()
			_place_actions[action] = {"place_room": id, "place_dir": dir, "place_slug": slug}
			popup.add_item(label, action)

## Shows the room menu at a point of the window.
func pop_room_menu(point: Vector2) -> void:
	WindowPlace.menu_at(popup, point)

## The room menu's items: 0 is the explorer's own, ids from 200 up belong to the context providers.
func on_context_item(id: int) -> void:
	if id == 0:
		go_to_context_room(id)
	elif id == WALK_TO_ROOM:
		var target: String = room_id
		popup.hide()
		if commands != null and not target.is_empty():
			commands.run_bound("#travel " + target)
	elif id == ROOM_DETAILS:
		var target: String = room_id
		popup.hide()
		if open_details.is_valid() and not target.is_empty():
			open_details.call(target)
	elif id == COPY_ROOM_ID:
		var target: String = room_id
		popup.hide()
		if not target.is_empty():
			DisplayServer.clipboard_set(target)
			if ports != null and ports.ui != null and ports.ui.console != null:
				ports.ui.console.write_reply("Copied room #" + target)
	elif id == LOOK_FOR_TRACKS:
		popup.hide()
		if commands != null:
			commands.run_bound("track")
	elif _place_actions.has(id):
		popup.hide()
		if commands != null:
			commands.run_bound("#place", _place_actions[id])
	elif id >= MINIMAP_IDS:
		popup.hide()
		if id - MINIMAP_IDS < _minimap_actions.size():
			var action: Variant = _minimap_actions[id - MINIMAP_IDS]
			if action is Callable:
				var callable: Callable = action
				callable.call()
			else:
				ports.ui.hud.menu.registry.run(StringName(TypedRead.text_of(action)))
	elif id >= 200:
		## Hook: ids from 200 up go to the context providers, the first that takes one ending it.
		popup.hide()
		for provider: Object in ports.ui.context_providers:
			if TypedRead.flag_of(provider.call("context_action", id)):
				return

## Go to this room. With a session attached the body goes there as a spirit, as with no session,
## until MMapper next says where MUME has the player (request_room()). From the map the view goes to
## the room; from the minimap, where the map was being read rather than the world, it is left as it
## was: the first-person view, the zoom and the camera's angle.
func go_to_context_room(_item: int) -> void:
	var target: String = room_id
	popup.hide()
	if navigator.request_room(target, true) and not context_from_minimap: camera_controller.reset_view()
