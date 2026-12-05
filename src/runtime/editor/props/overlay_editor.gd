class_name OverlayEditor
extends Node

# Edits the overlay from inside the explorer: what stands in a room, where, and where the
# room's own places are -- its ways up and down, the spots people stand on, the slots the rules
# place props into.
#
# Everything it changes is an overlay entry, written the way a hand would write it, so that
# what the editor did can be read, diffed and curated afterwards and nothing it knows is kept
# anywhere else.
#
# It never loses why a thing is in the room. A prop the words earned stays one when a hand
# moves it: the move is written under the room's `place`, keyed by the prop's id, and the prop
# keeps its evidence. Taking one out is written under `remove`, adding one puts it in the room's
# `hand` list, and only a prop a hand added, or one in a list a hand keeps, is edited where it
# is written. So the room always says which of its things were scattered at random, read out
# of its words, or put there by hand.
#
# Everything is placed in its room's own frame, never in world coordinates: east and north of
# the room's middle, in room units. The room is the frame its things move with, as a room is
# meant to stand in a subzone's frame later and a subzone in the world's, so the tools here
# only ever ask a frame to convert a point, and never care how deep it sits or how it is scaled.
# docs/current/editor-and-map-edits.md, "How an edit is written" says how rooms, subzones and special locations are meant to join in.
#
# The selection is data -- a room, and the id of one thing in it -- rather than a node, because
# every edit rebuilds its room and the node that was selected is gone. Every change goes through
# one undo stack, whichever control made it: this editor, the explorer's Indoor / outdoor
# button, or Keep room props.

## Something about the selection, the stack or the saved state changed; the panel follows it.
signal changed

## The grid a drag snaps to while Ctrl is held, in room units.
const SNAP: float = 0.5
## One turn by key or by the wheel while dragging, in degrees. Shift turns a quarter.
const TURN: float = 15.0
## How far the pointer must travel before a press becomes a drag, in pixels.
const DRAG_THRESHOLD: float = 5.0
## How near a place's handle the pointer must be to take it, in pixels.
const HANDLE_REACH: float = 12.0
## What positions are rounded to when written, so that a file does not fill with noise.
const PRECISION: float = 0.01
## Fields whose change stays inside the room. Anything else -- its walls, its sky, whether it
## is a building -- reaches its neighbours and the distant map, and only rebuilding the whole
## window puts that right.
const ROOM_FIELDS: Array[String] = ["props", "add", "hand", "remove", "place", "fingerprints", "suppress", "curated", "note", "server_id", "ways"]
## Fields that say where the room stands, how large and how high, which only laying the map out again
## puts right; the prop editor rebuilds the room's window only.
const LAYOUT_FIELDS: Array[String] = ["position", "local", "size", "elevation"]
## The ids whose changes carry a fingerprint of what they were made to: those the words, the
## readers and the accents number, which a change to the rules or the text can renumber.
const FINGERPRINTED: Array[String] = ["baked", "reading", "seed"]
## Where unsaved changes are kept against a crash. In the explorer's own user directory, which is
## always writable whatever the overlay file is, and which a crash does not touch.
const RECOVERY: String = "user://overlay-recovery.json"

## Items the editor adds to the explorer's room menu.
const ITEM_ADD_HERE: int = 101
const ITEM_REMOVE: int = 102
const ITEM_PIN: int = 103
const ITEM_UNPIN: int = 104
const ITEM_RESET: int = 105
const ITEM_SPOT_BASE: int = 120

## The explorer: its catalogue, overlay, window and camera rig.
var ctx: Contexts.EditorContext
var enabled: bool = false
var dirty: bool = false
## Whether the selected room's places are drawn, and can be taken hold of.
var show_places: bool = true
var history := UndoRedo.new()
## {"room": id}, with "item" -- a prop's id or a place's -- when one thing in it is selected.
var selection: Dictionary = {}
## Where "Add a prop here" was asked: {"room": id, "at": [east, north]}, or nothing.
var add_target: Dictionary = {}
## A press on the world, until it is released: where, and what was under it.
var press: Dictionary = {}
## While something is being dragged: what it is, its frame, and where it was taken hold of.
var drag: Dictionary = {}
## What the room menu was opened on, for the item chosen from it.
var context: Dictionary = {}
var marker := SelectionMarker.new()
var panel := OverlayEditorPanel.new()
var discard_dialog := ConfirmationDialog.new()
var _pending_discard: Callable
## How long after the last change the recovery file is written, in seconds: long enough that a
## drag or a run of key presses is one write, short enough that a crash loses next to nothing.
var recovery_delay: float = 2.0
## The recovery file in use, or "" to keep none: the explorer sets RECOVERY when it may keep state
## of its own, and a test run keeps its own file or none, never the one a real session left.
var recovery_path: String = ""
## The recovery file the dialog is offering: recovery_path, or the one kept aside by Later.
var _offered: String = ""
var _recovery_due: int = -1
var recovery_dialog := ConfirmationDialog.new()

func _init() -> void:
	name = "OverlayEditor"
	panel.editor = self
	panel.visible = false

## The editor's port to the explorer (Contexts.EditorContext); given before _ready() by whoever adds the editor.
func bind_contexts(contexts: Contexts) -> void:
	ctx = contexts.editor

func _ready() -> void:
	marker.name = "SelectionMarker"
	marker.visible = false
	# A Node3D under a plain Node places itself in world space, which is what the marks want.
	add_child(marker)
	discard_dialog.title = "Unsaved overlay changes"
	discard_dialog.ok_button_text = "Discard changes"
	discard_dialog.confirmed.connect(_on_discard_confirmed)
	add_child(discard_dialog)
	recovery_dialog.title = "Unsaved overlay changes were found"
	recovery_dialog.ok_button_text = "Restore changes"
	recovery_dialog.cancel_button_text = "Later"
	recovery_dialog.add_button("Discard them", true, "discard")
	recovery_dialog.confirmed.connect(func() -> void: restore_recovery())
	# Later keeps the changes out of the way of the ones this session is about to make, which
	# would otherwise be written over them two seconds after the first edit.
	recovery_dialog.canceled.connect(defer_recovery)
	recovery_dialog.custom_action.connect(func(action: StringName) -> void:
		if action == &"discard":
			discard_offered()
			recovery_dialog.hide())
	add_child(recovery_dialog)

func _notification(what: int) -> void:
	# UndoRedo is a plain Object and is not freed with the node that holds it.
	if what == NOTIFICATION_PREDELETE and history != null:
		history.free()
		history = null

func toggle() -> void:
	set_enabled(not enabled)

