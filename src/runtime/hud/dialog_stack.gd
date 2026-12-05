class_name DialogStack
extends RefCounted

# The open dialogs, top-most last (CONTEXT.md: Close dialog, Input context; TODO 9.7, 9.11). The one Command Close
# dialog asks here for the top-most open dialog and closes it, whichever it is, instead of each window reading Escape
# for itself. A dialog joins once (join()) with how it closes; the order is that of their opening, read from
# visibility_changed, or raise() for one shown again while already up (FIX.233). A dialog that is up but not yet
# seen opening (made and shown before it joined) counts as the most recent when first found. Each Close dialog
# closes only the top-most; the one below is then the top, and Escape is its.

const GROUP: StringName = &"input_dialogs"
## The group of the layer the windows stand on (Hud.ensure_popup_layer()): raise() draws a window last on it.
const WINDOW_LAYER: StringName = &"window_layer"
const CLOSE: StringName = &"dialog_close"
const OPENED: StringName = &"dialog_opened"
const IS_OPEN: StringName = &"dialog_is_open"

## The opening count, kept on the main loop (the tree): a dialog's OPENED is the count at its last opening, so that
## two opened in one tick keep their order (a clock read could tie).
const COUNT: StringName = &"dialog_opened_count"
## Set on a dialog that stays open while the view looks (the character sheet, 2026-09-30: glanced at while looking
## around; Escape frees the pointer first). Others free the pointer while they are open (FIX.677).
const KEEPS_LOOK: StringName = &"dialog_keeps_look"

## Makes `node` a dialog that Close dialog can close: `close` is Callable() -> Variant, which closes it (or steps back
## within it: the profile screen's Back); `is_open`, Callable() -> bool, when "visible in the tree" is not the same as
## open (a card that hides itself by other means). Joining twice only updates the callables.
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

## Whether `key` is a bare letter (A-Z, no Ctrl or Meta): an open window that takes the keyboard (the inventory, the sheet, the
## trade windows) swallows these so the play keys on the letters do not also run under it. The one guard they share.
static func swallows_letters(key: InputEventKey) -> bool:
	return key != null and key.keycode >= KEY_A and key.keycode <= KEY_Z and not key.ctrl_pressed and not key.meta_pressed

## Puts `node` on top, as if just opened: the newest for Close dialog, and drawn over every other window (FIX.920; the
## user, 2026-12-03: "bug report is hidden behind other dialogs, same will happen with tell and others"). The one owner
## of which window is in front: a dialog that opens (join()'s visibility_changed), every window Hud.add_popup() took in
## as it shows (WindowPlace.take()), the prompt field (a tell, the bug report's question: PromptField.come_forward())
## and a window shown again while already up (a new examine in the examine card, a trade window brought forward) all
## come here; nothing else reorders the window layer. tests/window_front_rule.gd (in tests/window_region_smoke.gd) holds the rule for every window kind.
static func raise(node: Control) -> void:
	if node == null:
		return
	node.set_meta(OPENED, next())
	var on_layer: Node = layer_child(node)
	if on_layer != null:
		on_layer.get_parent().move_child(on_layer, -1)

## The node of `node`'s line that stands directly on a window layer (WINDOW_LAYER: the HUD's popup layer): the window
## itself or its host. Null for a node on no window layer (a part of the HUD's bars), which raise() leaves where it is.
static func layer_child(node: Node) -> Node:
	var up: Node = node
	while up != null and up.get_parent() != null:
		if up.get_parent().is_in_group(WINDOW_LAYER):
			return up
		up = up.get_parent()
	return null

## When `node` last opened, on the opening count (0 for never seen open).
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

## The open dialogs of a tree, top-most last.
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

## Close dialog: closes the top-most open dialog. False when none is open.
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

## Whether an open dialog needs the pointer free (FIX.677): any but those marked KEEPS_LOOK.
static func needs_pointer(tree: SceneTree) -> bool:
	for dialog: Control in open_dialogs(tree):
		if not bool(dialog.get_meta(KEEPS_LOOK, false)):
			return true
	return false
