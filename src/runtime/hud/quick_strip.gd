class_name QuickStrip
extends Control

# The quick actions as a strip right under the minimap (the user, 2026-10-02, answer 7;
# docs/current/hud-and-input.md, "Smart panel and quick actions": "maybe you can draw the quick actions somewhere else, like right below the minimap"; of the two mocks
# he chose the row of three): one row HEIGHT high, exactly as wide as the minimap, three equal cells.
#
#     ┌───────── minimap ─────────┐
#     └───────────────────────────┘
#     ( Flee  )( Bash  )( Rescue  )     <- the main action in the title colour, then the two alternatives
#
# It is the face of the smart panel, not a second set of rules: what it shows is SmartPanel's ranking as last
# taken (shown_large, shown_alts: ActionModel.ranked() and choose() over data/ui/smart_panel.json), and a press is
# the panel's own press (press_large(), press_alt()): the same question to the action model, the same send, the
# same wait. So **nothing is ever sent from here without a press**, as there.
#
# - A cell shows the VERB alone, whole ("Assist", "Bash", "Rescue", "Flee", "Stand"): the offer's `short` (the
#   ranking's row says it where its words carry more than a verb). Whom it is at stands in the cell's hint, shown
#   while Alt is held (KeyHints): "Assist Gandalf", "Bash Big orc", "Flee · at the wimpy", after the key where one
#   is bound (hint_of()). A word is never cut: fits() says whether one would be, and tests/quick_strip_smoke.gd
#   holds every row to it.
# - Places do not move: the main action is always the first cell, the alternatives the second and the third. An
#   absent one leaves its place empty; a lone alternative with no main action ("Rest" with the pools not full)
#   stands in the second place.
# - A cell whose action is not possible now is dim; one waiting for MUME's answer fades.
# - Armed (a right click on a band button whose action is not possible now, or on a dim cell here; a right click
#   on an armed cell takes it back): the cell is outlined warm, and the moment the model calls the action available
#   it is the first cell, lit, pulsing for the model's lit_seconds, and waits for the press. No pills.
# - With nothing to do at all (standing, the pools full) the strip is not there. It is hidden under the large map.
#
# On as shipped (the user, 2026-10-02, on seeing it: "On by default"): View › Quick actions
# (Hud.set_quick_actions_shown(), kept in the user settings) switches it off and on.
# While it is on, its place is kept under the minimap whether it shows or not: the side panels and the opened-up
# bottom window start under it (Hud.under_map()), so nothing jumps when an action appears.

## The strip came into view or went out of it.
signal shown_changed(on: bool)

const HEIGHT: float = 20.0
const GAP: float = 2.0
const CELLS: int = 3
## Either side of a cell's word.
const PAD: float = 3.0
const TYPE: int = HudStyle.SMALL_SIZE
const NOT_YET_NOTE: String = "not yet"
const ARMED_NOTE: String = "armed"
const NOW_NOTE: String = "NOW"

## The smart panel whose ranking and presses these are.
var panel: SmartPanel
## View › Quick actions: on as shipped.
var wanted: bool = true
## Whether the large map lies over the corner: the strip is out of sight under it.
var covered: bool = false
var cells: Array[Button] = []
## What each cell shows now: the large offer, then the alternatives; {} for an empty place.
var shown: Array[Dictionary] = [{}, {}, {}]
var _styles: Dictionary = {}
var _seen: String = ""
var _followed: int = 0