func set_enabled(on: bool) -> void:
	enabled = on
	panel.visible = on
	# A region's accents are scenery, passed over by the mouse in play; here they are named and
	# taken hold of like any prop, since this is where they are moved and taken out.
	PropTooltip.show_scenery = on
	if not on:
		press.clear()
		drag.clear()
		selection.clear()
		add_target.clear()
		marker.clear()
	elif selection.is_empty() and ready_to_edit():
		select(ctx.current())
	refresh()

## Whether the explorer has a world loaded to edit.
func ready_to_edit() -> bool:
	# Not while another overlay is being laid out to take this one's place (OverlayDocument.adopt_overlay()): a step
	# made now would be made to the overlay about to go.
	return ctx != null and ctx.catalogue() != null and not ctx.loading() and not ctx.current().is_empty() \
		and not ctx.busy()

func refresh() -> void:
	changed.emit()

## The panel's and the keys' undo, redo and save.
func run_panel(verb: String) -> void:
	match verb:
		"undo":
			undo()
		"redo":
			redo()
		"save":
			if str(ctx.overlay_path()).is_empty():
				save_as()
			else:
				ctx.save_overlay(str(ctx.overlay_path()))

# --- Input -------------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	# The release is read ahead of the GUI: a drag that ends over the panel or the transcript
	# must still end, and the GUI would otherwise take the release and leave it running.
	if not event is InputEventMouseButton:
		return
	var button := event as InputEventMouseButton
	if button.button_index == MOUSE_BUTTON_LEFT and not button.pressed and not press.is_empty():
		end_press(button.position)

func _unhandled_input(event: InputEvent) -> void:
	if not enabled or not ready_to_edit():
		return
	if event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		# Shift and the left button pan the view, which editing leaves alone.
		if button.button_index == MOUSE_BUTTON_LEFT and button.pressed and not button.shift_pressed:
			# A click on the world leaves any text field, as it does outside the editor.
			get_viewport().gui_release_focus()
			begin_press(button.position)
			get_viewport().set_input_as_handled()
		elif not drag.is_empty() and button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			turn_drag(TURN if button.button_index == MOUSE_BUTTON_WHEEL_UP else -TURN)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and not press.is_empty():
		var motion := event as InputEventMouseMotion
		if drag.is_empty() and motion.position.distance_to(press["point"]) >= DRAG_THRESHOLD:
			begin_drag()
		if not drag.is_empty():
			drag_to(motion.position, motion.ctrl_pressed)
			get_viewport().set_input_as_handled()

func _unhandled_key_input(event: InputEvent) -> void:
	if not enabled or not ready_to_edit():
		return
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	var handled: bool = true
	# As the typed commands, which the command line echoes: a key and a command never mean two things.
	# While the command line has the keys, Ctrl+Z is its own undo of what is typed there.
	if key.ctrl_pressed and key.keycode == KEY_Z:
		run_panel("redo" if key.shift_pressed else "undo")
	elif key.ctrl_pressed and key.keycode == KEY_Y:
		run_panel("redo")
	elif key.ctrl_pressed and key.keycode == KEY_S and not key.echo:
		run_panel("save")
	elif key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		handled = false
	elif key.keycode == KEY_DELETE and not key.echo:
		remove_selected()
	# By position rather than by label: on many layouts the brackets need AltGr, and the two
	# keys right of P are where a hand looks for them.
	elif key.physical_keycode == KEY_BRACKETLEFT:
		turn_selected(-(90.0 if key.shift_pressed else TURN))
	elif key.physical_keycode == KEY_BRACKETRIGHT:
		turn_selected(90.0 if key.shift_pressed else TURN)
	elif key.keycode == KEY_ESCAPE and not selection.is_empty():
		clear_selection()
	else:
		handled = false
	if handled:
		get_viewport().set_input_as_handled()

## Whether one of the panel's fields is being typed into. The keypad then types digits there
## rather than walking, as it does in the explorer's search field.
func editing_text() -> bool:
	if not is_inside_tree():
		return false
	var focus: Control = get_viewport().gui_get_focus_owner()
	return focus is LineEdit and (focus as LineEdit).is_editing() and panel.is_ancestor_of(focus)

## What is under a point on screen: the prop drawn there, then the selected room's places whose
## handles are near enough, nearest first. The prop comes first because it is what is seen; a
## place's handle is a small ring on the floor, and often under a prop -- a fountain stands on its
## quarter's slot.
##
## Several things can share a point -- the player's spot, the mobs' ring and the centre slot all
## start in the middle of the room, where a rug may lie -- so what is already selected is kept
## when it is among them, which is what lets a drag take hold of it, and `cycle` takes the next
## one instead, which is what a second click on the same point does.
func pick(point: Vector2, cycle: bool = false) -> Dictionary:
	var room: String = selected_room()
	var candidates: Array[Dictionary] = []
	var found: Dictionary = PropTooltip.pick(ctx.camera(), ctx.window().drawn_views(), point, [], true)
	if not found.is_empty() and not str(found["room"]).is_empty() and is_instance_valid(found["holder"]):
		var holder: Node3D = found["holder"]
		candidates.append({"room": str(found["room"]), "item": str(holder.get_meta("item", "")), "holder": holder})
	if show_places and ctx.window().view_of(room) != null:
		var view: MapRoomView = ctx.window().view_of(room)
		var near: Array[Array] = []
		for id: String in view.anchors:
			var at: Vector3 = view.to_global(RoomLayout.point(view.anchors[id]))
			if ctx.camera().is_position_behind(at):
				continue
			var distance: float = ctx.camera().unproject_position(at).distance_to(point)
			if distance < HANDLE_REACH:
				near.append([distance, id])
		near.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for pair: Array in near:
			candidates.append({"room": room, "item": str(pair[1])})
	if candidates.is_empty():
		return {}
	var current: int = -1
	for index: int in range(candidates.size()):
		if candidates[index]["room"] == room and candidates[index]["item"] == selected_item():
			current = index
	if current < 0:
		return candidates[0]
	return candidates[(current + 1) % candidates.size()] if cycle else candidates[current]

func begin_press(point: Vector2) -> void:
	press = {"point": point, "found": pick(point)}

## A press ends as a drag, or as a click selecting what was under it, or the room.
func end_press(point: Vector2) -> void:
	var ended: Dictionary = press
	press = {}
	if not drag.is_empty():
		finish_drag()
		return
	# A click, not a drag: the next of whatever shares the point, if something is selected there.
	var found: Dictionary = pick(point, true) if not ended.is_empty() else {}
	if not found.is_empty() and not str(found["item"]).is_empty():
		select(str(found["room"]), str(found["item"]))
		return
	var room: String = ctx.room_at_screen(point)
	if room.is_empty():
		clear_selection()
	else:
		select(room)

