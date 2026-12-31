@abstract
extends PanelContainer

# What the shop, guild, inn and trophies windows share (docs/current/session-and-protocol.md, "The protocol"):
# the window frame (HudStyle.window_head(): a title and the "×"), small HudStyle text, and at the bottom
# the keeper's last words, then the window's foot (HudStyle.window_foot(), docs/current/ui-style.md 8.1): the status
# line for the request this window made at its left; at its right Cancel while MMapper runs it, then the window's
# buttons, the primary rightmost (add_footer()). Each window names its size class (WindowPlace.fit(), guide 8.2). The
# status line is an ActionReceipt (FEAT.433), and a window may stand a receipt of its own beside an action
# (add_receipt(): the shop's Buy and Sell, the inn's foot): a request's pending, done, quote, partial or refused state
# goes to its action's receipt, else to the status line; only that action's button waits. A window asks
# through ask(), which is TradeState.request(); it never sends a
# MUME command itself, never runs steps and never answers a pager -- MMapper does. Nothing here
# takes the keyboard (HudStyle.keep_keys_away) except the search fields, which must be typed in.
#
# The buttons that ask for something stay in their place, disabled with the reason as their tooltip, while MMapper does
# not say `trade` in its session state (guide 7.2 c: the window keeps its shape; the status line says why), and one whose
# action MMapper refused as "unsupported" stays disabled (TradeState.offers()).
#
# A window is dressed whenever it shows (on_shown(), from NOTIFICATION_VISIBILITY_CHANGED), not only by its open
# function: its head, its foot and its list's empty-state line are there in every state, however it was shown.

signal closed

var state: TradeState = null
var title := HudStyle.label("", HudStyle.WINDOW_SIZE, &"title")
## Made here, as every subclass shows it; a Button.new() in its place, replaced in _init(), was never freed.
var close_button := Button.new()
var column := VBoxContainer.new()
## The keeper's last words (the tell) or refusal, at the reading size (FIX.456: they are where the keeper's whole reply
## goes, FIX.363), and the status of this window's request.
var words := HudStyle.label("", HudStyle.BODY_SIZE, &"text")
var status := ActionReceipt.new(HudStyle.TINY_SIZE)
## The receipts beside actions, by action (add_receipt()); an action not here reports on the status line.
var receipts: Dictionary[String, ActionReceipt] = {}
## Actions whose answer is a quote, never a completed action (the inn's offer is not its rent; a keeper's value).
const QUOTES: PackedStringArray = ["inn.offer", "shop.value"]
var cancel_button: Button = small_button("Cancel", HudStyle.TINY_SIZE)
## The head (HudStyle.window_head()).
var head_row: HBoxContainer
## Whether the keeper's words keep their place (two lines) while empty, so that the window does not grow when the first reply
## comes (the shop: FIX.456); the other windows show the line only once there are words.
var words_reserved: bool = false
## The ids of the requests this window made.
var mine: Dictionary = {}
var asked: Dictionary[String, Dictionary] = {}
var _newest: Dictionary[ActionReceipt, int] = {}
var _asking: bool = false
## The window's foot (add_footer()): the status line at the left, Cancel and the window's buttons at the right.
var foot: HBoxContainer = null

func _init() -> void:
	HeldNodes.own(self)
	visible = false
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	column.add_theme_constant_override("separation", HudStyle.GAP_GROUP)
	add_child(column)
	close_button.name = "CloseButton"
	head_row = HudStyle.window_head(title, func() -> void: closed.emit(), [], close_button)
	column.add_child(head_row)

## Adds the keeper's words and the window's foot under what the window put in `column`: the status line at the foot's
## left, then `left` (a receipt or a field of the window's own), then Cancel and `buttons` right-aligned, the primary
## last (HudStyle.window_foot(), guide 5.4 and 8.1). The one foot of every trade window.
func add_footer(buttons: Array[Button] = [], left: Array[Control] = [], destructive: Array[Button] = []) -> HBoxContainer:
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.y = ThemeDB.fallback_font.get_height(HudStyle.BODY_SIZE) * 2.0 if words_reserved else 0.0
	words.visible = words_reserved
	column.add_child(words)
	foot = HudStyle.window_foot(buttons, destructive)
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
	# Cancel is a dismiss: right of the gap, left of the window's buttons (guide 5.4), never apart at the left.
	foot.add_child(cancel_button)
	foot.move_child(cancel_button, foot.get_node("Gap").get_index() + 1)
	return foot

