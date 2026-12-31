class_name GroundLoot
extends Node

# What lies on the ground, at hand (FEAT.24, the user 2026-10-15 and 2026-10-17): the loot heap's and the herb
# patch's little pictures (GroundItemsView), the loot dialog (LootDialog) and the one item card over a picture.
#
#   - A left click on a picture or on a marker opens the dialog with everything lying here (Left on item, #card).
#   - A right click on a picture gets that very thing (Right on item, shipped as `#take $item`: take()): `get
#     <n.word>`, as MUME counts namesakes (LootRows.plain_target()). Where no word is sure -- MMapper gave the thing no
#     name -- nothing is sent: `get <word>` is put on the command line for the player to finish.
#   - The pointer resting on a picture shows the item card (ItemTooltip.for_item(), FIX.234) beside it; on a dialog
#     row the row's own tooltip shows the same card.
#   - The dialog's rows take one thing each, Grab all sends `get all`. Each take is asked of the action model first and
#     goes through the one sender; then the room is looked at again quietly (QuietRead, MMapper.Input.Quiet) where
#     MMapper can, so that the next MMapper.Room.Contents -- the server's word on what is left -- replaces the rows.
#     Nothing is taken off a list on a guess.
#
# The dialog closes with Close or Escape (DialogStack), when the room changes, and when nothing lies here any more.
# The explorer binds it (bind()) and asks loot_at() for the click's thing (CommandRunner.thing_at()).

const ItemTooltip = preload("res://src/runtime/hud/item_tooltip.gd")
const RoomContentsScript = preload("res://src/runtime/session/room_contents.gd")

const REST_SECONDS: float = HoverCard.REST_SECONDS
const OFFSET := HoverCard.OFFSET
const EDGE: float = HoverCard.EDGE
const LOOK_AFTER: float = 0.4
## How long after the quiet look's reply the listing it brought is taken as the server's word, where no listing came
## after the reply (MMapper may publish the listing before or after the reply), in seconds (FEAT.433).
const SETTLE_AFTER: float = 0.5

var ctx: Contexts = null
var hud: Hud = null
var view: GroundItemsView = null
var source: GroundItems = null
var dialog := LootDialog.new()
var coins: CoinLoot = null
## The card over a picture the pointer rests on; a fresh one each time, as the inventory's.
var card: Control = null
var rows: LootRows = null
## Puts a command on the command line with the caret after it (ConsolePanel.propose()).
var propose: Callable = Callable()
## The picture the pointer rests on, and for how long.
var _candidate: Node3D = null
var _shown: Node3D = null
var _rest: float = 0.0
var _last_pointer := Vector2(-1.0, -1.0)
var _look_in: float = -1.0
var _taken: CommandPress = null
## Counts down from the quiet look's reply to the dialog's settle(); -1 while no reply is awaited.
var _settle_in: float = -1.0
var _room: String = ""
var _resting := RestingPick.new()
var _found: int = 0

func _init() -> void:
	HeldNodes.own(self)
	name = "GroundLoot"

func bind(contexts: Contexts, the_hud: Hud, the_view: GroundItemsView, objects: GroundItems, propose_line: Callable) -> void:
	ctx = contexts
	coins = ctx.session.readers.coin_loot
	if ctx.session.link != null and ctx.session.room_chars != null:
		coins.listen(ctx.session.link, ctx.session.room_chars)
	hud = the_hud
	view = the_view
	source = objects
	propose = propose_line
	if rows == null:
		rows = LootRows.new(contexts.session.readers.classifier(), contexts.session.readers.stats())
	view.loot = rows
	dialog.take = take_row
	dialog.take_all = take_everything
	dialog.card_for = item_card
	dialog.picture_for = rows.picture
	hud.add_overlay(dialog)
	hud.laid_out.connect(func() -> void:
		if dialog.visible:
			place_dialog())
	DialogStack.join(dialog, dialog.close)
	if source != null:
		source.objects_changed.connect(func(_items: PackedStringArray) -> void: refresh_dialog.call_deferred())

## The dialog with everything lying here.
func open() -> void:
	if view == null:
		return
	_room = ctx.body.room() if ctx != null else ""
	dialog.show_rows("On the ground", view.rows)
	dialog.visible = true
	DialogStack.raise(dialog)
	place_dialog()
	put_away()

func place_dialog() -> void:
	if hud != null:
		dialog.place(hud.dialog_region(dialog.get_combined_minimum_size()))

## The rows again after a listing; the dialog goes when nothing lies here any more or the room changed.
func refresh_dialog() -> void:
	if not dialog.visible or view == null:
		return
	var room: String = ctx.body.room() if ctx != null else ""
	if view.rows.is_empty() or room != _room:
		dialog.close()
		return
	dialog.show_rows("On the ground", view.rows)
	place_dialog()
	if _settle_in >= 0.0:
		_settle_in = -1.0
		dialog.settle()

