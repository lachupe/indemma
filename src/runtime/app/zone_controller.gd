class_name ZoneController
extends RefCounted

const WorldTerrainScript = preload("res://src/runtime/world/world_terrain.gd")
const WorldSurfaceScript = preload("res://src/shared/map/world_surface.gd")

## The explorer's ports (Contexts, ARCH.17): the map, the land, the HUD and the camera; null in the tests, which drive the
## parts directly.
var ports: Contexts
## The camera's controller, whose far-map tint says whether the Zones show (set by the explorer).
var camera: CameraController
var book: ZoneBook
var map: ZoneMap = null
var texture: ImageTexture = null
var card := ZoneCard.new()
var notice := ZoneNotice.new()
## The Zone's name by the pointer: small, shadowed, never in the pointer's way.
var tip := HudStyle.label("", HudStyle.SMALL_SIZE, &"text")
## The Zone under the pointer, "" for none.
var hovered: String = ""
## What the map was worked out for (map_key()), and the discoveries taken in (DiscoveryPolicy.map_revision).
var _built_key: String = ""
var _built_revision: int = 0
## The whole map being worked out on a worker: its task, the map it fills and the key and revision it is for.
var _task: int = -1
var _pending: ZoneMap = null
var _pending_key: String = ""
var _pending_revision: int = 0
## How far the tip stands from the pointer.
const TIP_OFFSET := Vector2(14.0, 18.0)

func _init(explorer_ports: Contexts = null, zones: ZoneBook = null) -> void:
	HeldNodes.own(self)
	ports = explorer_ports
	book = zones if zones != null else ZoneBook.load_from()
	tip.name = "ZoneTip"
	tip.visible = false
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	HudStyle.shadowed(tip)
	notice.clicked.connect(open_card)

## The HUD's parts put up (MapExplorer.setup_ui()).
func setup(hud: Hud) -> void:
	hud.add_overlay(card)
	hud.add_overlay(notice)
	hud.add_overlay(tip)

# -- The Zone map -----------------------------------------------------------------------------------------------------

## What the map is worked out for: the map, its layout as laid out, the mode, and in Discovery mode the knowledge read.
static func map_key(catalogue: MapCatalogue) -> String:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	return "%d|%d|%d|%s|%d" % [catalogue.get_instance_id(), catalogue.layout.get_instance_id(), catalogue.layout.version,
		policy.enabled, policy.configured_at if policy.enabled else 0]

## The rooms of `ids` as ZoneMap.add() takes them: their rectangles and their Zones' numbers, a room not discovered
## left out (number 0) in Discovery mode.
static func rows(catalogue: MapCatalogue, ids: PackedStringArray, zones: ZoneBook) -> Array:
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	var rects := PackedVector2Array()
	var numbers := PackedByteArray()
	rects.resize(ids.size() * 2)
	numbers.resize(ids.size())
	for row: int in range(ids.size()):
		var id: String = ids[row]
		if policy.enabled and not policy.visited.has(id):
			continue
		var rect: Rect2 = catalogue.layout.rect_of(id)
		rects[row * 2] = rect.position
		rects[row * 2 + 1] = rect.size
		numbers[row] = zones.number_of(ZoneBook.key_of(catalogue.field(id, "area", "")))
	return [rects, numbers]

## Works a whole map out from rows, on whatever thread calls it.
static func build(box: Rect2i, laid: Array) -> ZoneMap:
	var made := ZoneMap.new(box.position.x, box.position.y, box.size.x, box.size.y)
	var laid_rects: PackedVector2Array = laid[0]
	var laid_numbers: PackedByteArray = laid[1]
	made.add(laid_rects, laid_numbers)
	return made

## Keeps the map up with the map, its layout, the mode and the rooms discovered (each frame the tint shows): a whole map
## asked of a worker where it is for something else, the discoveries since added here, a map from the worker taken up.
func keep_map(catalogue: MapCatalogue, rooms: PackedStringArray, surface: WorldSurfaceScript) -> void:
	if _task >= 0 and WorkerThreadPool.is_task_completed(_task):
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		adopt(_pending, _pending_key, _pending_revision)
		_pending = null
	if catalogue == null or surface == null or not surface.loaded:
		return
	var key: String = map_key(catalogue)
	var policy: DiscoveryPolicy = DiscoveryPolicy.of(catalogue)
	if key == _built_key and map != null:
		if policy.enabled and policy.map_revision > _built_revision:
			add_discovered(catalogue, rooms, policy.changes_since(_built_revision))
			_built_revision = policy.map_revision
		return
	if _task >= 0 or key == _pending_key and _pending != null:
		return
	var box := Rect2i(surface.west, surface.north, surface.width, surface.height)
	var laid: Array = rows(catalogue, rooms, book)
	_pending_key = key
	_pending_revision = policy.map_revision
	_pending = null
	_task = Workers.start(func() -> void: _pending = build(box, laid), null, true, "zone map")

## The map being worked out on a worker waited for (the explorer leaving the tree), and dropped.
func finish() -> void:
	if _task >= 0:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1
		_pending = null

## A map worked out taken up: kept, and handed to the land as a texture.
func adopt(made: ZoneMap, key: String, revision: int) -> void:
	if made == null:
		return
	map = made
	_built_key = key
	_built_revision = revision
	upload()

## The rooms discovered since the map was worked out, laid into it (a few at a time; the land's rooms only).
func add_discovered(catalogue: MapCatalogue, rooms: PackedStringArray, changes: Array[Array]) -> void:
	var ids := PackedStringArray()
	for change: Array in changes:
		if str(change[1]) == "visit":
			ids.append(str(change[2]))
	if ids.is_empty():
		return
	var on_land := PackedStringArray()
	for id: String in ids:
		if rooms.has(id):
			on_land.append(id)
	var laid: Array = rows(catalogue, on_land, book)
	var laid_rects: PackedVector2Array = laid[0]
	var laid_numbers: PackedByteArray = laid[1]
	if map.add(laid_rects, laid_numbers) > 0:
		upload()

