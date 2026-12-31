class_name LootDialog
extends PanelContainer

# The simple loot dialog (FEAT.24, the user 2026-10-17: "simple loot dialog (with stats and icons on tooltip)"): one
# row per thing -- its picture, its name and how many -- then Grab all and Close. The compact class's width
# (WindowPlace.class_width(), docs/current/ui-style.md 8.2); the rows are ListRows (guide 9.1-9.3: one hover look, 28 px rows
# for a picture). A click on a row takes that thing;
# the pointer resting on a row shows the one item card (ItemTooltip.for_item(), FIX.234) with what players wrote down
# of it and its picture. Small, restrained text.
#
# It only shows and asks: whoever opens it hands in the rows (LootRows' shape), what a row's take does and what Grab
# all does (show_rows()), so that the ground's loot (GroundLoot) and, later, a corpse's or a container's listing
# share it. Nothing is taken off the list on a click: a row that was asked for is marked "taking…" until the next
# listing, which is the server's word on what is left, replaces the rows.
#
# The states (FEAT.433, ActionReceipt): a take or Grab all is pending in the receipt left of Grab all, and nothing more
# is asked (Grab all and the rows wait) until its answer is settled (settle(): the listing after the quiet look) or given
# up. Settled, a row asked for that is still listed is marked "left" and the receipt names the partial result ("Took 2
# of 3; 1 left"); none left is done; all left is refused. An empty list is a short line, no empty frame.
#
# It stands where the dialogs stand (Hud.dialog_region(): right of the room info panel, never over it), on the HUD's
# popup layer, and is a dialog Close dialog closes (DialogStack): Escape closes it.

signal closed

const ICON: float = 24.0
## The most rows shown before the list scrolls.
const ROWS_SHOWN: int = 10
const ROW_HEIGHT: float = HudStyle.LIST_ROW_PICTURE
## The rows' columns: the picture, the name expanding, the count or the row's state.
const COLUMNS: Array[Dictionary] = [
	{"title": "", "width": ICON, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "", "width": 0.0, "align": HORIZONTAL_ALIGNMENT_LEFT},
	{"title": "", "width": 56.0, "align": HORIZONTAL_ALIGNMENT_RIGHT},
]
const TAKING: String = "taking…"
const LOOKING: String = "looking…"
## A row asked for that the listing after the take still lists (FEAT.433).
const LEFT: String = "left"

var title := HudStyle.text("On the ground", HudStyle.WINDOW_SIZE, &"title")
var note := HudStyle.text("", HudStyle.SMALL_SIZE, &"text_dim")
var list := VBoxContainer.new()
var scroll := ScrollContainer.new()
var grab_all := Button.new()
## The take's states, left of Grab all (FEAT.433).
var receipt := ActionReceipt.new()
var taking_press: CommandPress = null
var close_button := Button.new()
## The rows shown, as handed in.
var rows: Array[Dictionary] = []
## (row) -> bool, what a click on a row does: true where something went.
var take: Callable = Callable()
## () -> bool, what Grab all does.
var take_all: Callable = Callable()
## (row) -> Control, the card the pointer resting on a row shows; null for none.
var card_for: Callable = Callable()
## (row) -> Texture2D, a row's picture.
var picture_for: Callable = Callable()
## The rows asked for since the list was last handed in, by name.
var _asked: Dictionary = {}
## The rows of the take that is pending, by name, and their count; the rows a settled take left, by name.
var _taking: Dictionary = {}
var _left: Dictionary = {}
var _doubted: bool = false

func _init() -> void:
	name = "LootDialog"
	visible = false
	# The compact class's width (WindowPlace.class_width()), without fit()'s meta: a classed window gets the two-size
	# button, which a loot list has no use for.
	custom_minimum_size.x = WindowPlace.class_width(&"compact", Vector2.ZERO)
	mouse_filter = Control.MOUSE_FILTER_STOP
	HudStyle.window_ground(self, HudStyle.WINDOW_MARGIN)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", HudStyle.GAP)
	add_child(column)
	close_button.name = "Close"
	column.add_child(HudStyle.window_head(title, close, [], close_button))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(note)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list.add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	column.add_child(scroll)
	# [Grab all], the one action, the primary; the "Close" is the head's "×" (FEAT.234, FEAT.239).
	HudStyle.window_button(grab_all, "Grab all", &"primary", press_all)
	var foot: HBoxContainer = HudStyle.window_foot([grab_all] as Array[Button])
	foot.add_child(receipt)
	foot.move_child(receipt, 0)
	receipt.guard([grab_all] as Array[Control])
	receipt.settled.connect(func() -> void:
		_taking.clear()
		update_grab_all())
	column.add_child(foot)