func begin_drag() -> void:
	var found: Dictionary = press.get("found", {})
	if found.is_empty() or ctx.window().view_of(str(found["room"])) == null:
		return
	var room: String = found["room"]
	var item: String = found["item"]
	var view: MapRoomView = ctx.window().view_of(room)
	var node: Node3D = null
	var start: Vector3
	var facing: float = 0.0
	if RoomLayout.is_place(item):
		start = RoomLayout.point(view.anchors[item])
		facing = float(view.anchors[item].get("facing", 0.0))
		# A stairwell is carried along while it is dragged, so the room shows where it will be.
		if item.begins_with("exit:") and view.stair_frames.has(item.trim_prefix("exit:")):
			node = view.stair_frames[item.trim_prefix("exit:")].get_parent() as Node3D
	else:
		node = found.get("holder")
		if node == null or not is_instance_valid(node) or not bool(node.get_meta("movable", true)):
			return
		start = node.position
		facing = Compass.bearing_of(node.rotation.y)
	# A way up or down stands on the room's ground (MapRoomView.ground, R.3 P2), at the land's scale in a mild miniature:
	# it is dragged, and its place written, in that frame.
	var frame: Node3D = RoomGroundFrame.ground_node(view) if item.begins_with("exit:") else view
	var grip: Variant = floor_point(ctx.camera(), frame, press["point"], start.y)
	if grip == null:
		return
	select(room, item)
	drag = {"room": room, "item": item, "node": node, "frame": frame, "start": start, "at": start,
		"facing": facing, "start_facing": facing, "offset": start - (grip as Vector3)}

func drag_to(point: Vector2, snap: bool) -> void:
	var start: Vector3 = drag["start"]
	var hit: Variant = floor_point(ctx.camera(), drag["frame"], point, start.y)
	if hit == null:
		return
	var target: Vector3 = (hit as Vector3) + (drag["offset"] as Vector3)
	if snap:
		target.x = snappedf(target.x, SNAP)
		target.z = snappedf(target.z, SNAP)
	target.x = clampf(target.x, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF)
	target.z = clampf(target.z, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF)
	target.y = start.y
	drag["at"] = target
	# Only what stands for the thing moves while the pointer does. The room is rebuilt once,
	# on release, from what the drag wrote.
	var node: Node3D = drag.get("node")
	if node != null and is_instance_valid(node):
		node.position = target

## Turns what is being dragged, which the wheel does while the button is held. A way down turns
## a quarter at a time, since its opening is cut square to the room.
func turn_drag(degrees: float) -> void:
	var item: String = drag["item"]
	var step: float = signf(degrees) * 90.0 if item == "exit:down" else degrees
	var facing: float = stepped(float(drag["facing"]), step)
	drag["facing"] = facing
	var node: Node3D = drag.get("node")
	if node == null or not is_instance_valid(node):
		return
	if item.begins_with("exit:"):
		node.rotation.y = RoomLayout.exit_turn(item.trim_prefix("exit:"), {"facing": facing})
	else:
		node.rotation.y = Compass.yaw_of(facing)

func finish_drag() -> void:
	var moved: bool = (drag["at"] as Vector3).distance_to(drag["start"]) > PRECISION \
		or absf(angle_difference(deg_to_rad(float(drag["facing"])), deg_to_rad(float(drag["start_facing"])))) > 0.001
	var room: String = drag["room"]
	var item: String = drag["item"]
	var placement: Dictionary = {"at": at_of(drag["at"]), "facing": snappedf(float(drag["facing"]), 0.1)}
	drag = {}
	if moved:
		place_item(room, item, placement, "Move the " + label_of(item))

## Where a point on screen meets a frame's floor -- the plane `height` above its origin, along
## its own up -- in that frame's coordinates, or null when the ray never reaches it.
static func floor_point(camera: Camera3D, frame: Node3D, screen: Vector2, height: float = 0.0) -> Variant:
	var origin: Vector3 = camera.project_ray_origin(screen)
	var direction: Vector3 = camera.project_ray_normal(screen)
	var up: Vector3 = frame.global_transform.basis.y.normalized()
	var plane := Plane(up, frame.global_transform * Vector3(0.0, height, 0.0))
	var hit: Variant = plane.intersects_ray(origin, direction)
	if hit == null:
		return null
	return frame.to_local(hit)

# --- Selection ---------------------------------------------------------------------------

func select(room: String, item: String = "") -> void:
	selection = {"room": room} if item.is_empty() else {"room": room, "item": item}
	if str(add_target.get("room", "")) != room:
		add_target.clear()
	refresh()

func clear_selection() -> void:
	selection.clear()
	add_target.clear()
	refresh()

func selected_room() -> String:
	return str(selection.get("room", ""))

func selected_item() -> String:
	return str(selection.get("item", ""))

## The room the panel acts on: the selection's, or else the one the character stands in.
func target_room() -> String:
	var room: String = selected_room()
	return room if not room.is_empty() else ctx.current()

## A room's props as items, from the overlay: id, name, origin, evidence and where they stand.
func items(room: String) -> Array[Dictionary]:
	return ctx.overlay().room_items(ctx.catalogue(), room)

func item_of(room: String, item: String) -> Dictionary:
	for candidate: Dictionary in items(room):
		if candidate["id"] == item:
			return candidate
	return {}

## A room's places by id, as the room was built with them, or as they would be if it was not.
func places(room: String) -> Dictionary:
	if ctx.window().view_of(room) != null:
		return ctx.window().view_of(room).anchors
	return RoomLayout.resolve(ctx.catalogue(), ctx.overlay(), room, [])

## The node standing for a prop in the current build, or null when its room is not built in
## detail or the prop found no place in it.
func holder_for(room: String, item: String) -> Node3D:
	if item.is_empty() or ctx.window().view_of(room) == null:
		return null
	var view: MapRoomView = ctx.window().view_of(room)
	if not view.has_node("Props"):
		return null
	for child: Node in view.get_node("Props").get_children():
		if str(child.get_meta("item", "")) == item:
			return child as Node3D
	return null

func selected_holder() -> Node3D:
	return holder_for(selected_room(), selected_item())

## What a thing is called in the panel and the undo history.
func label_of(item: String) -> String:
	if RoomLayout.is_place(item):
		match item:
			"exit:up": return "way up"
			"exit:down": return "way down"
			"spot:player": return "player's spot"
			"spot:mobs": return "mobs' ring"
			"spot:group": return "group's spot"
		if item.begins_with("spot:"):
			return item.trim_prefix("spot:") + "'s spot"
		return item.trim_prefix("slot:").replace(":", " ") + " slot"
	return RoomProps.kind_of(OverlaySchema.item_name(item)).replace("_", " ")

