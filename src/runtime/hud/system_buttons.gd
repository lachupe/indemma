class_name SystemButtons
extends HBoxContainer

# The lowest strip at the lower right (docs/specs/hud-v1.md §9, "Advanced stats and action access"; the mockup's
# "Account Inventory Info Trade/Prac …"): shortcuts to the windows the menu already opens, each running the menu's own
# entry (MenuRegistry.run()), so a button does exactly what the menu does and nothing is sent by itself:
#
#   Account     Game › Characters…       the account screen
#   Inventory   Character › Inventory
#   Info        Character › Character sheet
#   Skills      Character › Skills and spells (FEAT.59: it had no button, only the menu bar)
#   Trading     Character › Shop         the room's shop or its place, off where there is neither
#   Inn         Character › Inn          the room's inn, off where there is none
#   Guild       Character › Guild        the room's guild, off where there is none
#   …           a small menu of the rest: Trophies, Profile… (also the avatar) and Log off… (also the game menu)
#
# Right-aligned in the lower right (StatusCorner). Each button is a 16 px line glyph (assets/ui/icons/system, single
# colour: drawn in `text`, `focus` under the pointer; docs/current/ui-style.md 11.1-11.2; the item pictures before them
# read as inventory items, not controls) in a framed 24 x 24 square, its name and key its tooltip
# ("Inventory · I"); a button its menu entry greys is dim with the reason as its tooltip ("No shop in this room").
# Framed buttons since HUD v1's third round (the user, 2026-10-10: "Inventory etc. should be buttons, not text"),
# pictures since round 4 (the user, 2026-10-11: "replace 'Account' 'Inventory' etc with buttons with icons").

const ENTRIES: Array = [
	["Account", &"game.characters"],
	["Profile", &"game.profile"],
	["Inventory", &"character.inventory"],
	["Info", &"character.sheet"],
	["Skills", &"character.skills"],
	["Trophies", &"character.trophies"],
	["News", &"game.news"],
	["Comms", &"game.comms"],
	["Trading", &"character.shop"],
	["Inn", &"character.inn"],
	["Guild", &"character.guild"],
]
const GLYPHS: Dictionary = {"Account": "account", "Profile": "profile", "Inventory": "inventory", "Info": "info", "Skills": "skills",
	"Trophies": "trophies", "News": "news", "Comms": "comms", "Trading": "trading", "Inn": "inn", "Guild": "guild"}
const GLYPH_PATH: String = "res://assets/ui/icons/system/%s.svg"
const OFF_REASONS: Dictionary = {"Trading": "Not connected to MUME", "Inn": "Not connected to MUME",
	"Guild": "Not connected to MUME"}
const OFF_REASON: String = "Not available here"
const ICON_SIDE: float = 16.0
const SIDE: float = HudStyle.HIT
const MORE: Array = []
const REFRESH_SECONDS: float = 0.5

class BadgeOverlay extends Control:
	var count: int = 0

	func _init() -> void:
		name = "Badge"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func _draw() -> void:
		if count <= 0:
			return
		var at := Vector2(size.x - 4.5, 4.5)
		draw_circle(at, 4.5, HudStyle.ink(self, &"shadow"))
		draw_circle(at, 3.5, HudStyle.ink(self, &"accent"))

var registry: MenuRegistry
## The key shown for a menu entry's command ("" for none): the menu's own bindings (Hud binds it).
var key_of: Callable = Callable()
var more := Button.new()
var menu := PopupMenu.new()
var _since: float = 0.0
var _more_ids: Array[StringName] = []
## The made buttons and the menu entry each runs, for refresh().
var _entries: Array = []

func _init() -> void:
	name = "SystemButtons"
	HudStyle.on_theme(self, repaint)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	alignment = BoxContainer.ALIGNMENT_END
	for pair: Array in ENTRIES:
		var button := Button.new()
		HudStyle.framed_button(button, str(pair[0]), HudStyle.SMALL_SIZE)
		pictured(button, str(pair[0]))
		button.name = str(pair[0])
		var badge := BadgeOverlay.new()
		button.add_child(badge)
		var id: StringName = pair[1]
		button.pressed.connect(func() -> void: run(id))
		add_child(button)
		_entries.append([button, id])
	HudStyle.framed_button(more, "…", HudStyle.SMALL_SIZE)
	more.tooltip_text = "More"
	more.custom_minimum_size = Vector2(SIDE, SIDE)
	more.name = "More"
	more.visible = false
	more.pressed.connect(open_more)
	add_child(more)
	menu.name = "SystemMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	menu.id_pressed.connect(func(index: int) -> void:
		if index >= 0 and index < _more_ids.size():
			run(_more_ids[index]))
	add_child(menu)

