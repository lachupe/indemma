class_name CollectorPill
extends MarkButton

const NAME: String = "CollectorPill"
const MENU_ON: int = 1
const MENU_DEVELOPER: int = 2
const MENU_KIND_BASE: int = 30
const CLICK_HELP: String = "Click for on, off and what to look at"
const ON_WORDS: String = "Auto-examine on"
const DEVELOPER_WORDS: String = "Do not wait after a fight (developer)"
const MENU_KINDS: Dictionary[String, String] = {"exits": "Exits", "doors": "Doors", "mobs": "Creatures (never players)",
	"items_objects": "Items and objects"}

var collector: Collector = null
var menu := PopupMenu.new()
var developer: bool = false
var _shown: String = ""

static func attach(hud: Hud, bound: Collector) -> CollectorPill:
	var made := CollectorPill.new()
	made.bind(bound)
	if hud != null:
		hud.attach_capture_mark(made, TopStrip.Mark.EXAMINE)
		if hud.menu != null and hud.menu.registry != null:
			made.developer = hud.menu.registry.developer
			hud.menu.registry.developer_changed.connect(func(on: bool) -> void: made.developer = on)
	return made

func _init() -> void:
	super(&"eye")
	name = NAME
	tooltip_text = "Auto-examine\n" + CLICK_HELP
	pressed.connect(open_menu)
	menu.name = "CollectorMenu"
	menu.add_theme_font_size_override("font_size", HudStyle.SMALL_SIZE)
	menu.hide_on_checkable_item_selection = false
	menu.id_pressed.connect(_on_menu_id)
	add_child(menu)

func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click != null and click.pressed and click.button_index == MOUSE_BUTTON_RIGHT:
		accept_event()
		open_menu()

## The menu under the icon (On, a line, the kinds); without consent the data collection program's page instead.
func open_menu() -> void:
	if collector == null:
		return
	if not collector.allowed:
		collector.toggle()
		return
	fill_menu()
	open_under(menu)

func fill_menu() -> void:
	menu.clear()
	menu.add_check_item(ON_WORDS, MENU_ON)
	menu.add_separator()
	for index: int in Collector.KINDS.size():
		menu.add_check_item(MENU_KINDS[Collector.KINDS[index]], MENU_KIND_BASE + index)
	if developer:
		menu.add_separator()
		menu.add_check_item(DEVELOPER_WORDS, MENU_DEVELOPER)
	tick_menu()

func tick_menu() -> void:
	menu.set_item_checked(menu.get_item_index(MENU_ON), collector.active())
	for index: int in Collector.KINDS.size():
		menu.set_item_checked(menu.get_item_index(MENU_KIND_BASE + index), collector.kind_on(Collector.KINDS[index]))
	var last: int = menu.get_item_index(MENU_DEVELOPER)
	if last >= 0:
		menu.set_item_checked(last, collector.mode == Collector.DEVELOPER)

func _on_menu_id(id: int) -> void:
	if collector == null:
		return
	if id == MENU_ON:
		collector.toggle()
	elif id == MENU_DEVELOPER:
		collector.set_mode(Collector.CAREFUL if collector.mode == Collector.DEVELOPER else Collector.DEVELOPER)
	elif id >= MENU_KIND_BASE and id < MENU_KIND_BASE + Collector.KINDS.size():
		var kind: String = Collector.KINDS[id - MENU_KIND_BASE]
		collector.set_kind(kind, not collector.kind_on(kind))
	tick_menu()
	refresh()

func bind(bound: Collector) -> void:
	collector = bound
	refresh()

func refresh() -> void:
	if collector == null:
		return
	var words: String = "Auto-examine: " + collector.pill_text()
	if words == _shown:
		return
	_shown = words
	tooltip_text = words + "\n" + CLICK_HELP
	var token: StringName = &"text_dim"
	if not collector.active():
		pass
	elif collector.shunned():
		token = &"warning"
	elif collector.mode == Collector.DEVELOPER:
		token = &"danger"
	elif collector.mode == Collector.CAREFUL:
		token = &"good"
	look(token, false, not collector.active())

## Its frame's work, named in the long-frame log (FrameBudget.begin()).
func _process(_delta: float) -> void:
	FrameBudget.begin(&"hud.collector_pill")
	process_frame_work(_delta)
	FrameBudget.end(&"hud.collector_pill")

func process_frame_work(_delta: float) -> void:
	refresh()