## Shows `shown` under `heading`, keeping what was asked for marked while its name is still listed.
func show_rows(heading: String, shown: Array[Dictionary], empty_words: String = "Nothing observed here.") -> void:
	title.text = heading
	var still: Dictionary = {}
	for row: Dictionary in shown:
		var key: String = str(row.get("name", ""))
		if _asked.has(key) and int(_asked[key]) == int(row.get("count", 1)):
			still[key] = _asked[key]
	_asked = still
	rows = shown
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	for index: int in range(shown.size()):
		list.add_child(make_row(index))
	ActionReceipt.show_empty(scroll, note, shown.is_empty(), empty_words)
	update_grab_all()
	scroll.custom_minimum_size.y = minf(float(maxi(shown.size(), 1)), float(ROWS_SHOWN)) * (ROW_HEIGHT + HudStyle.GAP_LIST_ROW) \
		if not shown.is_empty() else 0.0
	reset_size()

## Grab all is for what can be taken: a list of fixtures alone leaves it off (FIX.349); and it waits while a take is
## pending (FEAT.433).
func update_grab_all() -> void:
	# Grab all names how many it takes (FEAT.434): the rows' things, a fixture not counted.
	var things: int = 0
	for row: Dictionary in rows:
		if not bool(row.get("fixture", false)):
			things += maxi(1, int(row.get("count", 1)))
	grab_all.text = "Grab all %d" % things if things > 0 else "Grab all"
	grab_all.disabled = rows.is_empty() or rows.all(func(each: Dictionary) -> bool: return bool(each.get("fixture", false))) \
		or receipt.is_pending()

## One row (a ListRow): picture, name and count; the whole row takes the click and shows the card.
func make_row(index: int) -> Control:
	var row: Dictionary = rows[index]
	var art := TextureRect.new()
	art.custom_minimum_size = Vector2(ICON, ICON)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.texture = picture_for.call(row) as Texture2D if picture_for.is_valid() else null
	var count: int = int(row.get("count", 1))
	var key: String = str(row.get("name", ""))
	var line := LootRowControl.new([art, row_words(row), (LOOKING if bool(row.get("fixture", false)) else TAKING) if _asked.has(key)
		else (LEFT + (" ×%d" % count if count > 1 else "")) if _left.has(key) else ("×%d" % count if count > 1 else "")], COLUMNS)
	line.dialog = self
	line.index = index
	line.name = "Row%d" % index
	line.custom_minimum_size.y = ROW_HEIGHT
	HudStyle.game_info(line, key)
	HudStyle.tint(state_of(line), &"partial" if _left.has(key) and not _asked.has(key) else &"text_dim")
	line.picked.connect(func(_row: ListRow) -> void: press_row(index))
	return line

## Row `line`'s state cell: the count, "taking…", "left".
static func state_of(line: Node) -> Label:
	return (line as ListRow).cells()[2] as Label if line is ListRow else null

## Row `index`'s cell `at` (0 the picture, 1 the name, 2 the count or state), for the tests.
func row_cell(index: int, at: int) -> Control:
	var line := list.get_child(index) as ListRow if index < list.get_child_count() else null
	return line.cells()[at] if line != null else null

## A row's name as the list writes it: MUME's words with a capital.
static func row_words(row: Dictionary) -> String:
	var named: String = str(row.get("name", ""))
	return named.left(1).to_upper() + named.substr(1)

## A click on row `index`: its take asked; marked "taking…" where it went. Nothing is asked while a take is pending.
func press_row(index: int) -> void:
	if index < 0 or index >= rows.size() or not take.is_valid() or receipt.is_pending():
		return
	var row: Dictionary = rows[index]
	var press: CommandPress = CommandPress.during(take.bind(row), "loot")
	if press.went:
		var key: String = str(row.get("name", ""))
		_asked[key] = int(row.get("count", 1))
		_left.erase(key)
		var fixture: bool = bool(row.get("fixture", false))
		var state: Label = state_of(list.get_child(index)) if index < list.get_child_count() else null
		if state != null:
			state.text = LOOKING if fixture else TAKING
			HudStyle.tint(state, &"text_dim")
		# A fixture is looked at, not taken: nothing to wait for.
		if not fixture:
			_taking = {key: int(row.get("count", 1))}
			wait_for(press, "Taking %s…" % key)