func facing_of(room: String, item: String) -> float:
	return float((places(room).get(item, {}) as Dictionary).get("facing", 0.0))

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"props.overlay_editor")
	process_frame_work(_delta)
	FrameBudget.end(&"props.overlay_editor")

func process_frame_work(_delta: float) -> void:
	# Before anything to do with editing: changes made with the editor closed -- Indoor / outdoor,
	# Keep room props -- are kept against a crash all the same.
	if _recovery_due >= 0 and Time.get_ticks_msec() >= _recovery_due:
		_recovery_due = -1
		write_recovery()
	if not enabled or not ready_to_edit() or selection.is_empty():
		marker.clear()
		return
	var room: String = selected_room()
	var item: String = selected_item()
	var view: MapRoomView = ctx.window().view_of(room)
	if view != null and show_places:
		var points: Array[Vector3] = []
		for id: String in view.anchors:
			points.append(view.to_global(RoomLayout.point(view.anchors[id])))
		marker.show_handles(points)
	else:
		marker.hide_handles()
	var holder: Node3D = selected_holder()
	if holder != null:
		marker.show_prop(holder, clampf(float(holder.get_meta("footprint", 0.5)) * holder.scale.x, 0.5, 7.5))
	elif view != null and RoomLayout.is_place(item) and view.anchors.has(item):
		var dragging: bool = str(drag.get("item", "")) == item
		var at: Vector3 = drag["at"] if dragging else RoomLayout.point(view.anchors[item])
		var facing: float = float(drag["facing"]) if dragging else facing_of(room, item)
		marker.show_place(view.to_global(at), Compass.yaw_of(facing))
	elif ctx.catalogue().rooms.has(room) and ctx.layout().frame_of(room) == ctx.window().active_frame \
			and ctx.layout().cell_of(room).z == ctx.window().horizon.level:
		marker.show_room(ctx.window().center(room))
	else:
		marker.clear()
		return
	if str(add_target.get("room", "")) == room and view != null:
		var at: Array = add_target["at"]
		marker.show_point(view.to_global(Vector3(float(at[0]), 0.0, -float(at[1]))))
	else:
		marker.hide_point()

# --- Changes -----------------------------------------------------------------------------

## A point in a room's frame as `at` is written: east and north, and height only when there is
## one, to PRECISION.
static func at_of(point: Vector3) -> Array:
	var at: Array = [tidy(point.x), tidy(-point.z)]
	if absf(point.y) > PRECISION:
		at.append(tidy(point.y))
	return at

## A coordinate as written: to PRECISION, and never a negative zero.
static func tidy(value: float) -> float:
	var rounded: float = snappedf(value, PRECISION)
	return 0.0 if is_zero_approx(rounded) else rounded

## A bearing turned by `degrees` and brought to the next whole step of that size, so that a
## turn from anywhere lands on the compass rather than keeping an odd starting angle.
static func stepped(bearing: float, degrees: float) -> float:
	return fposmod(snappedf(bearing + degrees, absf(degrees)), 360.0)

## Where a prop's node stands, as the fields an entry holds. The Props node it hangs from sits
## at its room's origin, so the node's own position is already in the room's frame. A chest the
## container view stood ahead of the player for as long as MUME lists it ("stood_for_view": the
## authored transform and the one it was given) counts where it was authored, unless a hand has
## moved it since.
static func placement_of(holder: Node3D) -> Dictionary:
	var stood: Variant = holder.get_meta("stood_for_view") if holder.has_meta("stood_for_view") else null
	if stood is Array and (stood as Array).size() == 2 and holder.transform.is_equal_approx(stood[1]):
		var authored: Transform3D = stood[0]
		return {"at": at_of(authored.origin),
			"facing": snappedf(Compass.bearing_of(authored.basis.get_rotation_quaternion().get_euler().y), 0.1)}
	return {"at": at_of(holder.position), "facing": snappedf(Compass.bearing_of(holder.rotation.y), 0.1)}

## Changes one room's entry, as one step that can be undone. `edit` is given the whole merged
## entry to change in place; what it leaves is written, and an empty entry resets the room.
func edit_room(room: String, label: String, edit: Callable, select_item: String = "") -> void:
	var before: Dictionary = ctx.overlay().room_entry(room)
	var after: Dictionary = before.duplicate(true)
	edit.call(after)
	for field: String in ["props", "hand", "remove", "place", "fingerprints", "add"]:
		# An emptied list the layers under the file do not have is noise; one they do have is
		# what says the file wants it empty, and stays.
		if after.has(field) and (after[field] as Variant).is_empty() and not ctx.overlay().base["rooms"].get(room, {}).has(field):
			after.erase(field)
	var server: String = str(ctx.catalogue().rooms[room]["server_id"])
	if not server.is_empty() and not after.is_empty():
		after["server_id"] = server
	commit(room, before, after, label, select_item)

## Makes a change to one room's entry, as one step on the undo stack. `before` and `after` are
## the whole merged entry; `select_item` is what is selected once it is done, "" the room.
func commit(room: String, before: Dictionary, after: Dictionary, label: String, select_item: String = "") -> void:
	if OverlayIO.same(before, after):
		return
	var restore: String = selected_item() if selected_room() == room else ""
	history.create_action(label)
	var step: EditStep = EditStep.of({"rooms": {room: {"before": before, "after": after}}, "spaces": {}})
	history.add_do_method(apply_step.bind(step, false, select_item))
	history.add_undo_method(apply_step.bind(step, true, restore))
	history.commit_action()
	set_dirty(true)

## Takes a step of room entries (EditStep) done or back, each room put in place as apply() does.
func apply_step(step: EditStep, back: bool, select_item: String) -> void:
	step.walk(back, {"rooms": func(room: String, entry: Dictionary) -> void: apply(room, entry, select_item)})

## Puts a room's entry in place and rebuilds what shows it. The doing and the undoing of every
## step both come through here. A change to where the room stands, its size or its height -- Reset room
## taking a hand's position off -- lays the map out again, which rebuilds the window once it is done:
## rebuilding the window alone left the room drawn where the old layout had it.
func apply(room: String, entry: Dictionary, select_item: String) -> void:
	var previous: Dictionary = ctx.overlay().room_entry(room)
	var names: Array[String] = ctx.overlay().room_props(ctx.catalogue(), room)
	ctx.overlay().set_room_entry(room, entry)
	if moves_room(previous, entry):
		ctx.window().rebuild_rooms([room])
	elif stays_in_room(previous, entry):
		names.append_array(ctx.overlay().room_props(ctx.catalogue(), room))
		ctx.window().rebuild_rooms(affected_rooms(room, names))
	else:
		ctx.window().reload_visuals()
	if enabled:
		selection = {"room": room, "item": select_item} if not select_item.is_empty() else {"room": room}
	ctx.room_changed(room)
	refresh()

