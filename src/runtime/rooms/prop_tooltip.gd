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

var panel: PanelContainer
var label: Label
var last_mouse := Vector2(-1.0, -1.0)
var last_camera := Transform3D()
## Whether scenery -- a region's accents, which are nothing in the game (PropLooks.ACCENT_LOOKS) --
## is named and picked like a prop. Off in play, so that the mouse passes over a fence post or a
## crate someone left lying about as it passes over grass; the overlay editor turns it on while it
## is open, since that is where an accent is moved or taken out.
static var show_scenery: bool = false
## How long the mouse and the camera rest before the label comes up (the user, 2026-11-17: "Annoying popup", "Ok 2 seconds").
const WAIT_SECONDS: float = 2.0
## The wait in use; a test sets it to 0 to read the label without waiting.
var wait_seconds: float = WAIT_SECONDS
## Whether the mouse or the camera has moved since the last pick, and when (ticks, msec) they last did. The pick waits for
## both to rest for wait_seconds rather than running on every frame of a mouse's way, a walk, a fight's camera or a pan.
var stale: bool = false
var rested_from: int = 0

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

## Called every frame with the camera the rooms are seen through. The pick projects every prop
## in every built room, 0.5 to 2.7 ms, so it runs once, when the mouse and the camera have both
## rested for wait_seconds: while either moves the label is put away, since what is under the mouse
## keeps changing and a label at every pass of the mouse is in the way. While mouselook holds the pointer
## there is no mouse to name anything under, and nothing is picked at all.
## `extras` are nodes outside the room views that also want a tooltip -- the pile of things
## lying on the floor, for one. They carry their own text in a "tooltip" meta rather than
## being described from the map, because they are observed state and the map knows nothing
## about them.
func update(camera: Camera3D, views: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay,
		extras: Array[Node3D] = []) -> void:
	var viewport: Viewport = get_viewport()
	if viewport == null or camera == null or catalogue == null:
		return
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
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
	var hovered: Control = viewport.gui_get_hovered_control()
	if hovered != null and hovered != panel and hovered != label:
		panel.visible = false
		return
	# With Discovery mode on, a room seen from the character's eyes but not entered keeps its words to
	# itself: its props are drawn, and not named from what the map says of it.
	var named: Dictionary = views
	if DiscoveryPolicy.of(catalogue).enabled:
		named = {}
		for id: String in views:
			if catalogue.mapped(id):
				named[id] = views[id]
	var found: Dictionary = pick(camera, named, mouse, extras, show_scenery)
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

## The prop drawn nearest a point on screen, as {"holder": node, "room": id}, or nothing. The
## room is "" for one of `extras`. Shared with the overlay editor, so that what a click
## selects is always the thing the tooltip under the mouse is naming. Scenery is passed over
## unless `scenery` asks for it (show_scenery).
static func pick(camera: Camera3D, views: Dictionary, point: Vector2, extras: Array[Node3D] = [],
		scenery: bool = false) -> Dictionary:
	var best: Node3D = null
	var best_room: String = ""
	var best_distance: float = INF
	for id: String in views:
		var view: MapRoomView = views[id]
		if not view.has_node("Props"):
			continue
		for child: Node in view.get_node("Props").get_children():
			var holder := child as Node3D
			if holder == null or not holder.has_meta("extent"):
				continue
			if not scenery and bool(holder.get_meta("scenery", false)):
				continue
			var rect: Rect2 = screen_rect(camera, holder.global_transform, holder.get_meta("extent"))
			if rect.size == Vector2.ZERO or not rect.grow(SLACK).has_point(point):
				continue
			var distance: float = rect.get_center().distance_to(point)
			if distance < best_distance:
				best = holder
				best_room = id
				best_distance = distance
	for extra: Node3D in extras:
		if extra == null or not extra.has_meta("extent"):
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
		if str(PropNames.kinds().get(kind, {}).get("place", "")) == "span":
			title += ", running %s" % ("west-east" if side in ["west", "east"] else "north-south")
		else:
			title += ", %s side" % side
	return title