## Makes `button` its glyph alone, square, its name the tooltip; a missing glyph keeps the word.
static func pictured(button: Button, words: String) -> void:
	button.tooltip_text = words
	var path: String = GLYPH_PATH % str(GLYPHS.get(words, ""))
	if not GLYPHS.has(words) or not ResourceLoader.exists(path):
		return
	button.text = ""
	button.icon = load(path)
	button.expand_icon = false
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(SIDE, SIDE)
	tint(button)
	HudStyle.frame_grounds(button)

## The glyph's ink: `text` at rest, `focus` under the pointer and pressed, `text_dim` while off (guide 5.1).
static func tint(button: Button) -> void:
	var rest: Color = HudStyle.ink(button, &"text")
	var lit: Color = HudStyle.ink(button, &"focus")
	button.add_theme_color_override("icon_normal_color", rest)
	button.add_theme_color_override("icon_focus_color", rest)
	button.add_theme_color_override("icon_hover_color", lit)
	button.add_theme_color_override("icon_pressed_color", lit)
	button.add_theme_color_override("icon_hover_pressed_color", lit)
	button.add_theme_color_override("icon_disabled_color", Color(HudStyle.ink(button, &"text_dim"), 0.7))

func bind(source: MenuRegistry, keys: Callable = Callable()) -> void:
	registry = source
	key_of = keys
	refresh()

## Runs the menu's entry `id`; false where it is unknown or greyed.
func run(id: StringName) -> bool:
	return registry != null and registry.run(id)

func open_more() -> void:
	menu.clear()
	_more_ids.clear()
	if registry != null:
		for id: StringName in MORE:
			var entry: MenuRegistry.Entry = registry.find(id)
			if entry == null:
				continue
			menu.add_item(entry.label, _more_ids.size())
			menu.set_item_disabled(menu.get_item_index(_more_ids.size()), not entry.is_enabled())
			_more_ids.append(id)
	if menu.item_count == 0 or not is_inside_tree():
		return
	menu.reset_size()
	var at: Vector2 = more.get_global_rect().position - Vector2(0.0, float(menu.get_contents_minimum_size().y) + 4.0)
	menu.popup(Rect2i(Vector2i(at), Vector2i.ZERO))

## Each button is off where its menu entry is unknown or greyed (Trading, Inn and Guild where the room has none); its
## tooltip names it and its key, or says why it is off (guide 7.2 a, c).
func refresh() -> void:
	for pair: Array in _entries:
		var button: Button = pair[0]
		var entry: MenuRegistry.Entry = registry.find(pair[1]) if registry != null else null
		button.disabled = entry == null or not entry.is_enabled()
		var tip: String = tooltip_for(str(button.name), entry, button.disabled)
		if button.tooltip_text != tip:
			button.tooltip_text = tip

## A button's tooltip: "Inventory · I", or the reason it is off.
func tooltip_for(words: String, entry: MenuRegistry.Entry, off: bool) -> String:
	if off:
		if entry != null and not entry.off_reason.is_empty():
			return entry.off_reason
		return str(OFF_REASONS.get(words, OFF_REASON))
	var key: String = str(key_of.call(entry.key)) if entry != null and key_of.is_valid() and not entry.key.is_empty() else ""
	return words if key.is_empty() else "%s · %s" % [words, key]

func set_badge(button_name: String, count: int) -> void:
	var button := get_node_or_null(NodePath(button_name)) as Button
	if button == null:
		return
	var badge := button.get_node_or_null("Badge") as BadgeOverlay
	if badge == null:
		return
	var target: int = maxi(count, 0)
	if badge.count != target:
		badge.count = target
		badge.queue_redraw()

func repaint() -> void:
	for child: Node in get_children():
		if child is Button:
			HudStyle.frame_grounds(child as Button)
			if (child as Button).icon != null:
				tint(child as Button)
			var badge := child.get_node_or_null("Badge") as BadgeOverlay
			if badge != null and badge.count > 0:
				badge.queue_redraw()

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.system_buttons")
	process_frame_work(delta)
	FrameBudget.end(&"hud.system_buttons")

func process_frame_work(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