## Whether two entries of a room differ in where it stands, how large it is or how high.
static func moves_room(a: Dictionary, b: Dictionary) -> bool:
	for field: String in LAYOUT_FIELDS:
		if a.has(field) != b.has(field) or (a.has(field) and not OverlayIO.same(a[field], b[field])):
			return true
	return false

static func stays_in_room(a: Dictionary, b: Dictionary) -> bool:
	for field: String in a:
		if not field in ROOM_FIELDS and (not b.has(field) or not OverlayIO.same(a[field], b[field])):
			return false
	for field: String in b:
		if not field in ROOM_FIELDS and not a.has(field):
			return false
	return true

## The room, and its neighbours too when a prop in it reaches across a side: a way through is
## built by one of the two rooms it stands between, and a deck takes the walls off its room.
func affected_rooms(room: String, names: Array[String]) -> Array[String]:
	var result: Array[String] = [room]
	var reaching: bool = false
	for name: String in names:
		if not RoomProps.side_of(name).is_empty() or MapOverlay.is_span(RoomProps.kind_of(name)):
			reaching = true
	if not reaching:
		return result
	for side: int in range(4):
		for neighbour: String in ctx.layout().beside(room, side):
			if not neighbour in result:
				result.append(neighbour)
	return result

## Where in a room's own lists an item a hand wrote is: which field, and which entry of it.
## Items the room's lists did not write -- the words', a reader's, a seeded accent, the room's
## places -- are nowhere in them, and are placed and removed by id instead.
static func written_at(entry: Dictionary, item: String) -> Array:
	var field: String = {"list": "props", "hand": "hand"}.get(OverlaySchema.item_list(item), "")
	if field.is_empty():
		return []
	var name: String = OverlaySchema.item_name(item)
	var ordinal: int = OverlaySchema.item_ordinal(item)
	var values: Array = entry.get(field, [])
	for index: int in range(values.size()):
		if str(MapOverlay.entry_of(values[index])["prop"]) != name:
			continue
		if ordinal == 0:
			return [field, index]
		ordinal -= 1
	return []

## Writes where a thing stands, or how large it is: in its own entry if a hand wrote it, and
## under the room's `place` by id if anything else put it there.
func place_item(room: String, item: String, placement: Dictionary, label: String) -> void:
	var print: String = print_of(room, item)
	edit_room(room, label, func(entry: Dictionary) -> void:
		var found: Array = written_at(entry, item)
		if not found.is_empty():
			var written: Dictionary = MapOverlay.entry_of(entry[found[0]][found[1]])
			written.merge(placement, true)
			entry[found[0]][found[1]] = MapOverlay.stored(written, "hand" if found[0] == "hand" else "")
			return
		var placed: Dictionary = (entry.get("place", {}) as Dictionary).duplicate(true)
		var at_item: Dictionary = (placed.get(item, {}) as Dictionary).duplicate(true)
		at_item.merge(placement, true)
		if is_equal_approx(float(at_item.get("scale", 1.0)), 1.0):
			at_item.erase("scale")
		placed[item] = at_item
		entry["place"] = placed
		stamp(entry, item, print)
	, item)

## The fingerprint of what an id names in a room now, for a change about to be made to it; "" for
## what needs none -- the room's places, and whatever the room's own lists hold.
func print_of(room: String, item: String) -> String:
	if not OverlaySchema.item_list(item) in FINGERPRINTED:
		return ""
	return str(item_of(room, item).get("print", ""))

## Records what a change was made to, so that a later change to the rules or the room's text that
## gives the id to something else is caught rather than applied to it.
static func stamp(entry: Dictionary, item: String, print: String) -> void:
	if print.is_empty():
		return
	var prints: Dictionary = (entry.get("fingerprints", {}) as Dictionary).duplicate(true)
	prints[item] = print
	entry["fingerprints"] = prints

## Forgets what a change was made to, once nothing in the entry refers to the id any more.
static func unstamp(entry: Dictionary, item: String) -> void:
	if (entry.get("place", {}) as Dictionary).has(item) or item in (entry.get("remove", []) as Array):
		return
	var prints: Dictionary = (entry.get("fingerprints", {}) as Dictionary).duplicate(true)
	if prints.erase(item):
		entry["fingerprints"] = prints

## Hands a thing back to whatever placed it before a hand did: the rules, a seeded accent's
## draw, or a place's default. Its size is kept.
func release_item(room: String, item: String) -> void:
	edit_room(room, "Let the rules place the " + label_of(item), func(entry: Dictionary) -> void:
		var found: Array = written_at(entry, item)
		if not found.is_empty():
			var written: Dictionary = MapOverlay.entry_of(entry[found[0]][found[1]])
			written.erase("at")
			written.erase("facing")
			entry[found[0]][found[1]] = MapOverlay.stored(written, "hand" if found[0] == "hand" else "")
			return
		var placed: Dictionary = (entry.get("place", {}) as Dictionary).duplicate(true)
		var at_item: Dictionary = (placed.get(item, {}) as Dictionary).duplicate(true)
		at_item.erase("at")
		at_item.erase("facing")
		if at_item.is_empty():
			placed.erase(item)
		else:
			placed[item] = at_item
		entry["place"] = placed
		unstamp(entry, item)
	, item)

## Takes a prop out of the room. One a hand wrote is taken out of the list it is in; anything
## else is named under `remove`, so that the room still says what earned it and that a hand
## took it out.
func remove_item(room: String, item: String) -> void:
	if RoomLayout.is_place(item) or item.is_empty():
		return
	var print: String = print_of(room, item)
	edit_room(room, "Remove the " + label_of(item), func(entry: Dictionary) -> void:
		var found: Array = written_at(entry, item)
		if not found.is_empty():
			var values: Array = (entry[found[0]] as Array).duplicate(true)
			values.remove_at(found[1])
			entry[found[0]] = values
		else:
			var removed: Array = (entry.get("remove", []) as Array).duplicate()
			if not item in removed:
				removed.append(item)
			entry["remove"] = removed
			stamp(entry, item, print)
		var placed: Dictionary = (entry.get("place", {}) as Dictionary).duplicate(true)
		if placed.erase(item):
			entry["place"] = placed
	)

