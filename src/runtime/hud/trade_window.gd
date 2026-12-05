extends PanelContainer


signal closed

var state: TradeState = null
var title := HudStyle.label("", HudStyle.WINDOW_SIZE, &"title")
var close_button := Button.new()
var column := VBoxContainer.new()
var words := HudStyle.label("", HudStyle.BODY_SIZE, &"text")
var status := ActionReceipt.new(HudStyle.TINY_SIZE)
var receipts: Dictionary[String, ActionReceipt] = {}
const QUOTES: PackedStringArray = ["inn.offer", "shop.value"]
var cancel_button: Button = small_button("Cancel", HudStyle.TINY_SIZE)
var head_row: HBoxContainer
var words_reserved: bool = false
var mine: Dictionary = {}
var _asking: bool = false
var foot: HBoxContainer = null

func _init() -> void:
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "CloseButton"
	head_row = HudStyle.window_head(title, func() -> void: closed.emit(), [], close_button)
	column.add_child(head_row)

func add_footer(buttons: Array[Button] = [], left: Array[Control] = []) -> HBoxContainer:
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.y = ThemeDB.fallback_font.get_height(HudStyle.BODY_SIZE) * 2.0 if words_reserved else 0.0
	words.visible = words_reserved
	column.add_child(words)
	foot = HudStyle.window_foot(buttons)
	column.add_child(foot)
	status.name = "Status"
	status.settled.connect(update_buttons)
	cancel_button.name = "CancelButton"
	cancel_button.visible = false
	cancel_button.pressed.connect(func() -> void:
		if state != null and not state.current.is_empty() and mine.has(state.current):
			state.cancel(state.current))
	var parts: Array[Control] = [status]
	parts.append_array(left)
	var at: int = 0
	for part: Control in parts:
		foot.add_child(part)
		foot.move_child(part, at)
		at += 1
	foot.add_child(cancel_button)
	foot.move_child(cancel_button, foot.get_node("Gap").get_index() + 1)
	return foot

func bind(trade_state: TradeState) -> void:
	state = trade_state
	state.operation_changed.connect(on_operation)
	state.support_changed.connect(update_buttons)
	update_buttons()

func update_buttons() -> void:
	pass

const NO_TRADE: String = "MMapper does not trade yet"

func enable(button: Button, action: String, ok: bool = true) -> void:
	button.disabled = not ok or state == null or not state.offers(action) or pending()
	button.tooltip_text = NO_TRADE if state != null and not state.supported else ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		on_shown()
	elif what == NOTIFICATION_PREDELETE:
		for part: Node in [words, status, cancel_button]:
			if is_instance_valid(part) and part.get_parent() == null:
				part.free()

func on_shown() -> void:
	say_support()
	update_buttons()

func add_receipt(actions: PackedStringArray, size: int = HudStyle.TINY_SIZE) -> ActionReceipt:
	var receipt := ActionReceipt.new(size)
	receipt.name = "Receipt_" + actions[0].replace(".", "_")
	receipt.settled.connect(update_buttons)
	for action: String in actions:
		receipts[action] = receipt
	return receipt

func receipt_for(action: String) -> ActionReceipt:
	return receipts.get(action, status)

func pending() -> bool:
	if status.is_pending():
		return true
	for action: String in receipts:
		if receipts[action].is_pending():
			return true
	return false

func say_support() -> void:
	if state != null and not state.supported:
		say("MMapper does not trade yet, so nothing can be asked from here.")

func ask(action: String, args: Dictionary = {}, auto_source: String = "", said: String = "") -> String:
	if state == null:
		return ""
	_asking = true
	var id: String = state.request(action, args, auto_source, said)
	_asking = false
	if not id.is_empty():
		mine[id] = true
	return id

func on_operation(op: Dictionary) -> void:
	var id: String = str(op.get("id", ""))
	if not (mine.has(id) or _asking):
		return
	var action: String = str(op.get("action", ""))
	var what: String = TradeState.label_of(action)
	what = what.left(1).to_upper() + what.substr(1)
	var how: String = str(op.get("status", ""))
	var reason: String = str(op.get("reason", "")) if op.get("reason") != null else ""
	var lines: Variant = op.get("text", [])
	var mume_said: String = str((lines as Array).back()).strip_edges() if lines is Array and not (lines as Array).is_empty() else ""
	var receipt: ActionReceipt = receipt_for(action)
	var step: int = TradeState.whole(op.get("step", -1))
	var steps: int = TradeState.whole(op.get("steps", -1))
	if bool(op.get("local", false)):
		(status if receipt.is_pending() else receipt).refused(reason)
		update_buttons()
		return
	match how:
		"sent":
			receipt.pending("%s: asked MMapper…" % what)
		"running":
			receipt.pending("%s: running%s…" % [what, (" (step %d of %d)" % [step, steps]) if step > 0 and steps > 1 else ""])
		"done":
			report_done(op, receipt, what)
		"cancelled":
			receipt.note("%s: cancelled." % what)
		"refused" when TradeState.is_unsupported(op):
			receipt.refused("%s: not yet — MMapper does not do it yet." % what)
		_:
			var why: String = mume_said if not mume_said.is_empty() else reason
			var line: String = "%s: %s%s" % [what, how, (" — " + why) if not why.is_empty() else "."]
			if step > 1 and steps > 1:
				receipt.partial("%s: %d of %d went; stopped%s" % [what, step - 1, steps, (" — " + why) if not why.is_empty() else "."])
			else:
				receipt.refused(line)
	cancel_button.visible = how in ["sent", "running"] and not bool(op.get("cancelling", false))
	if how == "done":
		operation_done(op)
	update_buttons()

func report_done(op: Dictionary, receipt: ActionReceipt, what: String) -> void:
	if str(op.get("action", "")) in QUOTES:
		receipt.quote("%s: quoted; %s" % [what, "nothing is rented yet." if str(op.get("action", "")) == "inn.offer" else "nothing is sold yet."])
	else:
		receipt.done("%s: done." % what)

func operation_done(_op: Dictionary) -> void:
	pass

func say(text: String, colour: Color = HudStyle.ink(null, &"text_dim")) -> void:
	if colour == HudStyle.ink(null, &"warning"):
		status.refused(text)
	else:
		status.note(text)

func keeper_said(keeper: String, text: String, refused: bool = false) -> void:
	if text.is_empty():
		return
	words.text = "%s: '%s'" % [keeper, text] if not keeper.is_empty() else text
	words.add_theme_color_override("font_color", HudStyle.ink(null, &"warning") if refused else HudStyle.ink(null, &"text"))
	words.visible = true

func reset_footer() -> void:
	words.text = ""
	words.visible = words_reserved
	say("")
	for action: String in receipts:
		receipts[action].clear()
	cancel_button.visible = false

static func small_button(text: String, size: int = HudStyle.SMALL_SIZE, role: StringName = &"") -> Button:
	return HudStyle.window_button(null, text, role, Callable(), size)

static func search_field(hint: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.clear_button_enabled = true
	field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	return field

static func table(columns: int, tree: Tree = null) -> Tree:
	if tree == null:
		tree = Tree.new()
	tree.columns = columns
	tree.hide_root = true
	tree.column_titles_visible = true
	tree.select_mode = Tree.SELECT_ROW
	tree.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	tree.add_theme_font_size_override("title_button_font_size", HudStyle.TINY_SIZE)
	tree.add_theme_color_override("font_color", HudStyle.ink(null, &"text"))
	HudStyle.keep_keys_away(tree)
	return tree