func upload() -> void:
	var image: Image = map.image()
	if texture != null and texture.get_width() == image.get_width() and texture.get_height() == image.get_height():
		texture.update(image)
	else:
		texture = ImageTexture.create_from_image(image)
	if ports != null:
		ports.map.terrain.set_zones(texture)

# -- Hover and click --------------------------------------------------------------------------------------------------

func zone_at_cell(cell: Vector2) -> String:
	if map == null or not cell.is_finite():
		return ""
	return book.key_at(map.zone_at(cell))

func zone_for(cell: Vector2, amount: float) -> String:
	return zone_at_cell(cell) if amount > 0.0 else ""

func zone_under(point: Vector2) -> String:
	if ports == null or camera == null or map == null or ports.map.catalogue() == null or ports.map.loading():
		return ""
	var amount: float = camera.area_amount()
	return zone_for(land_cell(point), amount) if amount > 0.0 else ""

func hover(key: String, pointer: Vector2) -> void:
	if key.is_empty() and hovered.is_empty() and not tip.visible:
		return
	hovered = key
	tip.visible = not key.is_empty()
	if tip.visible:
		tip.text = book.title_of(key)
		tip.reset_size()
		tip.position = pointer + TIP_OFFSET
	if ports != null:
		ports.map.terrain.set_zone_hover(book.number_of(key) if not key.is_empty() else 0)

## Zone `key`'s card up (another one's card switched to it), beside the room info panel.
func open_card(key: String) -> void:
	if key.is_empty():
		return
	card.show_zone(book, key)
	var screen: Vector2 = card.get_viewport_rect().size if card.is_inside_tree() else Vector2(1600.0, 900.0)
	var panel := Rect2()
	if ports != null and ports.ui.hud.info.is_visible_in_tree():
		panel = ports.ui.hud.info.get_global_rect()
	card.place_beside(panel, screen)

# -- Zones found ------------------------------------------------------------------------------------------------------

## Room `id` entered (a live visit, DiscoveryController.note_live_visit()): its Zone found, said by the notice in
## Discovery mode the first time. Whether the notice said it.
func room_entered(catalogue: MapCatalogue, knowledge: ProfileKnowledge, id: String, discovery_on: bool) -> bool:
	if knowledge == null or catalogue == null:
		return false
	var key: String = ZoneBook.key_of(catalogue.field(id, "area", ""))
	if not knowledge.record_zone(key, discovery_on):
		return false
	if discovery_on:
		notice.announce(key, book.title_of(key))
	return discovery_on

## The Zones of every room found before counted, silently (decision 8): after the knowledge was read (a map loaded, a
## profile chosen, the mode switched). How many were new.
func count_found(catalogue: MapCatalogue, knowledge: ProfileKnowledge) -> int:
	if knowledge == null or catalogue == null:
		return 0
	var added: int = 0
	var keys: Dictionary[String, bool] = {}
	for id: String in DiscoveryPolicy.of(catalogue).visited:
		keys[ZoneBook.key_of(catalogue.field(id, "area", ""))] = true
	for key: String in keys:
		if knowledge.record_zone(key, false):
			added += 1
	return added

# -- The explorer's frame ---------------------------------------------------------------------------------------------

func frame(amount: float) -> void:
	if ports == null or ports.map.catalogue() == null or ports.map.loading() or amount <= 0.0:
		return
	var catalogue: MapCatalogue = ports.map.catalogue()
	keep_map(catalogue, ports.map.window().horizon.rooms_on(catalogue, 0), ports.map.terrain.surface)

## The map's cell (fractional, a cell's middle on whole numbers) the land is drawn at under a point of the screen,
## Vector2.INF where the ray never comes down to it: the ray's point at a height moved onto the land's height there as
## the land lifts it (WorldTerrainScript.lift(), the shader's world_lift()), a few times over.
func land_cell(point: Vector2) -> Vector2:
	var terrain: WorldTerrainScript = ports.map.terrain
	var surface: WorldSurfaceScript = terrain.surface
	var eye: Camera3D = ports.body.rig.camera
	if surface == null or not surface.loaded or eye == null:
		return Vector2.INF
	var origin: Vector3 = eye.project_ray_origin(point)
	var direction: Vector3 = eye.project_ray_normal(point)
	if direction.y > -0.0001:
		return Vector2.INF
	var flat: bool = terrain.overview or terrain.absolute
	var focus: float = 0.0 if terrain.absolute else terrain.focus_height
	var level: float = terrain.global_position.y - SurfaceRank.LAND_UNDER
	var cell := Vector2.INF
	for attempt: int in range(6):
		var at: Vector3 = origin + direction * ((level - origin.y) / direction.y)
		cell = Vector2(at.x / Grid.SIZE + terrain.origin.x, -at.z / Grid.SIZE + terrain.origin.y)
		var ground: GroundHeight = ports.map.catalogue().layout.ground
		var height: float = ground.cell_middle(Vector2i(roundi(cell.x), roundi(cell.y)), surface)
		var lift: float = WorldTerrainScript.lift(height, focus, Vector2(at.x, at.z).distance_to(terrain.focus_xz),
			0.0 if flat else WorldTerrainScript.RAMP_NEAR, 0.0 if flat else WorldTerrainScript.RAMP_FAR)
		level = terrain.global_position.y + lift - SurfaceRank.LAND_UNDER
	return cell