## Adds a prop by hand, beside whatever else stands in the room: where "Add a prop here" was
## asked if it was, and otherwise wherever the rules find it room.
func add_prop(prop: String) -> void:
	var room: String = target_room()
	if room.is_empty() or not ctx.catalogue().rooms.has(room) or not OverlaySchema.valid_prop(prop):
		return
	var written: Dictionary = {"prop": prop}
	if str(add_target.get("room", "")) == room:
		var at: Array = add_target["at"]
		written["at"] = at.duplicate()
		# Facing the middle, as a landmark does, which also turns a wall piece set down beside
		# a wall away from it.
		var flat := Vector3(float(at[0]), 0.0, -float(at[1]))
		written["facing"] = snappedf(Compass.bearing_of(PropSlots.facing(-flat)), 0.1) if flat.length() > 0.01 else 0.0
	add_target.clear()
	var hand: Array = ctx.overlay().room_entry(room).get("hand", [])
	var ordinal: int = MapOverlay.names_in(hand).count(prop)
	edit_room(room, "Add " + RoomProps.kind_of(prop).replace("_", " "), func(entry: Dictionary) -> void:
		var values: Array = (entry.get("hand", []) as Array).duplicate(true)
		values.append(MapOverlay.stored(written, "hand"))
		entry["hand"] = values
		# Adding a kind the room suppresses means the hand wants it after all.
		if entry.has("suppress"):
			var kept: Array = []
			for suppressed: Variant in entry["suppress"]:
				if str(suppressed) != prop and str(suppressed) != RoomProps.kind_of(prop):
					kept.append(suppressed)
			entry["suppress"] = kept
	, "hand:%s#%d" % [prop, ordinal])

## Swaps what a prop is, keeping where it stands. One a hand wrote is changed where it is
## written; anything else is taken out and a hand's prop put in its place, because what it is
## is now a hand's decision and the room should say so.
func replace_item(room: String, item: String, prop: String) -> void:
	if RoomLayout.is_place(item) or not OverlaySchema.valid_prop(prop):
		return
	var current: Dictionary = item_of(room, item)
	if current.is_empty():
		return
	var holder: Node3D = holder_for(room, item)
	var entry_now: Dictionary = ctx.overlay().room_entry(room)
	var found: Array = written_at(entry_now, item)
	if not found.is_empty():
		var ordinal: int = 0
		var values: Array = entry_now[found[0]]
		for index: int in range(found[1]):
			if str(MapOverlay.entry_of(values[index])["prop"]) == prop:
				ordinal += 1
		var list: String = OverlaySchema.item_list(item)
		edit_room(room, "Replace the " + label_of(item), func(entry: Dictionary) -> void:
			var written: Dictionary = MapOverlay.entry_of(entry[found[0]][found[1]])
			written["prop"] = prop
			entry[found[0]][found[1]] = MapOverlay.stored(written, "hand" if found[0] == "hand" else "")
		, "%s:%s#%d" % [list, prop, ordinal])
		return
	var written: Dictionary = {"prop": prop}
	if holder != null and bool(holder.get_meta("movable", true)):
		written.merge(placement_of(holder), true)
	var hand: Array = entry_now.get("hand", [])
	var ordinal: int = MapOverlay.names_in(hand).count(prop)
	var print: String = print_of(room, item)
	edit_room(room, "Replace the " + label_of(item), func(entry: Dictionary) -> void:
		var removed: Array = (entry.get("remove", []) as Array).duplicate()
		if not item in removed:
			removed.append(item)
		entry["remove"] = removed
		stamp(entry, item, print)
		var values: Array = (entry.get("hand", []) as Array).duplicate(true)
		values.append(MapOverlay.stored(written, "hand"))
		entry["hand"] = values
	, "hand:%s#%d" % [prop, ordinal])

## Pins every prop in the room where it stands now, so that nothing in it moves again unless a
## hand moves it. Why each is there is left as it was.
func pin_all(room: String) -> void:
	var placements: Dictionary = {}
	var prints: Dictionary = {}
	for item: Dictionary in items(room):
		var holder: Node3D = holder_for(room, item["id"])
		if holder == null or not bool(holder.get_meta("movable", true)) or bool(item.get("by_hand", false)):
			continue
		placements[item["id"]] = placement_of(holder)
		prints[item["id"]] = str(item.get("print", "")) if OverlaySchema.item_list(item["id"]) in FINGERPRINTED else ""
	if placements.is_empty():
		return
	edit_room(room, "Pin everything in the room", func(entry: Dictionary) -> void:
		var placed: Dictionary = (entry.get("place", {}) as Dictionary).duplicate(true)
		for item: String in placements:
			var found: Array = written_at(entry, item)
			if not found.is_empty():
				var written: Dictionary = MapOverlay.entry_of(entry[found[0]][found[1]])
				written.merge(placements[item], true)
				entry[found[0]][found[1]] = MapOverlay.stored(written, "hand" if found[0] == "hand" else "")
			else:
				var at_item: Dictionary = (placed.get(item, {}) as Dictionary).duplicate(true)
				at_item.merge(placements[item], true)
				placed[item] = at_item
				stamp(entry, item, prints[item])
		entry["place"] = placed
	, selected_item() if selected_room() == room else "")

## Takes out the room's changes that no longer name what they were made to, so that nothing is
## left in the file waiting to land on the wrong prop.
func drop_stale(room: String) -> void:
	var stale: Array[Dictionary] = ctx.overlay().stale_edits(ctx.catalogue(), room)
	if stale.is_empty():
		return
	edit_room(room, "Drop changes that no longer match", func(entry: Dictionary) -> void:
		var placed: Dictionary = (entry.get("place", {}) as Dictionary).duplicate(true)
		var removed: Array = (entry.get("remove", []) as Array).duplicate()
		var prints: Dictionary = (entry.get("fingerprints", {}) as Dictionary).duplicate(true)
		for edit: Dictionary in stale:
			placed.erase(edit["id"])
			removed.erase(edit["id"])
			prints.erase(edit["id"])
		entry["place"] = placed
		entry["remove"] = removed
		entry["fingerprints"] = prints
	)

## Keeps the room's changes whose id now names something else, and applies them to it: a hand
## who looks and finds the change still right says so.
func adopt_stale(room: String) -> void:
	var changed_ids: Array[String] = []
	for edit: Dictionary in ctx.overlay().stale_edits(ctx.catalogue(), room):
		if edit["state"] == "changed":
			changed_ids.append(str(edit["id"]))
	if changed_ids.is_empty():
		return
	var now: Dictionary = {}
	for item: Dictionary in ctx.overlay().collect_items(ctx.catalogue(), room, ctx.overlay().resolve(ctx.catalogue(), room)):
		if str(item["id"]) in changed_ids:
			now[item["id"]] = str(item.get("print", ""))
	edit_room(room, "Keep changes on what they name now", func(entry: Dictionary) -> void:
		for item: String in now:
			stamp(entry, item, now[item])
	)

