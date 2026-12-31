class_name PropTooltip
extends CanvasLayer
const LapSpy_prop_tooltip = preload("res://tools/lap_spy.gd")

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
	LapSpy_prop_tooltip.lap("prop_tooltip:35")
	layer = 20
	LapSpy_prop_tooltip.lap("prop_tooltip:36")
	panel = PanelContainer.new()
	LapSpy_prop_tooltip.lap("prop_tooltip:37")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LapSpy_prop_tooltip.lap("prop_tooltip:38")
	panel.visible = false
	LapSpy_prop_tooltip.lap("prop_tooltip:39")
	var style := StyleBoxFlat.new()
	LapSpy_prop_tooltip.lap("prop_tooltip:40")
	style.bg_color = Color(0.08, 0.09, 0.1, 0.92)
	LapSpy_prop_tooltip.lap("prop_tooltip:41")
	style.set_corner_radius_all(4)
	LapSpy_prop_tooltip.lap("prop_tooltip:42")
	style.set_content_margin_all(8.0)
	LapSpy_prop_tooltip.lap("prop_tooltip:43")
	panel.add_theme_stylebox_override("panel", style)
	LapSpy_prop_tooltip.lap("prop_tooltip:44")
	label = Label.new()
	LapSpy_prop_tooltip.lap("prop_tooltip:45")
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	LapSpy_prop_tooltip.lap("prop_tooltip:46")
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	LapSpy_prop_tooltip.lap("prop_tooltip:47")
	label.custom_minimum_size = Vector2(WIDTH, 0.0)
	LapSpy_prop_tooltip.lap("prop_tooltip:48")
	panel.add_child(label)
	LapSpy_prop_tooltip.lap("prop_tooltip:49")
	add_child(panel)

func _input(event: InputEvent) -> void:
	LapSpy_prop_tooltip.lap("prop_tooltip:52")
	if event is InputEventMouseMotion and event.device != ENGINE_POINTER_DEVICE:
		LapSpy_prop_tooltip.lap("prop_tooltip:53")
		pointer_moved = true

func pointer_on_world(viewport: Viewport) -> bool:
	LapSpy_prop_tooltip.lap("prop_tooltip:56")
	return pointer_moved and not WorldPointer.covered(viewport)

func update(camera: Camera3D, views: Dictionary, catalogue: MapCatalogue, overlay: MapOverlay,
		extras: Array[Node3D] = []) -> void:
	LapSpy_prop_tooltip.lap("prop_tooltip:60")
	var viewport: Viewport = get_viewport()
	LapSpy_prop_tooltip.lap("prop_tooltip:61")
	if viewport == null or camera == null or catalogue == null:
		LapSpy_prop_tooltip.lap("prop_tooltip:62")
		return
	LapSpy_prop_tooltip.lap("prop_tooltip:63")
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or not pointer_on_world(viewport):
		LapSpy_prop_tooltip.lap("prop_tooltip:64")
		panel.visible = false
		LapSpy_prop_tooltip.lap("prop_tooltip:65")
		last_mouse = Vector2(-1.0, -1.0)
		LapSpy_prop_tooltip.lap("prop_tooltip:66")
		return
	LapSpy_prop_tooltip.lap("prop_tooltip:67")
	var mouse: Vector2 = viewport.get_mouse_position()
	LapSpy_prop_tooltip.lap("prop_tooltip:68")
	var seen_from: Transform3D = camera.global_transform
	LapSpy_prop_tooltip.lap("prop_tooltip:69")
	var now: int = Time.get_ticks_msec()
	LapSpy_prop_tooltip.lap("prop_tooltip:70")
	if mouse != last_mouse or not seen_from.is_equal_approx(last_camera):
		LapSpy_prop_tooltip.lap("prop_tooltip:71")
		last_mouse = mouse
		LapSpy_prop_tooltip.lap("prop_tooltip:72")
		last_camera = seen_from
		LapSpy_prop_tooltip.lap("prop_tooltip:73")
		stale = true
		LapSpy_prop_tooltip.lap("prop_tooltip:74")
		rested_from = now
		LapSpy_prop_tooltip.lap("prop_tooltip:75")
		panel.visible = false
		LapSpy_prop_tooltip.lap("prop_tooltip:76")
		return
	LapSpy_prop_tooltip.lap("prop_tooltip:77")
	if not stale or float(now - rested_from) < wait_seconds * 1000.0:
		LapSpy_prop_tooltip.lap("prop_tooltip:78")
		return
	LapSpy_prop_tooltip.lap("prop_tooltip:79")
	stale = false
	LapSpy_prop_tooltip.lap("prop_tooltip:80")
	var named: Dictionary = views
	LapSpy_prop_tooltip.lap("prop_tooltip:81")
	if DiscoveryPolicy.of(catalogue).enabled:
		LapSpy_prop_tooltip.lap("prop_tooltip:82")
		named = {}
		LapSpy_prop_tooltip.lap("prop_tooltip:83")
		for id: String in views:
			LapSpy_prop_tooltip.lap("prop_tooltip:84")
			if catalogue.mapped(id):
				LapSpy_prop_tooltip.lap("prop_tooltip:85")
				named[id] = views[id]
	LapSpy_prop_tooltip.lap("prop_tooltip:86")
	var found: Dictionary = pick(camera, named, mouse, extras, catalogue)
	LapSpy_prop_tooltip.lap("prop_tooltip:87")
	if found.is_empty():
		LapSpy_prop_tooltip.lap("prop_tooltip:88")
		panel.visible = false
		LapSpy_prop_tooltip.lap("prop_tooltip:89")
		return
	LapSpy_prop_tooltip.lap("prop_tooltip:90")
	label.text = describe(found["holder"], found["room"], catalogue, overlay)
	LapSpy_prop_tooltip.lap("prop_tooltip:91")
	panel.visible = true
	LapSpy_prop_tooltip.lap("prop_tooltip:92")
	panel.reset_size()
	LapSpy_prop_tooltip.lap("prop_tooltip:93")
	var size: Vector2 = panel.get_combined_minimum_size()
	LapSpy_prop_tooltip.lap("prop_tooltip:94")
	var bounds: Vector2 = viewport.get_visible_rect().size
	LapSpy_prop_tooltip.lap("prop_tooltip:95")
	var at: Vector2 = mouse + OFFSET
	LapSpy_prop_tooltip.lap("prop_tooltip:96")
	if at.x + size.x > bounds.x:
		LapSpy_prop_tooltip.lap("prop_tooltip:97")
		at.x = mouse.x - size.x - OFFSET.x
	LapSpy_prop_tooltip.lap("prop_tooltip:98")
	if at.y + size.y > bounds.y:
		LapSpy_prop_tooltip.lap("prop_tooltip:99")
		at.y = mouse.y - size.y - OFFSET.y
	LapSpy_prop_tooltip.lap("prop_tooltip:100")
	panel.position = at