func bind(trade_state: TradeState) -> void:
	state = trade_state
	state.operation_changed.connect(on_operation)
	state.support_changed.connect(update_buttons)
	update_buttons()

## For a window to enable its buttons (enable()) whenever something they depend on changed.
func update_buttons() -> void:
	pass

## Why an asking control is off while MMapper does not trade (its tooltip, guide 7.2 c).
const NO_TRADE: String = "MMapper does not trade yet"

func enable(button: Button, action: String, ok: bool = true) -> void:
	button.disabled = not ok or state == null or not state.offers(action) or pending(action)
	HudStyle.foot_line(button, state != null and pending(action))
	button.tooltip_text = NO_TRADE if state != null and not state.supported else ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and visible:
		on_shown()

## Dresses the window each time it shows (a window shown without its open function too): the status line says why
## nothing can be asked, the buttons follow the state. A window with a list rebuilds it here.
func on_shown() -> void:
	say_support()
	update_buttons()

## A receipt beside the action `actions` name (FEAT.433): their requests report there, not on the status line.
func add_receipt(actions: PackedStringArray, size: int = HudStyle.TINY_SIZE) -> ActionReceipt:
	var receipt := ActionReceipt.new(size)
	receipt.name = "Receipt_" + actions[0].replace(".", "_")
	receipt.settled.connect(update_buttons)
	for action: String in actions:
		receipts[action] = receipt
	return receipt

## Where `action`'s states are shown.
func receipt_for(action: String) -> ActionReceipt:
	return receipts.get(action, status)

func pending(action: String = "") -> bool:
	return state != null and mine.keys().any(func(id: String) -> bool:
		var op: Dictionary = state.operation(id)
		return (id == state.current or TradeState.lines_open(op)) and (action.is_empty() or str(op.get("action", "")) == action))

func awaiting(action: String) -> bool:
	return asked.has(action) and not str(asked[action].get("status", "")) in TradeState.FINISHED

func list_words(action: String, unasked: String, waiting: String, unanswered: String, failed: String) -> String:
	if not asked.has(action):
		return unasked
	if awaiting(action):
		return waiting
	var op: Dictionary = asked[action]
	if str(op.get("status", "")) == "done":
		return unanswered
	var why: String = TradeState.why(op)
	return "%s · %s" % [failed, why] if not why.is_empty() else failed

func show_answer_state() -> void:
	pass

func note_asked(op: Dictionary) -> void:
	if not (op.has("args") or bool(op.get("local", false))):
		return
	var action: String = str(op.get("action", ""))
	var newer: bool = int(op.get("serial", 0)) >= int(asked.get(action, {}).get("serial", 0))
	if newer or (not op.has("args") and not awaiting(action)):
		asked[action] = op
		show_answer_state()

func show_cancel() -> void:
	cancel_button.visible = state != null and state.busy() and mine.has(state.current) and not bool(state.operation(state.current).get("cancelling", false))

## What the status line says on opening while MMapper does not trade.
func say_support() -> void:
	if state != null and not state.supported:
		say("MMapper does not trade yet, so nothing can be asked from here.")

## Asks MMapper for `action`; the id, or "" when it was refused here (the status line says why).
func ask(action: String, args: Dictionary = {}, auto_source: String = "", said: String = "") -> String:
	if state == null:
		return ""
	_asking = true
	var id: String = state.request(action, args, auto_source, said)
	_asking = false
	return id

func on_operation(op: Dictionary) -> void:
	var id: String = str(op.get("id", ""))
	if not (mine.has(id) or _asking):
		return
	var action: String = str(op.get("action", ""))
	var what: String = TradeState.label_of(action)
	what = what.left(1).to_upper() + what.substr(1)
	var how: String = str(op.get("status", ""))
	var over: bool = how in TradeState.FINISHED
	if over and not TradeState.may_have_gone_through(op) and not TradeState.lines_open(op):
		mine.erase(id)
	elif not id.is_empty():
		mine[id] = true
	note_asked(op)
	var receipt: ActionReceipt = receipt_for(action)
	if bool(op.get("local", false)):
		(status if receipt.is_pending() else receipt).dropped("Not sent: " + TradeState.reason_of(op))
		update_buttons()
		return
	if not op.has("args"):
		mine.erase(id)
		return
	var serial: int = int(op["serial"])
	if how == "sent":
		_newest[receipt] = serial
	elif serial < int(_newest.get(receipt, 0)):
		receipt = status
	elif over and TradeState.never_sent(op):
		_newest.erase(receipt)
	if serial >= int(_newest.get(receipt, 0)) or not receipt.is_pending():
		report(op, receipt, what)
	show_cancel()
	if how == "done" and not bool(op.get("cancelling", false)):
		operation_done(op)
	update_buttons()

