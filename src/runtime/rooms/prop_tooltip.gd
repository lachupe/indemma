class_name PropTooltip
extends CanvasLayer

# Names the prop under the mouse. It never says where the prop came from (the rule, the hand line or the room's words
# that placed it): that lives only in the room's details (RoomDossier.props(); ADR 0226 as the user amended it,
# 2026-12-03: "remove the tooltip that shows info where the props came from. Keep that for the room info details").
#
# Props carry no collision shapes -- a room is built to be looked at, not bumped into -- so
# the pick is done on screen: each placed prop's extent is projected through the camera and
# the mouse is tested against the rectangle that covers it, nearest centre winning. The
# label comes up beside a mouse that has rested and stays out of the way of the menu, which takes the mouse first.

const OFFSET := Vector2(14.0, 18.0)
const SLACK: float = 6.0
const WIDTH: float = 280.0
const ENGINE_POINTER_DEVICE: int = -2
const DOORWAY_HALF: float = 2.5
const SIGHT_STEP: float = 0.25
const CROWN_OPENS: float = 0.2
const TRUNK_SHOWN: float = 3.0

var panel: PanelContainer
var label: Label
var last_mouse := Vector2(-1.0, -1.0)
var last_camera := Transform3D()
## How long the mouse and the camera rest before the label comes up (the user, 2026-11-17: "Annoying popup", "Ok 2 seconds").
const WAIT_SECONDS: float = 2.0
## The wait in use; a test sets it to 0 to read the label without waiting.
var wait_seconds: float = WAIT_SECONDS
## Whether the mouse or the camera has moved since the last pick, and when (ticks, msec) they last did. The pick waits for
## both to rest for wait_seconds rather than running on every frame of a mouse's way, a walk, a fight's camera or a pan.
var stale: bool = false
var rested_from: int = 0
var pointer_moved: bool = false

func _init() -> void:
	layer = 20
	panel = PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.09, 0.1, 0.92)
	style.set_corner_radius_all(4)
	style.set_content_margin_all(8.0)
	panel.add_theme_stylebox_override("panel", style)
	label = Label.new()
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size = Vector2(WIDTH, 0.0)
	panel.add_child(label)
	add_child(panel)

func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.device != ENGINE_POINTER_DEVICE:
		pointer_moved = true

func pointer_on_world(viewport: Viewport) -> bool:
	return pointer_moved and not WorldPointer.covered(viewport)

func update(camera: Camera3D, views: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay,
		extras: Array[Node3D] = []) -> void:
	var viewport: Viewport = get_viewport()
	if viewport == null or camera == null or catalogue == null:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not pointer_on_world(viewport):
		panel.visible = false
		last_mouse = Vector2(-1.0, -1.0)
		return
	var mouse: Vector2 = viewport.get_mouse_position()
	var seen_from: Transform3D = camera.global_transform
	var now: int = Time.get_ticks_msec()
	if mouse != last_mouse or not seen_from.is_equal_approx(last_camera):
		last_mouse = mouse
		last_camera = seen_from
		stale = true
		rested_from = now
		panel.visible = false
		return
	if not stale or float(now - rested_from) < wait_seconds * 1000.0:
		return
	stale = false
	var named: Dictionary = views
	if DiscoveryPolicy.of(catalogue).enabled:
		named = {}
		for id: String in views:
			if catalogue.mapped(id):
				named[id] = views[id]
	var found: Dictionary = pick(camera, named, mouse, extras, catalogue)
	if found.is_empty():
		panel.visible = false
		return
	label.text = describe(found["holder"], found["room"], catalogue, overlay)
	panel.visible = true
	panel.reset_size()
	var size: Vector2 = panel.get_combined_minimum_size()
	var bounds: Vector2 = viewport.get_visible_rect().size
	var at: Vector2 = mouse + OFFSET
	if at.x + size.x > bounds.x:
		at.x = mouse.x - size.x - OFFSET.x
	if at.y + size.y > bounds.y:
		at.y = mouse.y - size.y - OFFSET.y
	panel.position = at

static func pick(camera: Camera3D, views: Dictionary, point: Vector2, extras: Array[Node3D] = [], catalogue: MapCatalogue = null) -> Dictionary:
	var best: Node3D = null
	var best_room: String = ""
	var best_distance: float = INF
	var eye: Vector3 = camera.global_position
	var home: MapRoomView = view_at(views, eye)
	for id: String in views:
		var view: MapRoomView = views[id]
		if not view.has_node("Props"):
			continue
		for child: Node in view.get_node("Props").get_children():
			var holder := child as Node3D
			if holder == null or not holder.has_meta("extent") or not holder.is_visible_in_tree():
				continue
			if bool(holder.get_meta("scenery", false)):
				continue
			var extent: AABB = pointed_box(holder, camera.global_basis.z.y > CROWN_OPENS)
			var rect: Rect2 = screen_rect(camera, holder.global_transform, extent)
			if rect.size == Vector2.ZERO or not rect.grow(SLACK).has_point(point):
				continue
			var distance: float = rect.get_center().distance_to(point)
			if distance < best_distance and not walled_off(catalogue, home, views, eye, holder.global_transform * extent.get_center()):
				best = holder
				best_room = id
				best_distance = distance
	for extra: Node3D in extras:
		if extra == null or not extra.has_meta("extent") or not extra.is_visible_in_tree():
			continue
		var rect: Rect2 = screen_rect(camera, extra.global_transform, extra.get_meta("extent"))
		if rect.size == Vector2.ZERO or not rect.grow(SLACK).has_point(point):
			continue
		var distance: float = rect.get_center().distance_to(point)
		if distance < best_distance:
			best = extra
			best_room = ""
			best_distance = distance
	if best == null:
		return {}
	return {"holder": best, "room": best_room}