static func pick(camera: Camera3D, views: Dictionary, point: Vector2, extras: Array[Node3D] = [], catalogue: MapCatalogue = null) -> Dictionary:
	LapSpy_prop_tooltip.lap("prop_tooltip:103")
	var best: Node3D = null
	LapSpy_prop_tooltip.lap("prop_tooltip:104")
	var best_room: String = ""
	LapSpy_prop_tooltip.lap("prop_tooltip:105")
	var best_distance: float = INF
	LapSpy_prop_tooltip.lap("prop_tooltip:106")
	var eye: Vector3 = camera.global_position
	LapSpy_prop_tooltip.lap("prop_tooltip:107")
	var home: MapRoomView = view_at(views, eye)
	LapSpy_prop_tooltip.lap("prop_tooltip:108")
	for id: String in views:
		LapSpy_prop_tooltip.lap("prop_tooltip:109")
		var view: MapRoomView = views[id]
		LapSpy_prop_tooltip.lap("prop_tooltip:110")
		if not view.has_node("Props"):
			LapSpy_prop_tooltip.lap("prop_tooltip:111")
			continue
		LapSpy_prop_tooltip.lap("prop_tooltip:112")
		for child: Node in view.get_node("Props").get_children():
			LapSpy_prop_tooltip.lap("prop_tooltip:113")
			var holder := child as Node3D
			LapSpy_prop_tooltip.lap("prop_tooltip:114")
			if holder == null or not holder.has_meta("extent"):
				LapSpy_prop_tooltip.lap("prop_tooltip:115")
				continue
			LapSpy_prop_tooltip.lap("prop_tooltip:116")
			if bool(holder.get_meta("scenery", false)):
				LapSpy_prop_tooltip.lap("prop_tooltip:117")
				continue
			LapSpy_prop_tooltip.lap("prop_tooltip:118")
			var extent: AABB = holder.get_meta("extent")
			LapSpy_prop_tooltip.lap("prop_tooltip:119")
			var rect: Rect2 = screen_rect(camera, holder.global_transform, extent)
			LapSpy_prop_tooltip.lap("prop_tooltip:120")
			if rect.size == Vector2.ZERO or not rect.grow(SLACK).has_point(point):
				LapSpy_prop_tooltip.lap("prop_tooltip:121")
				continue
			LapSpy_prop_tooltip.lap("prop_tooltip:122")
			var distance: float = rect.get_center().distance_to(point)
			LapSpy_prop_tooltip.lap("prop_tooltip:123")
			if distance < best_distance and not walled_off(catalogue, home, views, eye, holder.global_transform * extent.get_center()):
				LapSpy_prop_tooltip.lap("prop_tooltip:124")
				best = holder
				LapSpy_prop_tooltip.lap("prop_tooltip:125")
				best_room = id
				LapSpy_prop_tooltip.lap("prop_tooltip:126")
				best_distance = distance
	LapSpy_prop_tooltip.lap("prop_tooltip:127")
	for extra: Node3D in extras:
		LapSpy_prop_tooltip.lap("prop_tooltip:128")
		if extra == null or not extra.has_meta("extent"):
			LapSpy_prop_tooltip.lap("prop_tooltip:129")
			continue
		LapSpy_prop_tooltip.lap("prop_tooltip:130")
		var rect: Rect2 = screen_rect(camera, extra.global_transform, extra.get_meta("extent"))
		LapSpy_prop_tooltip.lap("prop_tooltip:131")
		if rect.size == Vector2.ZERO or not rect.grow(SLACK).has_point(point):
			LapSpy_prop_tooltip.lap("prop_tooltip:132")
			continue
		LapSpy_prop_tooltip.lap("prop_tooltip:133")
		var distance: float = rect.get_center().distance_to(point)
		LapSpy_prop_tooltip.lap("prop_tooltip:134")
		if distance < best_distance:
			LapSpy_prop_tooltip.lap("prop_tooltip:135")
			best = extra
			LapSpy_prop_tooltip.lap("prop_tooltip:136")
			best_room = ""
			LapSpy_prop_tooltip.lap("prop_tooltip:137")
			best_distance = distance
	LapSpy_prop_tooltip.lap("prop_tooltip:138")
	if best == null:
		LapSpy_prop_tooltip.lap("prop_tooltip:139")
		return {}
	LapSpy_prop_tooltip.lap("prop_tooltip:140")
	return {"holder": best, "room": best_room}