func report(op: Dictionary, receipt: ActionReceipt, what: String) -> void:
	if str(op["status"]) in TradeState.FINISHED and TradeState.lines_open(op):
		receipt.pending("%s: stopped. The one already sent may still go through." % what)
		return
	var how: String = "unclear" if TradeState.may_have_gone_through(op) else str(op["status"])
	var step: int = TradeState.whole(op.get("step", -1))
	var steps: int = TradeState.whole(op.get("steps", -1))
	match how:
		"unclear":
			receipt.unclear(TradeState.unclear_words(op))
		"waiting":
			receipt.pending("%s: waiting for a quiet moment to ask…" % what)
		"sent":
			receipt.pending("%s: asked MMapper…" % what)
		"running":
			receipt.pending("%s: running%s…" % [what, (" (step %d of %d)" % [step, steps]) if step > 0 and steps > 1 else ""])
		"done":
			report_done(op, receipt, what)
		"cancelled":
			receipt.dropped("%s: not sent, cancelled." % what)
		"refused" when TradeState.is_unsupported(op):
			receipt.dropped("%s: not yet — MMapper does not do it yet." % what)
		"failed" when not TradeState.unread_answer(op).is_empty():
			receipt.refused("%s: %s" % [what, TradeState.unread_answer(op)])
		_:
			var why: String = TradeState.why(op)
			var line: String = "%s: %s%s" % [what, how, (" — " + why) if not why.is_empty() else "."]
			var went: String = TradeState.partial_words(op)
			if not went.is_empty():
				receipt.partial("%s: %s" % [what, went])
			elif TradeState.mume_refused(op):
				receipt.refused(line)
			else:
				receipt.dropped(line)

## A finished request on its receipt: a quote stays a quote (QUOTES); a window may name what it did (the shop's deal).
func report_done(op: Dictionary, receipt: ActionReceipt, what: String) -> void:
	if str(op.get("action", "")) in QUOTES:
		receipt.quote("%s: quoted; %s" % [what, "nothing is rented yet." if str(op.get("action", "")) == "inn.offer" else "nothing is sold yet."])
	else:
		receipt.done("%s: done." % what)

## For a window to take a finished request's text (Show's reply).
func operation_done(_op: Dictionary) -> void:
	pass

## A line on the status line of the client's own: a warning is a refusal, else a plain note.
func say(text: String, colour: Color = HudStyle.ink(null, &"text_dim")) -> void:
	if colour == HudStyle.ink(null, &"warning"):
		status.refused(text)
	else:
		status.note(text)

## The keeper's words, or a refusal in the warning colour.
func keeper_said(keeper: String, text: String, refused: bool = false) -> void:
	if text.is_empty():
		return
	words.text = "%s: '%s'" % [keeper, text] if not keeper.is_empty() else text
	words.add_theme_color_override("font_color", HudStyle.ink(null, &"warning") if refused else HudStyle.ink(null, &"text"))
	words.visible = true

## A fresh start for a new keeper.
func reset_footer() -> void:
	words.text = ""
	words.visible = words_reserved
	say("")
	for action: String in receipts:
		receipts[action].clear()
	show_cancel()

## A button in the window's look (HudStyle.window_button()).
static func small_button(text: String, size: int = HudStyle.SMALL_SIZE, role: StringName = &"") -> Button:
	return HudStyle.window_button(null, text, role, Callable(), size)

## A search field: the one kind of control here that takes the keyboard, since it is typed in.
static func search_field(hint: String) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.clear_button_enabled = true
	field.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	return field

## A table in the window's look: small text, no focus, hidden root. `tree`: a Tree of the caller's own (a subclass)
## to dress, else a new one.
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
