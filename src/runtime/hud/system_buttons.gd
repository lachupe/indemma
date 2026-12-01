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
# Right-aligned by the HUD; each button's name is its tooltip (round 4, asked for), the keys are the menu's. Since HUD v1's third round they
# are framed buttons, not bare words (the user, 2026-10-10: "Inventory etc. should be buttons, not text"; "System
# buttons are missing"): a dense ground and an aged-metal edge (HudStyle.framed_button()).

const ENTRIES: Array = [
	["Account", &"game.characters"],
	["Inventory", &"character.inventory"],
	["Info", &"character.sheet"],
	["Skills", &"character.skills"],
	["Trading", &"character.shop"],
	["Inn", &"character.inn"],
	["Guild", &"character.guild"],
]
## Round 4 (the user, 2026-10-11: "Status bar may be smaller, replace 'Account' 'Inventory' etc with buttons with icons,
## make the status bar smaller"): each button is a picture, its name its tooltip (asked for). The pictures are the item
## icons the game has (assets/items/icons); "…" keeps its glyph. A missing picture keeps the word.
const PICTURES: Dictionary = {"Account": "Crown", "Inventory": "Backpack", "Info": "Book1_Open", "Skills": "Scroll",
	"Trading": "Coin", "Inn": "ChickenLeg", "Guild": "Book2_Closed"}
const ICON_SIDE: float = 20.0
const MORE: Array = [&"character.trophies", &"game.profile", &"character.log_off"]
const REFRESH_SECONDS: float = 0.5

var registry: MenuRegistry
var more := Button.new()
var menu := PopupMenu.new()
var _since: float = 0.0
var _more_ids: Array[StringName] = []
## The made buttons and the menu entry each runs, for refresh().
var _entries: Array = []

func _init() -> void:
	name = "SystemButtons"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 4)
	alignment = BoxContainer.ALIGNMENT_END
	for pair: Array in ENTRIES:
		var button := Button.new()
		HudStyle.framed_button(button, str(pair[0]), HudStyle.SMALL_SIZE)
		pictured(button, str(pair[0]))
		button.name = str(pair[0])
		var id: StringName = pair[1]
		button.pressed.connect(func() -> void: run(id))
		add_child(button)
		_entries.append([button, id])
	HudStyle.framed_button(more, "…", HudStyle.SMALL_SIZE)
	more.tooltip_text = "More"
	more.custom_minimum_size = Vector2(ICON_SIDE + 6.0, ICON_SIDE + 4.0)
	more.name = "More"
	more.pressed.connect(open_more)
	add_child(more)
	menu.name = "SystemMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	menu.id_pressed.connect(func(index: int) -> void:
		if index >= 0 and index < _more_ids.size():
			run(_more_ids[index]))
	add_child(menu)

## Makes `button` its picture alone, square, its name the tooltip.
static func pictured(button: Button, words: String) -> void:
	button.tooltip_text = words
	var path: String = "res://assets/items/icons/%s.png" % str(PICTURES.get(words, ""))
	if not PICTURES.has(words) or not ResourceLoader.exists(path):
		return
	button.text = ""
	button.icon = load(path)
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size = Vector2(ICON_SIDE + 6.0, ICON_SIDE + 4.0)
	HudStyle.frame_grounds(button)

func bind(source: MenuRegistry) -> void:
	registry = source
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

## Each button is off where its menu entry is unknown or greyed (Trading, Inn and Guild where the room has none).
func refresh() -> void:
	for pair: Array in _entries:
		var button: Button = pair[0]
		var entry: MenuRegistry.Entry = registry.find(pair[1]) if registry != null else null
		button.disabled = entry == null or not entry.is_enabled()

## The grounds follow a palette change.
func _notification(what: int) -> void:
	if what == NOTIFICATION_THEME_CHANGED:
		for child: Node in get_children():
			if child is Button:
				HudStyle.frame_grounds(child as Button)

func _process(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