static func view_at(views: Dictionary, point: Vector3) -> MapRoomView:
	LapSpy_prop_tooltip.lap("prop_tooltip:143")
	for id: String in views:
		LapSpy_prop_tooltip.lap("prop_tooltip:144")
		var view: MapRoomView = views[id]
		LapSpy_prop_tooltip.lap("prop_tooltip:145")
		var local: Vector3 = view.to_local(point)
		LapSpy_prop_tooltip.lap("prop_tooltip:146")
		if absf(local.x) <= Grid.SIZE / 2.0 and absf(local.z) <= Grid.SIZE / 2.0 and local.y > -1.0 and local.y < Grid.LEVEL_HEIGHT:
			LapSpy_prop_tooltip.lap("prop_tooltip:147")
			return view
	LapSpy_prop_tooltip.lap("prop_tooltip:148")
	return null

static func walled_off(catalogue: MapCatalogue, home: MapRoomView, views: Dictionary, eye: Vector3, to: Vector3) -> bool:
	LapSpy_prop_tooltip.lap("prop_tooltip:151")
	if catalogue == null or home == null or not home.indoor:
		LapSpy_prop_tooltip.lap("prop_tooltip:152")
		return false
	LapSpy_prop_tooltip.lap("prop_tooltip:153")
	var inside: MapRoomView = home
	LapSpy_prop_tooltip.lap("prop_tooltip:154")
	var steps: int = maxi(1, ceili(eye.distance_to(to) / SIGHT_STEP))
	LapSpy_prop_tooltip.lap("prop_tooltip:155")
	for step: int in range(1, steps + 1):
		LapSpy_prop_tooltip.lap("prop_tooltip:156")
		var point: Vector3 = eye.lerp(to, float(step) / steps)
		LapSpy_prop_tooltip.lap("prop_tooltip:157")
		var next: MapRoomView = view_at(views, point)
		LapSpy_prop_tooltip.lap("prop_tooltip:158")
		if next == inside:
			LapSpy_prop_tooltip.lap("prop_tooltip:159")
			continue
		LapSpy_prop_tooltip.lap("prop_tooltip:160")
		var local: Vector3 = inside.to_local(point)
		LapSpy_prop_tooltip.lap("prop_tooltip:161")
		if absf(local.x) <= Grid.SIZE / 2.0 and absf(local.z) <= Grid.SIZE / 2.0:
			LapSpy_prop_tooltip.lap("prop_tooltip:162")
			continue
		LapSpy_prop_tooltip.lap("prop_tooltip:163")
		var side: int = (0 if local.x < 0.0 else 2) if absf(local.x) > absf(local.z) else (1 if local.z < 0.0 else 3)
		LapSpy_prop_tooltip.lap("prop_tooltip:164")
		var off: float = absf(local.z if side % 2 == 0 else local.x)
		LapSpy_prop_tooltip.lap("prop_tooltip:165")
		if walled(catalogue, inside, side, off):
			LapSpy_prop_tooltip.lap("prop_tooltip:166")
			return true
		LapSpy_prop_tooltip.lap("prop_tooltip:167")
		if next == null:
			LapSpy_prop_tooltip.lap("prop_tooltip:168")
			return false
		LapSpy_prop_tooltip.lap("prop_tooltip:169")
		if walled(catalogue, next, (side + 2) % 4, off):
			LapSpy_prop_tooltip.lap("prop_tooltip:170")
			return true
		LapSpy_prop_tooltip.lap("prop_tooltip:171")
		inside = next
	LapSpy_prop_tooltip.lap("prop_tooltip:172")
	return false

