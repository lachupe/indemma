class_name DialogStack
extends RefCounted


const GROUP: StringName = &"input_dialogs"
const WINDOW_LAYER: StringName = &"window_layer"
const CLOSE: StringName = &"dialog_close"
const OPENED: StringName = &"dialog_opened"
const IS_OPEN: StringName = &"dialog_is_open"

const COUNT: StringName = &"dialog_opened_count"
const KEEPS_LOOK: StringName = &"dialog_keeps_look"

static func join(node: Control, close: Callable, is_open: Callable = Callable()) -> void:
	if node == null:
		return
	node.set_meta(CLOSE, close)
	if is_open.is_valid():
		node.set_meta(IS_OPEN, is_open)
	if node.is_in_group(GROUP):
		return
	node.add_to_group(GROUP)
	node.set_meta(OPENED, next() if open_now(node) else 0)
	node.visibility_changed.connect(func() -> void:
		if node.visible:
			raise(node))

static func swallows_letters(key: InputEventKey) -> bool:
	return key != null and key.keycode >= KEY_A and key.keycode <= KEY_Z and not key.ctrl_pressed and not key.meta_pressed

static func raise(node: Control) -> void:
	if node == null:
		return
	node.set_meta(OPENED, next())
	var on_layer: Node = layer_child(node)
	if on_layer != null:
		on_layer.get_parent().move_child(on_layer, -1)

static func layer_child(node: Node) -> Node:
	var up: Node = node
	while up != null and up.get_parent() != null:
		if up.get_parent().is_in_group(WINDOW_LAYER):
			return up
		up = up.get_parent()
	return null

static func opened_at(node: Control) -> int:
	return int(node.get_meta(OPENED, 0)) if node != null else 0

static func next() -> int:
	var loop: MainLoop = Engine.get_main_loop()
	var count: int = int(loop.get_meta(COUNT, 0)) + 1
	loop.set_meta(COUNT, count)
	return count

static func open_now(node: Control) -> bool:
	if not is_instance_valid(node) or not node.is_inside_tree() or not node.is_visible_in_tree():
		return false
	var asked: Variant = node.get_meta(IS_OPEN, Callable())
	return bool((asked as Callable).call()) if asked is Callable and (asked as Callable).is_valid() else true

static func open_dialogs(tree: SceneTree) -> Array[Control]:
	var found: Array[Control] = []
	if tree == null:
		return found
	for node: Node in tree.get_nodes_in_group(GROUP):
		var control := node as Control
		if control != null and open_now(control):
			if int(control.get_meta(OPENED, 0)) == 0:
				control.set_meta(OPENED, next())
			found.append(control)
	found.sort_custom(func(a: Control, b: Control) -> bool: return int(a.get_meta(OPENED, 0)) < int(b.get_meta(OPENED, 0)))
	return found

static func top(tree: SceneTree) -> Control:
	var found: Array[Control] = open_dialogs(tree)
	return found[found.size() - 1] if not found.is_empty() else null

static func close_top(tree: SceneTree) -> bool:
	var dialog: Control = top(tree)
	if dialog == null:
		return false
	var close: Variant = dialog.get_meta(CLOSE, Callable())
	if close is Callable and (close as Callable).is_valid():
		(close as Callable).call()
	else:
		dialog.hide()
	return true

static func needs_pointer(tree: SceneTree) -> bool:
	for dialog: Control in open_dialogs(tree):
		if not bool(dialog.get_meta(KEEPS_LOOK, false)):
			return true
	return false