func _init() -> void:
	name = "QuickStrip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var normal := HudStyle.soft_panel(HudStyle.ink(null, &"surface_dense"), 5, PAD, 1.0)
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(0.12, 0.14, 0.16, 0.9)
	var armed: StyleBoxFlat = normal.duplicate()
	armed.border_color = SmartPanel.WARM
	armed.set_border_width_all(1)
	var lit: StyleBoxFlat = armed.duplicate()
	lit.bg_color = Color(0.42, 0.27, 0.12, 0.9)
	_styles = {"normal": normal, "hover": hover, "armed": armed, "lit": lit}
	for index: int in range(CELLS):
		var cell := Button.new()
		HudStyle.soft_button(cell, "", TYPE, 5)
		cell.name = "Cell%d" % (index + 1)
		cell.visible = false
		# Its place is a third of the strip whatever the word; fits() and the tests keep every word whole.
		cell.clip_text = true
		cell.pressed.connect(press.bind(index))
		cell.gui_input.connect(on_cell_input.bind(index))
		add_child(cell)
		cells.append(cell)
	visible = false

## The smart panel, and the key table its keys are in.
func bind(source: SmartPanel) -> void:
	panel = source
	_seen = ""
	refresh()

func set_wanted(on: bool) -> void:
	if wanted == on:
		return
	wanted = on
	_seen = ""
	refresh()

## Under the minimap: `rect` is the strip's place, as wide as the map; `under_large` while the large map is open.
func place(rect: Rect2, under_large: bool) -> void:
	covered = under_large
	position = rect.position
	size = rect.size
	var wide: float = cell_width()
	for index: int in range(CELLS):
		cells[index].position = Vector2(index * (wide + GAP), 0.0)
		cells[index].size = Vector2(wide, size.y)
	refresh()

## A third of the strip, the gaps taken off.
func cell_width() -> float:
	return floorf((size.x - GAP * (CELLS - 1)) / CELLS)

## Whether a word stands whole in a cell as the strip is laid out now.
func fits(word: String) -> bool:
	var font: Font = cells[0].get_theme_font("font")
	return font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1.0, TYPE).x <= cell_width() - 2.0 * PAD

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.quick_strip")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.quick_strip")

func process_frame_work(_delta: float) -> void:
	refresh()

## What the panel offers now, into the cells. The first cell is the large offer unless that only says there is
## nothing to do; the alternatives keep the second and third places.
func refresh() -> void:
	var at_work: bool = wanted and not covered and panel != null and panel.live()
	var large: Dictionary = panel.shown_large if at_work else {}
	var alts: Array[Dictionary] = []
	if at_work:
		alts = panel.shown_alts
	var main: bool = not large.is_empty() and not bool(large.get("flat", false))
	var show: bool = at_work and (main or not alts.is_empty())
	if show != visible:
		visible = show
		shown_changed.emit(show)
	if not show:
		if not _seen.is_empty():
			_seen = ""
			shown = [{}, {}, {}]
		return
	shown[0] = large if main else {}
	for index: int in range(1, CELLS):
		shown[index] = alts[index - 1] if index - 1 < alts.size() else {}
	var lit: bool = main and not panel.holds(large) and bool(large.get("lit", false))
	var beat: Color = panel.pulse_colour(lit)
	if cells[0].self_modulate != beat:
		cells[0].self_modulate = beat
	var parts: PackedStringArray = [str(lit), str(shown.map(func(offer: Dictionary) -> bool: return not offer.is_empty() and panel.waits_for(offer))), str(panel.sends)]
	for index: int in range(CELLS):
		var offer: Dictionary = shown[index]
		parts.append("%s|%s|%s|%s|%s|%s|%s|%s|%s" % [word_of(offer), hint_of(index), offer.get("now", ""), offer.get("state", ""), offer.get("inert", ""),
			armed(offer), offer.get("arm_key", ""), ActionNotice.alpha_of(offer.get("answer", {}) as Dictionary), key_of(index)])
	var seen: String = "\n".join(parts)
	if seen == _seen:
		return
	_seen = seen
	for index: int in range(CELLS):
		var cell: Button = cells[index]
		var offer: Dictionary = shown[index]
		cell.visible = not offer.is_empty()
		if offer.is_empty():
			KeyHints.set_hint(cell, "")
			continue
		var cell_lit: bool = index == 0 and lit
		var waiting: bool = panel.waits_for(offer)
		if waiting and panel.sends != _followed:
			_followed = panel.sends
			CommandButton.follow(cell, panel.made, CommandButton.Look.LIGHT)
		cell.text = word_of(offer)
		# A row that says a state and takes no click now (Helpless, Bashed while there is nothing to send) warns.
		var says_state: bool = bool(offer.get("state", false)) or (bool(offer.get("inert", false)) and bool(offer.get("now", true)))
		var colour: Color = SmartPanel.WARM if cell_lit else (HudStyle.ink(null, &"warning") if says_state
			else (HudStyle.ink(null, &"title") if index == 0 else HudStyle.ink(null, &"text_dim")))
		for which: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			cell.add_theme_color_override(which, colour)
		var style: StyleBox = _styles["lit" if cell_lit else ("armed" if armed(offer) else "normal")]
		for which: String in ["normal", "pressed", "disabled"]:
			cell.add_theme_stylebox_override(which, style)
		cell.add_theme_stylebox_override("hover", style if cell_lit or armed(offer) else _styles["hover"])
		cell.modulate.a = HudStyle.HELD_ALPHA if waiting and panel.holds(offer) else (SmartPanel.NOT_YET_ALPHA if not bool(offer.get("now", true))
			else (1.0 if cell_lit else ActionNotice.alpha_of(offer.get("answer", {}) as Dictionary)))
		KeyHints.set_hint(cell, hint_of(index))