static func pointed_box(holder: Node3D, from_above: bool) -> AABB:
	var extent: AABB = holder.get_meta("extent")
	var scale: float = maxf(absf(holder.scale.x), 0.001)
	if not holder.has_meta(TreeStand.TRUNK) or extent.size.y * scale <= TRUNK_SHOWN:
		return extent
	var reach: float = minf(extent.size.y * TreeStand.TRUNK_SHARE, float(holder.get_meta(TreeStand.TRUNK)) / scale)
	var tall: float = minf(extent.size.y, TRUNK_SHOWN / scale) if from_above else extent.size.y
	return AABB(Vector3(-reach, extent.position.y, -reach), Vector3(reach * 2.0, tall, reach * 2.0))

static func view_at(views: Dictionary, point: Vector3) -> MapRoomView:
	for id: String in views:
		var view: MapRoomView = views[id]
		var local: Vector3 = view.to_local(point)
		if absf(local.x) <= Grid.SIZE / 2.0 and absf(local.z) <= Grid.SIZE / 2.0 and local.y > -1.0 and local.y < Grid.LEVEL_HEIGHT:
			return view
	return null

static func walled_off(catalogue: MapCatalogue, home: MapRoomView, views: Dictionary, eye: Vector3, to: Vector3) -> bool:
	if catalogue == null or home == null or not home.indoor:
		return false
	var inside: MapRoomView = home
	var steps: int = maxi(1, ceili(eye.distance_to(to) / SIGHT_STEP))
	for step: int in range(1, steps + 1):
		var point: Vector3 = eye.lerp(to, float(step) / steps)
		var next: MapRoomView = view_at(views, point)
		if next == inside:
			continue
		var local: Vector3 = inside.to_local(point)
		if absf(local.x) <= Grid.SIZE / 2.0 and absf(local.z) <= Grid.SIZE / 2.0:
			continue
		var side: int = (0 if local.x < 0.0 else 2) if absf(local.x) > absf(local.z) else (1 if local.z < 0.0 else 3)
		var off: float = absf(local.z if side % 2 == 0 else local.x)
		if walled(catalogue, inside, side, off):
			return true
		if next == null:
			return false
		if walled(catalogue, next, (side + 2) % 4, off):
			return true
		inside = next
	return false

static func walled(catalogue: MapCatalogue, view: MapRoomView, side: int, off: float) -> bool:
	if side >= view.boundary_styles.size() or view.boundary_styles[side] == "none":
		return false
	if view.open_sides[side] or view.wide_sides[side]:
		return false
	return off > DOORWAY_HALF or not catalogue.exits_of(view.id).has(Grid.SIDES[side])

## The screen rectangle covering a prop's extent, or an empty one when any corner is behind
## the camera.
static func screen_rect(camera: Camera3D, placement: Transform3D, extent: AABB) -> Rect2:
	var rect := Rect2()
	for i: int in range(8):
		var corner: Vector3 = placement * extent.get_endpoint(i)
		if camera.is_position_behind(corner):
			return Rect2()
		var point: Vector2 = camera.unproject_position(corner)
		rect = Rect2(point, Vector2.ZERO) if i == 0 else rect.expand(point)
	return rect

## What the tooltip says: the kind, in plain words, and where it stands; never why it is there (the room's details).
static func describe(holder: Node3D, _room_id: String, _catalogue: MapCatalogue, _overlay: MapOverlay) -> String:
	# Something that brought its own words, rather than a prop read out of the map.
	if holder.has_meta("tooltip"):
		return str(holder.get_meta("tooltip"))
	var kind: String = str(holder.get_meta("kind", holder.name))
	# Scenery says so first, so that nobody takes it for something to be looked at or picked up.
	if bool(holder.get_meta("scenery", false)):
		return "Scenery: %s\nnot a thing in the game" % kind.replace("_", " ")
	var appearance: String = str(holder.get_meta("appearance", ""))
	var title: String = kind.replace("_", " ").capitalize()
	if not appearance.is_empty():
		title += " (%s)" % appearance
	var side: String = PropNames.side_of(str(holder.get_meta("name", kind)))
	if not side.is_empty():
		# A span's side is the axis it runs along; anything else stands in that side's doorway.
		if MapOverlay.is_span(kind):
			title += ", running %s" % ("west-east" if side in ["west", "east"] else "north-south")
		else:
			title += ", %s side" % side
	return title