## What is under `point` of the screen (GroundItemsView.loot_at()): a picture's row, a marker, or {}.
func loot_at(point: Vector2) -> Dictionary:
	if view == null or not view.is_visible_in_tree():
		return {}
	return view.loot_at(point, view.get_viewport().get_camera_3d())

## #take: gets the thing `word` names (`$item`, a picture's target), or with no word the clicked picture's thing by
## the command line (its word proposed there, nothing sent). True where `get` went.
func take(word: String, context: Dictionary = {}) -> bool:
	var target: String = word.strip_edges()
	if target.is_empty():
		var row: Variant = context.get("loot", {})
		var guess: String = str((row as Dictionary).get("word", "")) if row is Dictionary else ""
		if propose.is_valid():
			propose.call(SubjectVerbs.pick_up(guess))
		return false
	return send_get(SubjectVerbs.pick_up(target))

func take_row(row: Dictionary) -> bool:
	# A fixture (a board, a mailbox, a fountain, a chest too heavy to take) is looked at, not taken (FIX.349).
	if bool(row.get("fixture", false)):
		return examine_row(row)
	return take(str(row.get("target", "")), {"loot": row})

## `examine <word>` of a fixture's row: board/mail/sign fixtures go via quiet dialog capture, other fixtures via QuietRead.
func examine_row(row: Dictionary) -> bool:
	var word: String = str(row.get("target", "")).strip_edges()
	if word.is_empty():
		word = str(row.get("word", "")).strip_edges()
	if ctx == null or word.is_empty():
		return false
	var cmd: String = "examine " + word
	var lower: String = word.to_lower()
	var is_reader_fixture: bool = false
	for kw: String in TextReaderState.BOARD_KEYWORDS + TextReaderState.SIGN_KEYWORDS + TextReaderState.MAIL_KEYWORDS:
		if lower.contains(kw):
			is_reader_fixture = true
			break
	if is_reader_fixture:
		return ctx.commands.send_dialog(cmd)
	var reader: QuietRead = ctx.session.quiet
	if reader == null or reader.quiet < 1:
		var unavailable: String = "Examine is unavailable without quiet reads."
		if dialog.visible:
			dialog.receipt.dropped(unavailable)
		else:
			ctx.ui.flash(unavailable)
		return false
	var way: QuietRead.Way = reader.ask_dialog(cmd, func(reply: Dictionary) -> void:
		var lines: PackedStringArray = []
		for line: Variant in reply.get("lines", []):
			var text_line: String = str(line).strip_edges()
			if not text_line.is_empty():
				lines.append(text_line)
		var shown: String = " ".join(lines) if not lines.is_empty() else "Examine: %s." % str(reply.get("reason", reply.get("status", "no answer")))
		if dialog.visible:
			if lines.is_empty():
				dialog.receipt.unclear(shown)
			else:
				dialog.receipt.done(shown)
		elif ctx != null:
			ctx.ui.flash(shown),
		"", true, dialog)
	return way != QuietRead.Way.NONE

func take_everything() -> bool:
	return send_get(SubjectVerbs.pick_up_all())

## A take off the floor (SubjectVerbs.pick_up()), asked of the action model, through the one sender; then a quiet look
## after it.
func send_get(command: String) -> bool:
	if ctx == null:
		return false
	if not ctx.commands.press(&"get"):
		if dialog.visible:
			dialog.receipt.dropped(ctx.commands.stopped_line())
		return false
	var press: CommandPress = CommandPress.during(ctx.commands.send_to_mume.bind(command), "loot")
	if not press.went:
		return false
	_taken = press
	press.changed.connect(look_when_taken)
	look_when_taken()
	return true

func look_when_taken() -> void:
	if not _taken.waits():
		_look_in = LOOK_AFTER

func look_again() -> void:
	var reader: QuietRead = ctx.session.quiet if ctx != null else null
	if reader == null or reader.quiet < 1:
		# No quiet look: the take is judged on the listing MMapper sends of itself, if any, a while after it.
		_settle_in = SETTLE_AFTER * 3.0
		return
	if reader.ask(RoomContentsScript.READ_COMMAND, func(_reply: Variant) -> void: _settle_in = SETTLE_AFTER, AutoCommands.SOURCE_LOOT) == QuietRead.Way.NONE:
		_settle_in = SETTLE_AFTER * 3.0

## The one item card for a row (ItemTooltip.for_item()), with what players wrote down and what examining it showed.
func item_card(row: Dictionary) -> Control:
	var database: ItemDatabase = ctx.session.collector.items if ctx != null and ctx.session.collector != null else null
	return ItemTooltip.for_item(LootRows.as_item(row), rows.classifier, rows.stats, database)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.ground_loot")
	process_frame_work(delta)
	FrameBudget.end(&"hud.ground_loot")

