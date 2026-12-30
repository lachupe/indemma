class_name SystemButtons
extends HBoxContainer

signal refreshed

const ENTRIES: Array = [
	["Info", &"character.sheet"],
	["Inventory", &"character.inventory"],
	["Skills", &"character.skills"],
	["Trophies", &"character.trophies"],
	["Trading", &"character.shop"],
	["Inn", &"character.inn"],
	["Guild", &"character.guild"],
	["Account", &"game.characters"],
	["Profile", &"game.profile"],
]
const GROUP_STARTS: Array[int] = [4, 7]
const DIVIDER_WIDTH: float = 2.0
const DIVIDER_INSET: int = 3
const GLYPHS: Dictionary = {"Account": "account", "Profile": "profile", "Inventory": "inventory", "Info": "info", "Skills": "skills",
	"Trophies": "trophies", "News": "news", "Comms": "comms", "Trading": "trading", "Inn": "inn", "Guild": "guild",
	"Group": "group", "People": "who", "Journal": "quests", "Field": "locate", "War": "war"}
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
	var quiet: int = 0

	func _init() -> void:
		name = "Badge"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_FULL_RECT)

	func shows() -> bool:
		return count > 0 or quiet > 0

	func ink_token() -> StringName:
		return &"partial" if count > 0 else &"text_dim"

	func _draw() -> void:
		if not shows():
			return
		var at := Vector2(size.x - 4.5, 4.5)
		draw_circle(at, 4.5, HudStyle.ink(self, &"shadow"))
		draw_circle(at, 3.5, HudStyle.ink(self, ink_token()))

var registry: MenuRegistry
var key_of: Callable = Callable()
var more := Button.new()
var menu := PopupMenu.new()
var _since: float = 0.0
var _more_ids: Array[StringName] = []
var _entries: Array = []

func _init() -> void:
	name = "SystemButtons"
	HudStyle.on_theme(self, repaint)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", HudStyle.GAP_LIST_ROW)
	alignment = BoxContainer.ALIGNMENT_END
	for index: int in ENTRIES.size():
		if index in GROUP_STARTS:
			add_child(group_divider(GROUP_STARTS.find(index) + 1))
		var pair: Array = ENTRIES[index]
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

static func group_divider(number: int, lying: bool = false) -> MarginContainer:
	var holder := MarginContainer.new()
	holder.name = "Divider%d" % number
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right"]:
		holder.add_theme_constant_override(side, DIVIDER_INSET if lying else HudStyle.GAP_ROW)
	for side: String in ["margin_top", "margin_bottom"]:
		holder.add_theme_constant_override(side, HudStyle.GAP_ROW if lying else DIVIDER_INSET)
	var line := ColorRect.new()
	line.name = "Line"
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.custom_minimum_size = Vector2(0.0, DIVIDER_WIDTH) if lying else Vector2(DIVIDER_WIDTH, 0.0)
	line.color = HudStyle.ink(null, &"text")
	HudStyle.on_theme(line, func() -> void: line.color = HudStyle.ink(line, &"text"))
	holder.add_child(line)
	return holder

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

func refresh() -> void:
	for pair: Array in _entries:
		var button: Button = pair[0]
		var entry: MenuRegistry.Entry = registry.find(pair[1]) if registry != null else null
		refresh_button(button, entry, str(button.name), key_for(entry))
	refreshed.emit()

static func refresh_button(button: Button, entry: MenuRegistry.Entry, words: String, key: String) -> void:
	button.disabled = entry == null or not entry.is_enabled()
	var tip: String = describe(words, entry, button.disabled, key)
	if button.tooltip_text != tip:
		button.tooltip_text = tip
	KeyHints.set_hint(button, KeyHints.worded(key, words))

func key_for(entry: MenuRegistry.Entry) -> String:
	return key_in(key_of, entry)

static func key_in(keys: Callable, entry: MenuRegistry.Entry) -> String:
	return str(keys.call(entry.key)) if entry != null and keys.is_valid() and not entry.key.is_empty() else ""

func tooltip_for(words: String, entry: MenuRegistry.Entry, off: bool) -> String:
	return describe(words, entry, off, key_for(entry))

static func describe(words: String, entry: MenuRegistry.Entry, off: bool, key: String) -> String:
	if off:
		var reason: String = entry.off_reason if entry != null and not entry.off_reason.is_empty() else str(OFF_REASONS.get(words, OFF_REASON))
		return "%s · %s" % [words, reason]
	return words if key.is_empty() else "%s · %s" % [words, key]

func set_badge(button_name: String, count: int) -> void:
	badge_on(get_node_or_null(NodePath(button_name)) as Button, count)

static func badge_on(button: Button, count: int, quiet: int = 0) -> void:
	if button == null:
		return
	var badge := button.get_node_or_null("Badge") as BadgeOverlay
	if badge == null:
		return
	var target: int = maxi(count, 0)
	var target_quiet: int = maxi(quiet, 0)
	if badge.count != target or badge.quiet != target_quiet:
		badge.count = target
		badge.quiet = target_quiet
		badge.queue_redraw()

func repaint() -> void:
	for child: Node in get_children():
		if child is Button:
			if (child as Button).icon != null:
				tint(child as Button)
			var badge := child.get_node_or_null("Badge") as BadgeOverlay
			if badge != null and badge.shows():
				badge.queue_redraw()

func _process(delta: float) -> void:
	FrameBudget.begin(&"hud.system_buttons")
	process_frame_work(delta)
	FrameBudget.end(&"hud.system_buttons")

func process_frame_work(delta: float) -> void:
	_since += delta
	if _since >= REFRESH_SECONDS:
		_since = 0.0
		refresh()