## The cell's word: the verb alone.
static func word_of(offer: Dictionary) -> String:
	var short: String = str(offer.get("short", ""))
	return short if not short.is_empty() else str(offer.get("words", ""))

## Whether an offer is armed: watched for, or lit.
func armed(offer: Dictionary) -> bool:
	if offer.is_empty() or panel == null or panel.model == null:
		return false
	var key: String = str(offer.get("arm_key", ""))
	return bool(offer.get("armed", false)) or (not key.is_empty() and panel.model.is_armed(key))

## The key of a cell, as shown: none until FEAT.370 binds the quick panel's place actions.
func key_of(_index: int) -> String:
	return ""

## What the cell's hint says, kept short, since three stand side by side over cells a third of the minimap wide:
## its key; the whole words where they say more than the cell (whom it is at: "Assist Gandalf"), else the verb and
## why ("Flee · at the wimpy"); and how it stands (not yet, armed, NOW). Nothing where that would only repeat the cell.
func hint_of(index: int) -> String:
	var offer: Dictionary = shown[index]
	if offer.is_empty():
		return ""
	var words: String = str(offer.get("words", ""))
	var said: PackedStringArray = [words]
	var why: String = str(offer.get("why", ""))
	var lit: bool = index == 0 and bool(offer.get("lit", false))
	if lit:
		said.append(NOW_NOTE)
	elif armed(offer):
		said.append(ARMED_NOTE)
	elif not bool(offer.get("now", true)):
		said.append(NOT_YET_NOTE)
	elif words == word_of(offer) and not why.is_empty():
		said.append(why)
	var note: String = " · ".join(said)
	return KeyHints.worded(key_of(index), "" if note == word_of(offer) else note)

## A click on a cell: the panel's own press of that offer. True when a command went.
func press(index: int) -> bool:
	if panel == null or not visible or shown[index].is_empty():
		return false
	var went: bool = panel.press_large() if index == 0 else panel.press_alt(index - 1)
	_seen = ""
	refresh()
	return went

## A right click arms the cell's action where it is not possible now, and takes that back where it is armed.
## Nothing is sent.
func on_cell_input(event: InputEvent, index: int) -> void:
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_RIGHT or panel == null or shown[index].is_empty():
		return
	var offer: Dictionary = shown[index]
	if armed(offer):
		var key: String = str(offer.get("arm_key", ""))
		panel.cancel(key if not key.is_empty() and panel.model.is_armed(key) else str(offer.get("key", "")))
	elif not str(offer.get("arm_key", "")).is_empty():
		panel.arm(offer)
	cells[index].accept_event()
	_seen = ""
	refresh()