func process_frame_work(delta: float) -> void:
	if coins != null and coins.eligible():
		try_coins()
	if _look_in >= 0.0:
		_look_in -= delta
		if _look_in < 0.0:
			look_again()
	if _settle_in >= 0.0:
		_settle_in -= delta
		if _settle_in < 0.0:
			dialog.settle()
	step(delta)

func try_coins() -> void:
	var reader: QuietRead = ctx.session.quiet
	var gate: SessionGate = ctx.session.gate
	if not gate.in_game or not gate.driving() or ctx.session.link.is_shared():
		coins.cancel()
		return
	if reader == null or not gate.auto_wait().is_empty() or reader.reading() or not reader.settled() or not reader.queue.is_empty():
		return
	if not coins.looking:
		coins.begin_look()
		var asked: bool = false
		if reader.quiet >= QuietRead.ROOM_QUIET:
			asked = reader.ask(RoomContentsScript.READ_COMMAND, coin_look_reply, AutoCommands.SOURCE_LOOT) == QuietRead.Way.QUIET
		else:
			asked = ctx.commands.send_auto(RoomContentsScript.READ_COMMAND, AutoCommands.SOURCE_LOOT)
		if not asked:
			coins.cancel()
	elif not coins.command.is_empty():
		var command: String = coins.command
		coins.cancel()
		if ctx.commands.press(&"get") and ctx.commands.send_auto(command, AutoCommands.SOURCE_LOOT):
			_look_in = LOOK_AFTER

func coin_look_reply(reply: Dictionary) -> void:
	if not QuietRead.unsent_for(reply).is_empty():
		coins.looking = false

func step(delta: float) -> void:
	var viewport: Viewport = view.get_viewport() if view != null and view.is_inside_tree() else null
	if viewport == null or hud == null:
		_resting.drop()
		put_away()
		return
	var at: Vector2 = viewport.get_mouse_position()
	var moved: bool = at.distance_to(_last_pointer) > 1.5
	_last_pointer = at
	var icon: Node3D = null
	if blocked(viewport, at):
		_resting.drop()
	else:
		icon = icon_under(viewport, at)
	if icon == null:
		put_away()
		return
	if icon != _candidate:
		put_away()
		_candidate = icon
		return
	if _shown == icon:
		return
	_rest = 0.0 if moved else _rest + delta
	if _rest < REST_SECONDS:
		return
	_shown = icon
	card = item_card(icon.get_meta("loot_row"))
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.name = "LootItemCard"
	hud.add_overlay(card)
	place_card(at, viewport.get_visible_rect())

func icon_under(viewport: Viewport, at: Vector2) -> Node3D:
	if _resting.stands(at, viewport, ctx.body.room() if ctx != null else ""):
		var kept := instance_from_id(_found) as Node3D
		if _found == 0 or (kept != null and not kept.is_queued_for_deletion() and kept.is_visible_in_tree()):
			return kept
	var icon := loot_at(at).get("icon") as Node3D
	_resting.keep()
	_found = 0 if icon == null else icon.get_instance_id()
	return icon

## Whether no card may be up: the pointer taken or a button down, a control under it, or a dialog open.
func blocked(viewport: Viewport, at: Vector2) -> bool:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Input.get_mouse_button_mask() != 0:
		return true
	if not viewport.get_visible_rect().has_point(at) or WorldPointer.covered(viewport):
		return true
	return DialogStack.top(viewport.get_tree()) != null

func place_card(at: Vector2, bounds: Rect2) -> void:
	card.reset_size()
	var extent: Vector2 = card.get_combined_minimum_size()
	var corner: Vector2 = at + OFFSET
	if corner.x + extent.x > bounds.end.x - EDGE:
		corner.x = at.x - OFFSET.x - extent.x
	if corner.y + extent.y > bounds.end.y - EDGE:
		corner.y = at.y - OFFSET.y - extent.y
	corner.x = clampf(corner.x, bounds.position.x + EDGE, maxf(bounds.position.x + EDGE, bounds.end.x - EDGE - extent.x))
	corner.y = clampf(corner.y, bounds.position.y + EDGE, maxf(bounds.position.y + EDGE, bounds.end.y - EDGE - extent.y))
	card.position = corner
	card.size = extent

func put_away() -> void:
	if card != null and is_instance_valid(card):
		card.queue_free()
	card = null
	_shown = null
	_candidate = null
	_rest = 0.0

## Whether the item card is up over a picture.
func card_up() -> bool:
	return card != null and is_instance_valid(card) and card.visible