static func walled(catalogue: MapCatalogue, view: MapRoomView, side: int, off: float) -> bool:
	LapSpy_prop_tooltip.lap("prop_tooltip:175")
	if side >= view.boundary_styles.size() or view.boundary_styles[side] == "none":
		LapSpy_prop_tooltip.lap("prop_tooltip:176")
		return false
	LapSpy_prop_tooltip.lap("prop_tooltip:177")
	if view.open_sides[side] or view.wide_sides[side]:
		LapSpy_prop_tooltip.lap("prop_tooltip:178")
		return false
	LapSpy_prop_tooltip.lap("prop_tooltip:179")
	return off > DOORWAY_HALF or not catalogue.exits_of(view.id).has(Grid.SIDES[side])

## The screen rectangle covering a prop's extent, or an empty one when any corner is behind
## the camera.
static func screen_rect(camera: Camera3D, placement: Transform3D, extent: AABB) -> Rect2:
	LapSpy_prop_tooltip.lap("prop_tooltip:184")
	var rect := Rect2()
	LapSpy_prop_tooltip.lap("prop_tooltip:185")
	for i: int in range(8):
		LapSpy_prop_tooltip.lap("prop_tooltip:186")
		var corner: Vector3 = placement * extent.get_endpoint(i)
		LapSpy_prop_tooltip.lap("prop_tooltip:187")
		if camera.is_position_behind(corner):
			LapSpy_prop_tooltip.lap("prop_tooltip:188")
			return Rect2()
		LapSpy_prop_tooltip.lap("prop_tooltip:189")
		var point: Vector2 = camera.unproject_position(corner)
		LapSpy_prop_tooltip.lap("prop_tooltip:190")
		rect = Rect2(point, Vector2.ZERO) if i == 0 else rect.expand(point)
	LapSpy_prop_tooltip.lap("prop_tooltip:191")
	return rect

## What the tooltip says: the kind, in plain words, and where it stands; never why it is there (the room's details).
static func describe(holder: Node3D, _room_id: String, _catalogue: MapCatalogue, _overlay: MapOverlay) -> String:
	# Something that brought its own words, rather than a prop read out of the map.
	LapSpy_prop_tooltip.lap("prop_tooltip:196")
	if holder.has_meta("tooltip"):
		LapSpy_prop_tooltip.lap("prop_tooltip:197")
		return str(holder.get_meta("tooltip"))
	LapSpy_prop_tooltip.lap("prop_tooltip:198")
	var kind: String = str(holder.get_meta("kind", holder.name))
	# Scenery says so first, so that nobody takes it for something to be looked at or picked up.
	LapSpy_prop_tooltip.lap("prop_tooltip:200")
	if bool(holder.get_meta("scenery", false)):
		LapSpy_prop_tooltip.lap("prop_tooltip:201")
		return "Scenery: %s\nnot a thing in the game" % kind.replace("_", " ")
	LapSpy_prop_tooltip.lap("prop_tooltip:202")
	var appearance: String = str(holder.get_meta("appearance", ""))
	LapSpy_prop_tooltip.lap("prop_tooltip:203")
	var title: String = kind.replace("_", " ").capitalize()
	LapSpy_prop_tooltip.lap("prop_tooltip:204")
	if not appearance.is_empty():
		LapSpy_prop_tooltip.lap("prop_tooltip:205")
		title += " (%s)" % appearance
	LapSpy_prop_tooltip.lap("prop_tooltip:206")
	var side: String = PropNames.side_of(str(holder.get_meta("name", kind)))
	LapSpy_prop_tooltip.lap("prop_tooltip:207")
	if not side.is_empty():
		# A span's side is the axis it runs along; anything else stands in that side's doorway.
		LapSpy_prop_tooltip.lap("prop_tooltip:209")
		if MapOverlay.is_span(kind):
			LapSpy_prop_tooltip.lap("prop_tooltip:210")
			title += ", running %s" % ("west-east" if side in ["west", "east"] else "north-south")
		else:
			LapSpy_prop_tooltip.lap("prop_tooltip:212")
			title += ", %s side" % side
	LapSpy_prop_tooltip.lap("prop_tooltip:213")
	return title