## Returns a room to what the layers under the edited file say about it.
func reset_room(room: String) -> void:
	if room.is_empty():
		return
	var before: Dictionary = ctx.overlay().room_entry(room)
	var under: Dictionary = (ctx.overlay().base["rooms"].get(room, {}) as Dictionary).duplicate(true)
	commit(room, before, under, "Reset the room", "")

# --- What the panel, the keys and the room menu share ---------------------------------------

func turn_selected(degrees: float) -> void:
	var room: String = selected_room()
	var item: String = selected_item()
	if item.is_empty():
		return
	if RoomLayout.is_place(item):
		var anchor: Dictionary = places(room).get(item, {})
		if anchor.is_empty():
			return
		# A way down turns a quarter at a time, since its opening is cut square to the room.
		var step: float = 90.0 if item == "exit:down" else degrees
		var facing: float = stepped(float(anchor.get("facing", 0.0)), signf(degrees) * absf(step))
		place_item(room, item, {"at": (anchor["at"] as Array).duplicate(), "facing": facing}, "Turn the " + label_of(item))
		return
	var holder: Node3D = selected_holder()
	if holder == null or not bool(holder.get_meta("movable", true)):
		return
	var placement: Dictionary = placement_of(holder)
	placement["facing"] = stepped(float(placement["facing"]), degrees)
	place_item(room, item, placement, "Turn the " + label_of(item))

## Says by hand what a room's way up or down is -- one of RoomWays.KINDS -- or, with "", hands it
## back to the room's words. The room is rebuilt with the way in its new shape, standing where
## that kind stands by default unless a hand has placed it.
func set_way(room: String, direction: String, kind: String) -> void:
	if room.is_empty() or not direction in ["up", "down"] or not (kind.is_empty() or kind in RoomWays.KINDS):
		return
	var label: String = ("Let the words say what the %s is" % label_of("exit:" + direction)) if kind.is_empty() \
		else "Make the %s a %s" % [label_of("exit:" + direction), str(RoomWays.TITLES.get(kind, kind))]
	edit_room(room, label, func(entry: Dictionary) -> void:
		var ways: Dictionary = (entry.get("ways", {}) as Dictionary).duplicate(true)
		if kind.is_empty():
			ways.erase(direction)
		else:
			ways[direction] = kind
		if ways.is_empty():
			entry.erase("ways")
		else:
			entry["ways"] = ways
	, "exit:" + direction)

## Places the selected thing exactly, from the panel's fields.
func set_placement(east: float, north: float, facing: float) -> void:
	var room: String = selected_room()
	var item: String = selected_item()
	if item.is_empty():
		return
	var at: Array = [tidy(clampf(east, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF)),
		tidy(clampf(north, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF))]
	var current: Dictionary = places(room).get(item, {}) if RoomLayout.is_place(item) else item_of(room, item)
	var existing: Array = current.get("at", [])
	if existing.size() > 2:
		at.append(existing[2])
	if item == "exit:down":
		facing = snappedf(facing, 90.0)
	place_item(room, item, {"at": at, "facing": fposmod(snappedf(facing, 0.1), 360.0)}, "Place the " + label_of(item))

## Draws the selected prop larger or smaller, wherever it stands.
func set_scale(value: float) -> void:
	var item: String = selected_item()
	if item.is_empty() or RoomLayout.is_place(item):
		return
	place_item(selected_room(), item, {"scale": snappedf(clampf(value, 0.25, 4.0), 0.01)}, "Scale the " + label_of(item))

## Pins the selected prop where it happens to stand, so that the rules no longer move it.
func pin_selected() -> void:
	var holder: Node3D = selected_holder()
	if holder != null and bool(holder.get_meta("movable", true)):
		place_item(selected_room(), selected_item(), placement_of(holder), "Pin the " + label_of(selected_item()))

func unpin_selected() -> void:
	if not selected_item().is_empty():
		release_item(selected_room(), selected_item())

func remove_selected() -> void:
	remove_item(selected_room(), selected_item())

func replace_selected(prop: String) -> void:
	replace_item(selected_room(), selected_item(), prop)

func undo() -> void:
	if history.has_undo():
		history.undo()
		set_dirty(true)

func redo() -> void:
	if history.has_redo():
		history.redo()
		set_dirty(true)

func set_dirty(value: bool) -> void:
	dirty = value
	if dirty:
		_recovery_due = Time.get_ticks_msec() + int(recovery_delay * 1000.0)
	refresh()

func mark_saved() -> void:
	set_dirty(false)
	_recovery_due = -1
	clear_recovery()

## Writes the edited file's layer as it now stands to RECOVERY, with the overlay and map it was
## made to and when. The same layer a save would write, so restoring it is loading it.
func write_recovery() -> Error:
	if recovery_path.is_empty() or not dirty or ctx == null or ctx.overlay() == null:
		return OK
	var file: Dictionary = OverlayIO.saved(ctx.overlay())["file"]
	file["recovery"] = {"overlay": str(ctx.overlay_path()), "map": str(ctx.map_path()),
		"written": Time.get_datetime_string_from_system(false, true)}
	return AtomicFile.write_text(recovery_path, OverlayIO.layout(file))

func clear_recovery() -> void:
	if not recovery_path.is_empty() and FileAccess.file_exists(recovery_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(recovery_path))

## Where changes put aside with Later are kept, beside the recovery file.
func deferred_path() -> String:
	return "" if recovery_path.is_empty() else recovery_path.get_basename() + "-later.json"

## What a recovery file says about itself, or nothing when there is none worth offering.
func recovery_info(file: String = "") -> Dictionary:
	var source: String = recovery_path if file.is_empty() else file
	if source.is_empty() or not FileAccess.file_exists(source):
		return {}
	var parsed: Variant = JsonFile.read(source)
	if not parsed is Dictionary or not (parsed as Dictionary).get("recovery") is Dictionary:
		return {}
	return parsed["recovery"]

## Offers back what a crash left unsaved, when it was made to the overlay now open: the latest
## session's first, then any put aside with Later. Changes made to another file are kept for when
## that one is opened.
func offer_recovery() -> bool:
	for file: String in [recovery_path, deferred_path()]:
		var info: Dictionary = recovery_info(file)
		if info.is_empty() or str(info.get("overlay", "")) != str(ctx.overlay_path()):
			continue
		_offered = file
		recovery_dialog.dialog_text = "Changes to %s from %s were never saved.\nRestore them? Later keeps them for next time." % [
			str(ctx.overlay_path()).get_file(), str(info.get("written", "an earlier session"))]
		recovery_dialog.popup_centered()
		return true
	return false

