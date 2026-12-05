class_name CharacterEffects
extends Control

# The watched effects under the player's own bars (docs/specs/hud-v1.md §5 and §8, "maintained state below own
# bars"), a child of the player's frame, which places and sizes it (UnitFrame.hold_effects(), layout_for()): one
# row of small pictures inside the portrait's height, the good effects in the strip's order (the troubles
# stand in their own column at the right edge, ADR 0191: the place table's `frame` and `status`), and past the row's
# room a "+N" that lists the rest (the user's own way to the whole list). The effects
# strip (EffectsStrip) owns the tracking, the durations and the command gating, so either view's click has the same
# pending state; viewing does not cast: a click on a picture is the strip's press, the explicit recast.
#
# The pictures are the generated library's (HudIcons, assets/ui/generated/v1), shared with the action cells; an
# effect it has no picture for keeps the item icon it had (ICONS). Each state reads by shape as well as colour (the
# spec: "on, off, waiting, or unknown ... must not collapse into one dim icon"):
#   on        the picture whole, a short bar under it in the palette's effect_gained (bright for a fresh one);
#   waiting   the picture dimmed, a dotted bar under it: a cast sent, MUME has not answered;
#   faded     the picture dimmed and struck through (Strike, below) in effect_lost;
#   off       the picture dim, no bar;
#   trouble   a ring round it in effect_lost, the top edge drawn as well, so that harm reads by its frame.
## A cell is a HudStyle.HIT square (FIX.452: the smallest target in play) round a picture drawn ICON_DRAWN large; the
## cells touch, the pictures keep the gap they had (decided by Fable, 2026-11-12: drawn 20, hit 24).
const ICON_SIZE: float = HudStyle.HIT
const ICON_DRAWN: float = 20.0
const ICON_GAP: float = 0.0
const ICONS: Dictionary = {
	"armour": "Armor_Metal", "shield": "Armor_Golden", "strength": "Sword_Big",
	"bless": "Chalice", "sanctuary": "Ring3", "breath of briskness": "Potion1_Filled_Blue",
	"sense life": "Crystal3", "shroud": "Armor_Black", "detect magic": "Crystal5",
	"night vision": "Crystal2", "detect invisibility": "Crystal1", "protection from evil": "Ring6",
	"battle glory": "Sword_Golden", "blood of sauron": "Potion1_Filled_Red",
	"watch room": "Crystal4", "orkish draught": "Potion5_Filled", "potion": "Potion2_Filled",
	"miruvor": "Chalice", "antidote": "Potion3_Filled", "invisibility": "Ring2", "growth": "Potion4_Filled",
	"poison": "Skull", "blind": "Skull2", "hungry": "ChickenLeg", "thirsty": "Potion10_Empty",
	"wound": "Sword", "wounds": "Sword", "slept": "Crystal2", "snared": "Ring4",
	# No quit (noquit, novoid: fought lately, cannot rent or quit yet) was the black armour, which read as a paper or a
	# scroll at 20 px (the user, 2026-10-11: "What are the two icons under the bars?"); a padlock says it (round 4).
	"No quit": "Padlock", "Panic": "Skull2", "Chill": "Snowflake1", "Bleeding": "Potion1_Filled_Red"
}
## How many rows the view may take; the hero frame has room for one.
var max_rows: int = 1
var _icon_rows: int = 1

var source: EffectsStrip
## The generated pictures (Hud.icons); null keeps the item icons.
var icons: HudIcons
var cells: Dictionary = {}
## The "+N" at the row's end while effects are left out; a click lists them all.
var more := Button.new()
## The effects left out of the row, in order, for the "+N" list.
var left_out: PackedStringArray = []
var _elapsed: float = 0.0

## The line struck through a cell whose spell has just faded (the strip's own cells draw theirs in EffectsStrip.Mark).
class Strike extends Control:
	var on: bool = false

	func _init() -> void:
		name = "Strike"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		var button := get_parent() as Button
		if not on or button == null:
			return
		draw_line(Vector2(3.0, size.y - 3.0), Vector2(size.x - 3.0, 3.0), button.get_theme_color("icon_normal_color"), 1.5, true)