## Grab all: everything that can be taken asked at once, then nothing more until its answer is settled.
func press_all() -> void:
	if receipt.is_pending() or not take_all.is_valid():
		return
	var press: CommandPress = CommandPress.during(take_all, "loot")
	if not press.went:
		return
	_taking.clear()
	_left.clear()
	for row: Dictionary in rows:
		var key: String = str(row.get("name", ""))
		_asked[key] = int(row.get("count", 1))
		if not bool(row.get("fixture", false)):
			_taking[key] = int(row.get("count", 1))
	for line: Node in list.get_children():
		var state: Label = state_of(line)
		if state != null:
			state.text = TAKING
			HudStyle.tint(state, &"text_dim")
	wait_for(press, "Grab all: asked MUME…")

func wait_for(press: CommandPress, words: String) -> void:
	if taking_press != null:
		taking_press.changed.disconnect(show_take)
	taking_press = press
	_doubted = false
	press.window_open = is_visible_in_tree
	press.changed.connect(show_take)
	receipt.pending(words)

func show_take() -> void:
	if taking_press.outcome() == CommandPress.Outcome.DONE and _doubted:
		_doubted = false
		receipt.done(taking_press.words())
	if not taking_press.failed() or not (receipt.is_pending() or _doubted):
		return
	_doubted = taking_press.outcome() == CommandPress.Outcome.UNCLEAR
	_asked.clear()
	match taking_press.outcome():
		CommandPress.Outcome.REFUSED:
			receipt.refused(taking_press.words())
		CommandPress.Outcome.DROPPED:
			receipt.dropped(taking_press.words())
		_:
			receipt.unclear(taking_press.words())
	show_rows(title.text, rows)

## The server's word on what is left came (the listing after the take's quiet look, GroundLoot): what was asked for and
## is still listed is marked "left", and the receipt names the result -- all taken, some, or none.
func settle() -> void:
	if not receipt.is_pending() or _taking.is_empty():
		return
	var asked: Dictionary = _taking.duplicate()
	var left: Dictionary = {}
	for row: Dictionary in rows:
		var key: String = str(row.get("name", ""))
		if asked.has(key):
			left[key] = int(row.get("count", 1))
	var asked_pieces: int = 0
	var left_pieces: int = 0
	for key: String in asked:
		asked_pieces += maxi(1, int(asked[key]))
		left_pieces += mini(maxi(1, int(left.get(key, 0))), maxi(1, int(asked[key]))) if left.has(key) else 0
	_left = left
	for key: String in asked:
		_asked.erase(key)
	if left.is_empty():
		receipt.done("Took %s%s." % [str(asked.keys()[0]), (" ×%d" % asked_pieces) if asked_pieces > 1 else ""] if asked.size() == 1
			else "Took all %d." % asked_pieces)
	elif left_pieces >= asked_pieces:
		receipt.unclear("Nothing was taken; MUME's answer is in the log.")
	else:
		receipt.partial("Took %d of %d; %d left (marked)." % [asked_pieces - left_pieces, asked_pieces, left_pieces])
	show_rows(title.text, rows)

## Puts the dialog at the top left of `region` (Hud.dialog_region()), its class's width for it, as large as it needs.
func place(region: Rect2) -> void:
	custom_minimum_size.x = WindowPlace.class_width(&"compact", region.size)
	reset_size()
	var wanted: Vector2 = get_combined_minimum_size()
	size = Vector2(minf(wanted.x, region.size.x), minf(wanted.y, region.size.y))
	position = region.position
	WindowFrame.settle(self, place.bind(region))

func close() -> void:
	if not visible:
		return
	visible = false
	_asked.clear()
	_taking.clear()
	_left.clear()
	_doubted = false
	receipt.clear()
	closed.emit()

## A row of the dialog (a ListRow): a click takes it, the pointer resting on it shows its card.
class LootRowControl extends ListRow:
	var dialog: LootDialog = null

	func _make_custom_tooltip(_for_text: String) -> Object:
		if dialog == null or not dialog.card_for.is_valid() or index < 0 or index >= dialog.rows.size():
			return null
		return dialog.card_for.call(dialog.rows[index])