## Puts the offered changes aside, where this session's own will not be written over them.
func defer_recovery() -> void:
	if _offered == recovery_path and not recovery_path.is_empty() and FileAccess.file_exists(recovery_path):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(recovery_path), ProjectSettings.globalize_path(deferred_path()))
	_offered = ""

func discard_offered() -> void:
	if not _offered.is_empty() and FileAccess.file_exists(_offered):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_offered))
	_offered = ""

## Lays the recovered changes over the shipped layers in place of the file's saved ones. They stay
## unsaved -- the file on disk is untouched until the next save -- and stay kept against another
## crash until then.
func restore_recovery() -> bool:
	var source: String = _offered if not _offered.is_empty() else recovery_path
	var candidate := MapOverlay.new()
	candidate.seeding = RoomSeeding.seeded_items
	if not OverlayIO.load_files(candidate, OverlayIO.stack(source), ctx.catalogue()):
		ctx.set_notice("The recovered changes could not be read: " + candidate.error)
		return false
	_offered = ""
	# Laid out on a thread and taken up frames later on the real map (OverlayDocument.adopt_overlay()): the file it came
	# from is deleted only once the changes are in this session, so that a crash meanwhile still finds them.
	ctx.adopt_overlay(candidate, func(done: bool, _stale: Dictionary) -> void:
		if not done:
			return
		# What was restored now lives in this session, and is kept in the recovery file from here on.
		if source != recovery_path and FileAccess.file_exists(source):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(source))
		set_dirty(true)
		ctx.set_notice("Restored the changes that were never saved. Save the overlay to keep them."))
	return true

## Forgets every step. Called when the overlay they were made to has been replaced.
func forget() -> void:
	history.clear_history()
	press.clear()
	drag.clear()
	add_target.clear()
	selection.clear()
	marker.clear()
	dirty = false
	_recovery_due = -1
	if enabled and ready_to_edit():
		selection = {"room": ctx.current()}
	refresh()

## Saves to the overlay file already open, or asks where when there is none.
func save() -> void:
	if str(ctx.overlay_path()).is_empty():
		save_as()
	else:
		ctx.save_overlay(str(ctx.overlay_path()))

func save_as() -> void:
	ctx.popup_save_picker()

## Runs `action` straight away when nothing is unsaved, and otherwise asks first.
func confirm_discard(action: Callable, what: String) -> void:
	if not dirty:
		action.call()
		return
	_pending_discard = action
	# FEAT.438 slice 4: the confirmation names the file and the action, on its button too.
	var named: String = str(ctx.overlay_path()).get_file() if ctx != null and not str(ctx.overlay_path()).is_empty() else "The overlay"
	discard_dialog.dialog_text = "%s has changes that are not saved.\nDiscard them and %s?" % [named, what]
	discard_dialog.ok_button_text = "Discard and %s" % what
	discard_dialog.popup_centered()

func _on_discard_confirmed() -> void:
	var action: Callable = _pending_discard
	_pending_discard = Callable()
	set_dirty(false)
	_recovery_due = -1
	clear_recovery()
	if action.is_valid():
		action.call()

## Marks a point on the floor under the pointer for the next prop added there.
func mark_add_point(room: String, point: Vector2) -> bool:
	if ctx.window().view_of(room) == null:
		return false
	var hit: Variant = floor_point(ctx.camera(), ctx.window().view_of(room), point)
	if hit == null:
		return false
	var local: Vector3 = hit
	select(room)
	add_target = {"room": room, "at": at_of(Vector3(clampf(local.x, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF), 0.0,
		clampf(local.z, -OverlaySchema.ROOM_HALF, OverlaySchema.ROOM_HALF)))}
	refresh()
	return true

## The items the explorer's room menu gains while editing, for the room and whatever is under
## the pointer, as [id, label] pairs.
func context_items(point: Vector2, room: String) -> Array[Array]:
	var result: Array[Array] = []
	if not enabled or room.is_empty():
		return result
	var found: Dictionary = pick(point)
	var item: String = str(found.get("item", "")) if str(found.get("room", "")) == room else ""
	var floor_hit: Variant = floor_point(ctx.camera(), ctx.window().view_of(room), point) if ctx.window().view_of(room) != null else null
	context = {"room": room, "point": point, "item": item, "floor": floor_hit}
	if ctx.window().view_of(room) != null:
		result.append([ITEM_ADD_HERE, "Add a prop here…"])
	if not item.is_empty():
		var name: String = label_of(item)
		if not RoomLayout.is_place(item):
			result.append([ITEM_REMOVE, "Remove the " + name])
		var by_hand: bool = bool(places(room).get(item, {}).get("by_hand", false)) if RoomLayout.is_place(item) \
			else bool(item_of(room, item).get("by_hand", false))
		if by_hand:
			result.append([ITEM_UNPIN, "Put the %s back where it was" % name if RoomLayout.is_place(item) else "Let the rules place the " + name])
		elif not RoomLayout.is_place(item):
			result.append([ITEM_PIN, "Pin the %s where it stands" % name])
	if floor_hit != null:
		# The spots people stand on, set to the point under the pointer.
		var spots: Array[String] = RoomLayout.SPOTS.duplicate()
		spots.append_array(RoomLayout.ROLES)
		for index: int in range(spots.size()):
			result.append([ITEM_SPOT_BASE + index, "Set the %s here" % label_of("spot:" + spots[index])])
	if ctx.overlay().edits_room(room):
		result.append([ITEM_RESET, "Reset this room's overlay entry"])
	return result

func context_action(id: int) -> void:
	var room: String = str(context.get("room", ""))
	var item: String = str(context.get("item", ""))
	if room.is_empty():
		return
	match id:
		ITEM_ADD_HERE:
			if mark_add_point(room, context["point"]):
				panel.focus_filter()
		ITEM_REMOVE:
			select(room, item)
			remove_selected()
		ITEM_PIN:
			select(room, item)
			pin_selected()
		ITEM_UNPIN:
			select(room, item)
			unpin_selected()
		ITEM_RESET:
			reset_room(room)
		_:
			var spots: Array[String] = RoomLayout.SPOTS.duplicate()
			spots.append_array(RoomLayout.ROLES)
			var index: int = id - ITEM_SPOT_BASE
			if index >= 0 and index < spots.size() and context.get("floor") != null:
				var spot: String = "spot:" + spots[index]
				place_item(room, spot, {"at": at_of(context["floor"]), "facing": facing_of(room, spot)}, "Set the " + label_of(spot))