func _init() -> void:
	name = "CharacterEffects"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	more.name = "More"
	more.flat = true
	more.visible = false
	more.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	more.theme_type_variation = UiTheme.BUTTON_VARIATION
	HudStyle.keep_keys_away(more)
	more.pressed.connect(list_all)
	add_child(more)

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.character_effects")
	process_frame_work(delta)
	FrameBudget.end(&"hud.character_effects")

func process_frame_work(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= 0.1:
		_elapsed = 0.0
		refresh()

func icon_height(width: float) -> float:
	var columns: int = maxi(1, int((width + ICON_GAP) / (ICON_SIZE + ICON_GAP)))
	var count: int = source.places.size() + source.troubles.size() if source != null else 0
	var rows: int = clampi(ceili(float(count) / columns), 1, maxi(max_rows, 1))
	return rows * (ICON_SIZE + ICON_GAP) - ICON_GAP

## How many pictures stand in the view at `columns` a row: all, or, where they do not fit, one fewer than the room
## so that the "+N" has its place.
func capacity(count: int, columns: int) -> int:
	var room: int = columns * maxi(max_rows, 1)
	return count if count <= room else maxi(room - 1, 0)

func refresh() -> void:
	visible = source != null and source.visible
	if source == null:
		return
	for cell: Button in cells.values():
		cell.visible = false
	var names: Array = source.places.keys()
	names.sort_custom(func(a: String, b: String) -> bool:
		return source.order_of(a) < source.order_of(b) if source.order_of(a) != source.order_of(b) else a < b)
	var columns: int = maxi(1, int((size.x + ICON_GAP) / (ICON_SIZE + ICON_GAP)))
	var everything: Array = []
	for effect: String in names:
		# ADR 0191: a class the place table puts in the troubles' column stays out of the row.
		if source.affects != null and source.affects.places.state_of(effect) == MessagePlaces.STATUS:
			continue
		everything.append([effect, false])
	var shown: int = capacity(everything.size(), columns)
	left_out.clear()
	var index: int = 0
	for pair: Array in everything:
		var key: String = pair[0]
		var harmful: bool = pair[1]
		if index >= shown:
			left_out.append(key)
			continue
		var button: Button = cell_for(key, harmful)
		if harmful:
			for trouble: Dictionary in source.troubles:
				if str(trouble["key"]) == key:
					KeyHints.set_hint(button, str(trouble["hint"]))
					# Round 4: the effect's tooltip, which the user asked for.
					HudStyle.game_info(button, str(trouble.get("tooltip", str(trouble["word"]))))
		else:
			button.disabled = source.waiting(key) or not source.can_cast(key)
			button.modulate = ModeLetters.waiting_fade(source.waiting(key))
			KeyHints.set_hint(button, source.hint_of(key))
			HudStyle.game_info(button, source.affects.tooltip_of(key) if source.affects != null else key.capitalize())
			var strike: Strike = button.get_node("Strike")
			strike.on = source.state_of(key) == "faded"
			strike.queue_redraw()
		place_icon(button, key, index, columns, harmful)
		index += 1
	more.visible = not left_out.is_empty()
	if more.visible:
		more.text = "+%d" % left_out.size()
		more.size = more.get_combined_minimum_size()
		more.position = Vector2((index % columns) * (ICON_SIZE + ICON_GAP), (index / columns) * (ICON_SIZE + ICON_GAP)
			+ (ICON_SIZE - more.size.y) * 0.5)
	var rows: int = maxi(1, ceili(float(index + (1 if more.visible else 0)) / columns))
	if rows != _icon_rows:
		_icon_rows = rows
		minimum_size_changed.emit()

## The "+N": every effect left out of the row, as a small menu of their words; a good one's entry is its press.
func list_all() -> void:
	var menu := PopupMenu.new()
	menu.name = "EffectsList"
	for index: int in range(left_out.size()):
		menu.add_item(left_out[index].capitalize(), index)
	menu.id_pressed.connect(func(id: int) -> void:
		var key: String = left_out[id] if id < left_out.size() else ""
		if source != null and source.places.has(key):
			source.press(key)
			source.refresh())
	menu.popup_hide.connect(menu.queue_free)
	add_child(menu)
	menu.popup(Rect2i(Vector2i(get_global_rect().position + more.position + Vector2(0.0, more.size.y)), Vector2i.ZERO))

func cell_for(key: String, harmful: bool) -> Button:
	var id: String = ("bad:" if harmful else "good:") + key
	if cells.has(id):
		return cells[id]
	var button := Button.new()
	HudStyle.keep_keys_away(button)
	# A trouble takes no click, but shows its tooltip (round 4).
	button.mouse_filter = Control.MOUSE_FILTER_STOP
	if not harmful:
		button.pressed.connect(func() -> void:
			source.press(key)
			source.refresh()
			refresh())
		button.add_child(Strike.new())
	button.add_child(StateMark.new())
	add_child(button)
	cells[id] = button
	return button

## The picture for an effect: the generated library's, else the item icon it had.
func picture_of(key: String, harmful: bool) -> Texture2D:
	if icons != null:
		var found: Texture2D = icons.texture(key, "effect" if harmful else "spell")
		if found != null:
			return found
	return load("res://assets/items/icons/%s.png" % str(ICONS.get(key, "Parchment")))

func place_icon(button: Button, key: String, index: int, columns: int, harmful: bool) -> void:
	if not button.has_meta(&"effect_icon"):
		button.set_meta(&"effect_icon", true)
		button.icon = picture_of(key, harmful)
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.add_theme_constant_override("icon_max_width", int(ICON_DRAWN) - 2)
		var ground := StyleBoxFlat.new()
		ground.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		ground.set_content_margin_all(1.0 + (ICON_SIZE - ICON_DRAWN) * 0.5)
		for state: String in ["normal", "disabled", "hover", "pressed", "focus"]:
			button.add_theme_stylebox_override(state, ground)
	button.text = ""
	button.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	button.position = Vector2(index % columns, index / columns) * (ICON_SIZE + ICON_GAP)
	button.size = Vector2(ICON_SIZE, ICON_SIZE)
	button.visible = true
	var mark: StateMark = button.get_node("StateMark")
	mark.state = "trouble" if harmful else ("waiting" if source.waiting(key) else source.state_of(key))
	mark.queue_redraw()
	var dim: float = 1.0 if harmful or mark.state in ["bright", "on"] else 0.55
	for state: String in ["icon_normal_color", "icon_disabled_color", "icon_hover_color", "icon_pressed_color"]:
		button.add_theme_color_override(state, HudStyle.fade(dim))

## The mark under or round a picture that says its state by shape (see the header).
class StateMark extends Control:
	var state: String = ""

	func _init() -> void:
		name = "StateMark"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_THEME_CHANGED:
			queue_redraw()

	func _draw() -> void:
		var low: float = size.y - 1.0
		match state:
			"bright", "on":
				var colour: Color = HudStyle.ink(self, &"effect_gained")
				draw_line(Vector2(3.0, low), Vector2(size.x - 3.0, low), colour if state == "bright" else Color(colour, 0.7), 2.0)
			"waiting":
				var x: float = 3.0
				while x < size.x - 3.0:
					draw_line(Vector2(x, low), Vector2(minf(x + 2.0, size.x - 3.0), low), HudStyle.ink(self, &"partial"), 2.0)
					x += 4.0
			"trouble":
				var ring := StyleBoxFlat.new()
				ring.bg_color = Color(0.0, 0.0, 0.0, 0.0)
				ring.border_color = HudStyle.ink(self, &"effect_lost")
				ring.border_width_bottom = 2
				ring.border_width_top = 1
				ring.border_width_left = 1
				ring.border_width_right = 1
				ring.set_corner_radius_all(4)
				draw_style_box(ring, Rect2(Vector2.ZERO, size))
